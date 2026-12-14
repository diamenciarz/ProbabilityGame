extends GutTest
## Overheat (core rules 8.1 and 16.4): the Boiler's reset melts butter on the
## Stoker's hex and the six adjacent hexes, then deals its damage.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _stoker() -> Battle:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _ring(center: Vector2i) -> Array[Vector2i]:
	var hexes: Array[Vector2i] = [center]
	for i: int in 6:
		hexes.append(center + HexCoord.DIRECTIONS[i])
	return hexes


func test_boiler_content_melts_butter_on_overheat() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	assert_true(c.gauge.at_max_melts_butter, "the Boiler resource opts in")
	assert_false((load("res://data/classes/the_half_drowned.tres") as ClassData).gauge.at_max_melts_butter)


func test_overheat_melts_the_ring_and_deals_its_damage() -> void:
	var b: Battle = _stoker()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var ring: Array[Vector2i] = _ring(u.hex)
	var far: Vector2i = Vector2i(2, 0)
	var laid: Array[Vector2i] = []
	laid.assign(ring)
	laid.append(far)
	b.lay_butter(u, laid)
	u.hero.gauge = 9
	b._gain_gauge(u, 1)
	for h: Vector2i in ring:
		assert_false(b.board.butter.has(h), "Overheat melts %s" % h)
	assert_true(b.board.butter.has(far), "butter two hexes away stays")
	var melted: BattleEvent = BF.last_of(b, BattleEvent.Type.BUTTER_MELTED)
	assert_not_null(melted)
	assert_eq(melted.hexes.size(), ring.size())
	assert_false(melted.hexes.has(far))
	assert_eq(u.hero.gauge, 0, "Boiler resets, and the 3 self damage does not refill it")
	assert_eq(u.hp, u.max_hp - 3, "3 to yourself")
	assert_eq(m.hp, 24, "6 to the adjacent unit")


func test_lost_hp_that_fills_the_boiler_overheats() -> void:
	var b: Battle = _stoker()
	var u: Unit = b.heroes()[0]
	b.lay_butter(u, [u.hex] as Array[Vector2i])
	u.hero.gauge = 9
	b._deal_damage(null, u, 1, -1, false, &"hit")
	assert_false(b.board.butter.has(u.hex))
	assert_eq(u.hero.gauge, 0)
	assert_eq(u.hp, u.max_hp - 4, "the hit, then Overheat's 3, which does not feed the Boiler")


func test_gauge_below_max_does_not_melt() -> void:
	var b: Battle = _stoker()
	var u: Unit = b.heroes()[0]
	b.lay_butter(u, [u.hex, Vector2i(1, 0)] as Array[Vector2i])
	u.hero.gauge = 8
	b._gain_gauge(u, 1)
	assert_eq(u.hero.gauge, 9)
	assert_true(b.board.butter.has(u.hex))
	assert_true(b.board.butter.has(Vector2i(1, 0)))


func test_melt_follows_the_gauge_flag() -> void:
	var c: ClassData = (load("res://data/classes/stoker.tres") as ClassData).duplicate() as ClassData
	var g: GaugeData = GaugeData.new()
	g.id = &"boiler"
	g.max_value = 10
	g.at_max_adjacent_damage = 6
	g.at_max_self_damage = 3
	g.at_max_melts_butter = false
	c.gauge = g
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.lay_butter(u, [u.hex, Vector2i(1, 0)] as Array[Vector2i])
	u.hero.gauge = 9
	b._gain_gauge(u, 1)
	assert_true(b.board.butter.has(u.hex), "damage alone does not melt")
	assert_true(b.board.butter.has(Vector2i(1, 0)))
	assert_eq(m.hp, 24)
	assert_eq(u.hero.gauge, 0)


func test_take_hold_does_not_melt_butter() -> void:
	var c: ClassData = BF.hero_class([])
	c.gauge = (load("res://data/classes/the_half_drowned.tres") as ClassData).gauge
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	b.lay_butter(u, [u.hex, Vector2i(1, 0)] as Array[Vector2i])
	b._gain_gauge(u, 10)
	assert_eq(u.hero.held_by, 0, "Corruption takes hold instead of Overheating")
	assert_true(b.board.butter.has(u.hex))
	assert_true(b.board.butter.has(Vector2i(1, 0)))


func test_overheat_does_not_fill_an_adjacent_stokers_boiler() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var b: Battle = BF.make([c, c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var v: Unit = b.heroes()[1]
	b.board.place(v, u.hex + HexCoord.DIRECTIONS[0])
	v.hero.gauge = 9
	u.hero.gauge = 9
	b._gain_gauge(u, 1)
	assert_eq(v.hp, v.max_hp - 6, "the ally beside him takes the 6")
	assert_eq(v.hero.gauge, 9, "Overheat damage never fills a Boiler, so it cannot chain")
