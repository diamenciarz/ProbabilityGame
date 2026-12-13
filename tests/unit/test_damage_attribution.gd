extends GutTest
## Damage is credited to the card that caused it, also when it lands later
## or through something else: Exposed and Corroded bonuses, Pressure vents,
## redirected intents, Bumps, summons and Binding Contract.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero at (0, 0) holding `cards`, at tick 1, with a far monster
## keeping the fight running.
func _battle(cards: Array[CardData]) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards)], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


## Plays `id` now, readying its slot first.
func _play(b: Battle, id: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, dir: int = 0) -> void:
	var u: Unit = b.heroes()[0]
	for i: int in u.hero.hand.slots.size():
		var k: CardData = u.hero.hand.keepsake_of[i]
		if k != null and k.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	u.hero.volley_count = 0
	BF.act(b, BattleCommand.play(0, u.id, id, target, hex, dir))


## [damage, indirect damage] credited to `card` for the first hero.
func _stat(b: Battle, card: StringName) -> Array:
	var st: Array = b.heroes()[0].hero.card_stat(card)
	return [st[1], st[4]]


## Last DAMAGE event on `target`.
func _hit(b: Battle, target: Unit) -> BattleEvent:
	var out: BattleEvent = null
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.DAMAGE):
		if e.target == target.id:
			out = e
	return out


func _share(e: BattleEvent, card: String) -> int:
	for row: Dictionary in e.shares:
		if row["card"] == card:
			return int(row["amount"])
	return 0


func test_exposed_bonus_goes_to_the_lamp_card() -> void:
	var b: Battle = _battle([_card("light_a_lamp"), BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_play(b, &"light_a_lamp", -1, Vector2i(2, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_true(m.has_status(&"exposed"))
	_play(b, &"strike", m.id)
	assert_eq(m.hp, 24, "lamp 1, then 2 + Exposed 3")
	var e: BattleEvent = _hit(b, m)
	assert_eq(e.source_card, &"strike", "the hit's own card")
	assert_eq(e.source_hero, u.id)
	assert_eq(_share(e, "strike"), 2)
	assert_eq(_share(e, "light_a_lamp"), 3)
	assert_eq(_stat(b, &"strike"), [2, 0])
	assert_eq(_stat(b, &"light_a_lamp"), [4, 3], "1 on placement, 3 indirect")
	assert_eq(u.hero.damage_dealt, 6)
	var d: Dictionary = e.to_dict()
	assert_eq(d["source_card"], "strike")
	assert_eq((d["shares"] as Array).size(), 2)


func test_pressure_vent_is_split_by_the_cards_that_added_stacks() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var pressure: StatusData = b.rules.status(&"pressure")
	b._apply_status(m, pressure, 3, u, -1, &"pilot_flame")
	b._apply_status(m, pressure, 1, u, -1, &"other_card")
	assert_false(m.has_status(&"pressure"), "vented at 4")
	assert_eq(m.hp, 26)
	var e: BattleEvent = _hit(b, m)
	assert_eq(e.key, &"vent")
	assert_eq(e.source_card, &"other_card", "the last stack's card")
	assert_eq(_share(e, "pilot_flame"), 3)
	assert_eq(_share(e, "other_card"), 1)
	assert_eq(_stat(b, &"pilot_flame"), [3, 3])


func test_forced_vent_gives_half_to_the_pressure() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	b._apply_status(m, b.rules.status(&"pressure"), 2, u, -1, &"pilot_flame")
	b._vent(m, 0, &"", u.id, &"blow_the_valve")
	assert_eq(m.hp, 26)
	assert_eq(_stat(b, &"pilot_flame"), [2, 2])
	assert_eq(_stat(b, &"blow_the_valve"), [2, 2])


func test_pilot_flame_pressure_carries_the_rite_card() -> void:
	var b: Battle = _battle([_card("light_a_lamp"), _card("pilot_flame")])
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	_play(b, &"light_a_lamp", -1, Vector2i(2, 0))
	_play(b, &"pilot_flame")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(far.statuses[&"pressure"].source_card, &"pilot_flame")
	assert_eq(far.statuses[&"exposed"].source_card, &"light_a_lamp")


func test_redirected_intent_is_credited_to_amend_the_clause() -> void:
	var b: Battle = BF.make([BF.hero_class([_card("amend_the_clause")])])
	var lamprey: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var other: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, 1))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"amend_the_clause", lamprey.id))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(other.hp, 22)
	var e: BattleEvent = _hit(b, other)
	assert_eq(e.source_card, &"amend_the_clause")
	assert_eq(e.source_hero, b.heroes()[0].id)
	assert_eq(_stat(b, &"amend_the_clause"), [8, 8])


func test_bump_into_the_gate_credits_its_extra_to_the_gate() -> void:
	var b: Battle = _battle([_card("rusted_lock_gate"), BF.strike(&"strike", 1)])
	var u: Unit = b.heroes()[0]
	_play(b, &"rusted_lock_gate", -1, Vector2i(1, 0), 0)
	assert_eq(b.board.unit_at(Vector2i(1, 0)).summon_card, &"rusted_lock_gate")
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b._push(m, 3, 1, u.id)
	assert_eq(m.hp, 28, "Bump 1 + 1 extra")
	var e: BattleEvent = _hit(b, m)
	assert_eq(e.key, &"bump")
	assert_eq(_share(e, "rusted_lock_gate"), 1)
	assert_eq(_share(e, ""), 1, "a push from no card")
	assert_eq(m.statuses[&"corroded"].source_card, &"rusted_lock_gate")
	_play(b, &"strike", m.id)
	assert_eq(m.hp, 26, "1 + Corroded 1")
	assert_eq(_stat(b, &"rusted_lock_gate"), [2, 2], "gate extra + Corroded")
	assert_eq(_stat(b, &"strike"), [1, 0])


