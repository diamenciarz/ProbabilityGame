extends GutTest
## Socket riders that scale with the face (core rules 5.5): Binding Contract's four sockets
## and the generic SocketData fields they use (`bonus_shared_damage`, `bonus_range`,
## `spare_allies`, `effects_per_count`).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _battle(cards: Array[CardData]) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards)], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _contract(b: Battle, first: Unit) -> void:
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"binding_contract", first.id))


func _sock(kind: SocketData.Kind) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = kind
	return s


func test_binding_contract_has_four_symbol_sockets_that_waive_the_recoil() -> void:
	var card: CardData = _card("binding_contract")
	assert_eq(card.sockets.size(), 4)
	var kinds: Array = []
	for s: SocketData in card.sockets:
		kinds.append(s.kind)
		assert_true(s.waives_drawbacks, "every socket's face pays the Recoil")
	assert_eq(kinds, [SocketData.Kind.FORCE, SocketData.Kind.MOTION, SocketData.Kind.WARD, SocketData.Kind.SPRING])


func test_binding_contract_without_a_face_pays_the_recoil() -> void:
	var b: Battle = _battle([_card("binding_contract")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_contract(b, a)
	assert_eq(u.hp, u.max_hp - 2, "Recoil 2")
	assert_eq(a.statuses[&"binding_contract"].share_bonus, 0)


func test_force_adds_to_each_shared_hit_per_force() -> void:
	var b: Battle = _battle([_card("binding_contract"), BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var c: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.face(b, u, "force_2")
	_contract(b, a)
	assert_eq(u.hp, u.max_hp, "the face pays the Recoil")
	assert_eq(a.statuses[&"binding_contract"].share_bonus, 2)
	BF.act(b, BattleCommand.play(1, u.id, &"strike", a.id))
	assert_eq(a.hp, 28, "the hit itself is unchanged")
	assert_eq(c.hp, 26, "the partner takes 2 + 1 per Force")


func test_motion_adds_range_per_motion() -> void:
	var b: Battle = _battle([_card("binding_contract")])
	var u: Unit = b.heroes()[0]
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(6, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(7, 0))
	_contract(b, far)
	assert_false(far.has_status(&"binding_contract"), "range 5 does not reach 6 hexes")
	BF.face(b, u, "motion_1")
	_contract(b, far)
	assert_true(far.has_status(&"binding_contract"), "+2 range per Motion reaches it")


func test_ward_gives_three_ward_per_ward() -> void:
	var b: Battle = _battle([_card("binding_contract")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.face(b, u, "ward_2")
	_contract(b, a)
	assert_eq(u.ward, 6)


func test_spring_adds_a_bell_per_spring() -> void:
	var b: Battle = _battle([_card("binding_contract")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.face(b, u, "spring_1")
	_contract(b, a)
	assert_eq(a.statuses[&"binding_contract"].bells_left, 3, "2 Bells + 1 per Spring")


func test_bonus_range_extends_the_card_range() -> void:
	var s: SocketData = _sock(SocketData.Kind.MOTION)
	s.bonus_range = 2
	var card: CardData = BF.card(&"poke", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 1)], [s])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_eq(m.hp, 30, "out of range")
	BF.face(b, u, "motion_1")
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_eq(m.hp, 29, "+2 range per Motion")


func test_spare_allies_skips_allied_damage() -> void:
	var s: SocketData = _sock(SocketData.Kind.WARD)
	s.spare_allies = true
	var card: CardData = BF.card(&"sweep", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 2)], [s])
	card.target = CardData.Target.RADIUS
	card.area = 2
	var b: Battle = BF.make([BF.hero_class([card]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, 1))
	var ally_hp: int = ally.hp
	BF.act(b, BattleCommand.play(0, u.id, &"sweep", -1))
	assert_eq(ally.hp, ally_hp - 2, "without the face the ally is hit")
	assert_eq(m.hp, 28)
	u.hero.hand.clocks[0].reset(b.tick)
	u.hero.hand.fill(0, b.rng)
	BF.face(b, u, "ward_1")
	var hp2: int = ally.hp
	BF.act(b, BattleCommand.play(0, u.id, &"sweep", -1))
	assert_eq(ally.hp, hp2, "a Ward face spares allies")
	assert_eq(m.hp, 26)


func test_effects_per_count_runs_once_per_symbol() -> void:
	var s: SocketData = _sock(SocketData.Kind.WARD)
	s.ward_per_ward = 0
	s.effects_per_count = true
	s.effects = [BF.effect(K.HEAL, 1)] as Array[EffectData]
	var card: CardData = BF.card(&"sip", CardData.Group.ARTS, 3.0, CardData.Target.ALLY_OR_SELF, 3, [BF.effect(K.HEAL, 1)], [s])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	u.hp = 5
	BF.face(b, u, "ward_2")
	BF.act(b, BattleCommand.play(0, u.id, &"sip", u.id))
	assert_eq(u.hp, 8, "1 + 1 per Ward")
