extends GutTest
## Half-Drowned deck cards (docs/classes/the-half-drowned.md): Remember Her,
## Cough Up Brine, Hold Your Breath, Borrowed Breath, Brackish Bite, Ink Cloud
## and Hands from Below.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## The Half-Drowned's gauge and Move on a test class holding `ids`.
func _hd_class(ids: Array[String]) -> ClassData:
	var cards: Array[CardData] = []
	for id: String in ids:
		cards.append(_card(id))
	var c: ClassData = BF.hero_class(cards, [], 0, null, 30)
	var real: ClassData = load("res://data/classes/the_half_drowned.tres") as ClassData
	c.gauge = real.gauge
	c.move = real.move
	c.id = real.id
	return c


## The Half-Drowned with a monster beside her (direction 0) at tick 1.
func _battle(ids: Array[String], hp: int = 40) -> Battle:
	var b: Battle = BF.make([_hd_class(ids)], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	b.spawn_monster(BF.enemy(hp), u.hex + HexCoord.DIRECTIONS[0])
	BF.advance_to(b, 1)
	u.hero.tray.clear()
	return b


func _play(b: Battle, card: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, dir: int = 0) -> void:
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, card, target, hex, dir))


func _played(b: Battle, card: StringName) -> bool:
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.CARD_PLAYED):
		if e.key == card:
			return true
	return false


func _after(b: Battle, seconds: float) -> void:
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(seconds) + 1)


func test_remember_her_caps_corruption_at_9_and_stops_the_drain() -> void:
	var b: Battle = _battle(["remember_her"])
	var u: Unit = b.heroes()[0]
	u.hero.gauge = 8
	_play(b, &"remember_her", u.id)
	assert_true(u.has_status(&"remember_her"))
	b._gain_gauge(u, 5)
	assert_eq(u.hero.gauge, 9, "the gauge cannot go above 9")
	assert_eq(u.hero.held_by, -1, "the deep cannot take hold")
	var hp: int = u.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp, "no drain at the Bell while it runs")


func test_corruption_drains_without_remember_her() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	u.hero.gauge = 6
	var hp: int = u.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp - 1)


func test_cough_up_brine_spends_corruption_as_healing() -> void:
	var b: Battle = _battle(["cough_up_brine"])
	var u: Unit = b.heroes()[0]
	u.hero.gauge = 5
	u.hp = 10
	_play(b, &"cough_up_brine", u.id)
	assert_eq(u.hero.gauge, 2, "up to 3 Corruption lost")
	assert_eq(u.hp, 16, "2 HP per Corruption lost")


func test_cough_up_brine_needs_corruption() -> void:
	var b: Battle = _battle(["cough_up_brine"])
	var u: Unit = b.heroes()[0]
	u.hero.gauge = 0
	_play(b, &"cough_up_brine", u.id)
	assert_false(_played(b, &"cough_up_brine"))


func test_hold_your_breath_hits_every_unit_beside_her_but_not_her() -> void:
	var b: Battle = _battle(["hold_your_breath"])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	BF.face(b, u, "force_2")
	var hp: int = m.hp
	var own: int = u.hp
	_play(b, &"hold_your_breath", u.id)
	assert_true(_played(b, &"hold_your_breath"))
	assert_eq(m.hp, hp)
	_after(b, 4.0)
	assert_eq(hp - m.hp, 3)
	assert_true(m.has_status(&"proving"), "Ferment: 1 Proving")
	assert_eq(u.hp, own, "the breath leaves through her, not into her")


func test_hold_your_breath_gutters_without_its_charge() -> void:
	var b: Battle = _battle(["hold_your_breath"])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, &"hold_your_breath", u.id)
	_after(b, 4.0)
	assert_eq(m.hp, hp)
	assert_not_null(BF.last_of(b, BattleEvent.Type.FUSE_GUTTERED))


func test_borrowed_breath_pulls_hits_and_backfires_3_s_later() -> void:
	var b: Battle = BF.make([_hd_class(["borrowed_breath"])], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(40), u.hex + HexCoord.DIRECTIONS[0] * 3)
	BF.advance_to(b, 1)
	var hp: int = m.hp
	_play(b, &"borrowed_breath", m.id)
	assert_eq(HexCoord.distance_v(u.hex, m.hex), 1, "pulled to her side")
	assert_eq(hp - m.hp, 3)
	var own: int = u.hp
	_after(b, 3.0)
	assert_eq(own - u.hp, 2, "Backfire 2 on her")
	assert_eq(hp - m.hp, 5, "and on the monster beside her")


func test_brackish_bite_bites_and_corrupts() -> void:
	var b: Battle = _battle(["brackish_bite"])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, &"brackish_bite", m.id)
	assert_eq(hp - m.hp, 2)
	assert_true(m.has_status(&"proving"))
	assert_eq(u.hero.gauge, 1, "Corruption +1")


func test_ink_cloud_hits_monsters_on_three_touching_hexes() -> void:
	var b: Battle = BF.make([_hd_class(["ink_cloud"])], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var at: Vector2i = u.hex + HexCoord.DIRECTIONS[0] * 2
	var a: Unit = b.spawn_monster(BF.enemy(40), at)
	var c: Unit = b.spawn_monster(BF.enemy(40), at + HexCoord.DIRECTIONS[1])
	var far: Unit = b.spawn_monster(BF.enemy(40), at + HexCoord.DIRECTIONS[3] + HexCoord.DIRECTIONS[3])
	BF.advance_to(b, 1)
	assert_eq(b._cards.triangle_hexes(at, 0).size(), 2)
	_play(b, &"ink_cloud", -1, at, 0)
	assert_true(_played(b, &"ink_cloud"))
	assert_eq(a.hp, 39)
	assert_eq(c.hp, 39, "the hex in the next direction clockwise is in the cloud")
	assert_eq(far.hp, 40, "outside the cloud")


func test_hands_from_below_waits_hits_everyone_and_corrupts_when_it_resolves() -> void:
	var b: Battle = BF.make([_hd_class(["hands_from_below"])], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var at: Vector2i = u.hex + HexCoord.DIRECTIONS[0] * 2
	var m: Unit = b.spawn_monster(BF.enemy(40), at)
	BF.advance_to(b, 1)
	u.hero.tray.clear()
	_play(b, &"hands_from_below", -1, at, 0)
	assert_true(_played(b, &"hands_from_below"))
	assert_eq(m.hp, 40, "nothing until the Fuse ends")
	assert_eq(u.hero.gauge, 0, "the Corruption waits for the hands too")
	_after(b, 3.0)
	assert_eq(m.hp, 37)
	assert_true(m.has_status(&"proving"))
	assert_eq(u.hero.gauge, 1, "Corruption +1 when it resolves")


func test_let_it_in_ward_socket_gives_3_per_ward() -> void:
	var b: Battle = _battle(["let_it_in"])
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "ward_1")
	var ward: int = u.ward
	_play(b, &"let_it_in", u.id)
	assert_eq(u.ward - ward, 3)
