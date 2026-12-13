extends GutTest
## Socket riders that make a face on a card beat the face alone (core rules 5.11, dice 1.1):
## damage per Force, Ward per Ward, a granted Step and a waived drawback.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _socket(kind: SocketData.Kind) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = kind
	return s


func _battle(cls: ClassData) -> Battle:
	var b: Battle = BF.make([cls], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(60), Vector2i(2, 0))
	BF.advance_to(b, 1)
	b.heroes()[0].hero.tray.clear()
	return b


func test_pips_force_reads_the_plain_die() -> void:
	var r: RulesData = BF.rules()
	var got: Array[int] = []
	for p: int in range(0, 8):
		got.append(r.force_of_pips(p))
	assert_eq(got, [0, 1, 1, 1, 2, 2, 3, 3] as Array[int])


func test_damage_per_force_adds_two_per_force() -> void:
	var s: SocketData = _socket(SocketData.Kind.PIPS)
	s.damage_per_force = 2
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 1)], [s])
	for case: Array in [[2, 2], [5, 4], [6, 6]]:
		var b: Battle = _battle(BF.hero_class([card]))
		var u: Unit = b.heroes()[0]
		var m: Unit = b.monsters()[0]
		b.give_face(u, Face.Kind.PIPS, int(case[0]))
		BF.act(b, BattleCommand.play(0, u.id, &"jab", m.id))
		assert_eq(m.hp, 60 - 1 - int(case[1]), "pips %d" % int(case[0]))


func test_brace_ward_socket_gives_three() -> void:
	var brace: CardData = load("res://data/cards/brace.tres") as CardData
	var b: Battle = _battle(BF.hero_class([brace]))
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.WARD)
	BF.act(b, BattleCommand.play(0, u.id, &"brace", u.id))
	assert_eq(u.ward, 4 + 3)


func test_waived_drawback_is_not_paid() -> void:
	var s: SocketData = _socket(SocketData.Kind.ANY)
	s.waives_drawbacks = true
	var card: CardData = BF.card(&"sign", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 1)], [s])
	var recoil: DrawbackData = DrawbackData.new()
	recoil.kind = DrawbackData.Kind.RECOIL
	recoil.amount = 2
	card.drawbacks = [recoil]
	var b: Battle = _battle(BF.hero_class([card]))
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"sign", b.monsters()[0].id))
	assert_eq(u.hp, u.max_hp - 2, "empty: the hero pays Recoil 2")
	var b2: Battle = _battle(BF.hero_class([card]))
	var u2: Unit = b2.heroes()[0]
	b2.give_face(u2, Face.Kind.PIPS, 3)
	BF.act(b2, BattleCommand.play(0, u2.id, &"sign", b2.monsters()[0].id))
	assert_eq(u2.hp, u2.max_hp, "filled: the face pays")


func test_granted_step_moves_free_this_bell() -> void:
	var s: SocketData = _socket(SocketData.Kind.MOTION)
	s.grants_step = true
	var card: CardData = BF.card(&"gate", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 1)], [s])
	var cls: ClassData = BF.hero_class([card])
	cls.move = load("res://data/moves/butter_glide.tres") as MoveData
	var b: Battle = _battle(cls)
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.move(b.tick, u.id, Vector2i(0, 2)))
	assert_eq(u.hex, Vector2i(0, 2))
	var cd: int = u.hero.group(&"move").remaining
	assert_gt(cd, 0, "the Move is on cooldown")
	BF.act(b, BattleCommand.move(b.tick, u.id, Vector2i(0, 3)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "cooldown")
	b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.play(b.tick, u.id, &"gate", b.monsters()[0].id))
	assert_eq(u.hero.steps_ready, 1)
	assert_true(b.move_option(u).reason.is_empty(), "the Step is offered")
	var hp: int = u.hp
	BF.act(b, BattleCommand.move(b.tick, u.id, Vector2i(0, 3)))
	assert_eq(u.hex, Vector2i(0, 3), "the Step moves despite the cooldown")
	assert_eq(u.hp, hp, "no Recoil: a Step ignores the cost")
	assert_eq(u.hero.steps_ready, 0)
	assert_lte(u.hero.group(&"move").remaining, cd, "a Step starts no cooldown")


func test_granted_step_ends_at_the_bell() -> void:
	var s: SocketData = _socket(SocketData.Kind.MOTION)
	s.grants_step = true
	var card: CardData = BF.card(&"gate", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 1)], [s])
	var b: Battle = _battle(BF.hero_class([card]))
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.play(b.tick, u.id, &"gate", b.monsters()[0].id))
	assert_eq(u.hero.steps_ready, 1)
	BF.advance_to(b, b.tick + int(b.rules.bell_seconds * 30) + 1)
	assert_eq(u.hero.steps_ready, 0)