func test_bump_from_a_card_push_goes_to_that_card() -> void:
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.PUSH, 1)])
	var b: Battle = _battle([shove])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, &"shove", m.id)
	assert_eq(m.hp, 29)
	assert_eq(_hit(b, m).key, &"bump")
	assert_eq(_hit(b, m).source_card, &"shove")
	assert_eq(_stat(b, &"shove"), [2, 0], "both monsters' Bump damage")


func test_skid_collision_goes_to_the_pushing_card() -> void:
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.PUSH, 1)])
	var b: Battle = _battle([shove])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	b.lay_butter(u, [Vector2i(2, 0)] as Array[Vector2i])
	_play(b, &"shove", m.id)
	assert_eq(m.hex, Vector2i(3, 0), "skidded into the other monster")
	assert_eq(_hit(b, m).key, &"skid")
	assert_eq(_hit(b, m).source_card, &"shove")
	assert_gt(int(_stat(b, &"shove")[0]), 0)


func test_vent_push_into_a_monster_is_credited_to_the_pressure_card() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(5, 0))
	b._apply_status(m, b.rules.status(&"pressure"), 4, u, -1, &"pilot_flame")
	assert_lt(near.hp, 30, "pushed into the monster behind")
	assert_eq(_hit(b, near).source_card, &"pilot_flame")


func test_summon_hits_carry_the_summon_card() -> void:
	var b: Battle = _battle([_card("wind_a_lamb")])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_lt(m.hp, 30, "the lamb nibbled")
	var e: BattleEvent = _hit(b, m)
	assert_eq(e.source_card, &"wind_a_lamb")
	assert_eq(e.source_hero, b.heroes()[0].id)
	assert_eq(int(_stat(b, &"wind_a_lamb")[0]), 30 - m.hp)


func test_binding_contract_passes_damage_to_the_partner() -> void:
	var b: Battle = _battle([_card("binding_contract"), BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var c: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	b.give_face(u, Face.Kind.PIPS, 3)
	_play(b, &"binding_contract", a.id)
	assert_true(a.has_status(&"binding_contract"))
	assert_eq(a.statuses[&"binding_contract"].partner_id, c.id)
	assert_eq(c.statuses[&"binding_contract"].partner_id, a.id)
	_play(b, &"strike", a.id)
	assert_eq(a.hp, 28)
	assert_eq(c.hp, 28, "the same damage, no chain back")
	var e: BattleEvent = _hit(b, c)
	assert_eq(e.key, &"binding_contract")
	assert_eq(e.source_card, &"binding_contract")
	assert_eq(_stat(b, &"binding_contract"), [2, 2])
	assert_eq(_stat(b, &"strike"), [2, 0])


func test_binding_contract_needs_two_monsters() -> void:
	var b: Battle = _battle([_card("binding_contract")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.give_face(u, Face.Kind.PIPS, 3)
	_play(b, &"binding_contract", a.id)
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs a second monster")


func test_sim_card_rows_include_indirect_damage() -> void:
	var r: Dictionary = FightRunner.run_batch(2, 42, {"classes": ["lamplighter"]})
	var lamp: Dictionary = r["summary"]["cards"]["light_a_lamp"]
	assert_true(lamp.has("indirect_damage"))
	assert_gt(int(lamp["indirect_damage"]), 0, "Exposed bonuses reach Light a Lamp")
	assert_gt(int(lamp["damage"]), int(lamp["indirect_damage"]), "placing the lamp is direct damage")
	var total: int = 0
	var hero: Dictionary = r["results"][0]["heroes"][0]
	for id: String in hero["cards"]:
		total += int(hero["cards"][id]["damage"])
	assert_lte(total, int(hero["damage_dealt"]), "card damage never exceeds hero damage")


func test_a_bonus_from_another_hero_is_their_support() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike_a", 2)]), BF.hero_class([BF.strike(&"strike_b", 2)])], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var a: Unit = b.heroes()[0]
	var hitter: Unit = b.heroes()[1]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-1, 1))
	b._apply_status(m, b.rules.status(&"exposed"), 1, a, -1, &"light_a_lamp")
	BF.act(b, BattleCommand.play(0, hitter.id, &"strike_b", m.id))
	assert_eq(m.hp, 25)
	assert_eq(hitter.hero.damage_dealt, 5, "the hitter keeps the whole hit")
	assert_eq(a.hero.damage_dealt, 0)
	assert_eq(a.hero.support_damage, 3)
	assert_eq(a.hero.card_stat(&"light_a_lamp")[1], 3)
	assert_eq(hitter.hero.card_stat(&"strike_b")[1], 2)
	var e: BattleEvent = _hit(b, m)
	assert_eq(e.source_hero, hitter.id)
	assert_eq(e.shares[1]["hero"], a.id)


func test_kick_collision_is_credited_to_the_kicking_card() -> void:
	var kick: DrawbackData = DrawbackData.new()
	kick.kind = DrawbackData.Kind.KICK
	kick.amount = 1
	var card: CardData = BF.strike(&"shove", 2, 3.0, 1)
	card.drawbacks = [kick]
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var behind: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-1, 0))
	_play(b, &"shove", m.id)
	assert_eq(u.hex, Vector2i(0, 0), "blocked by the monster behind")
	assert_eq(behind.hp, 29, "Bump 1")
	assert_eq(_hit(b, behind).source_card, &"shove")
	assert_eq(_stat(b, &"shove"), [3, 0], "2 from the hit, 1 from the Kick's Bump")
