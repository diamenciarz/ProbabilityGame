extends GutTest
## Friendly fire the player can read and avoid: Spore Bloom's marked patch,
## Drag Under beside a monster, Blow the Valve's ally-sparing [W], and the
## batch bot keeping out of its own and its allies' harm.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _battle(classes: Array[ClassData]) -> Battle:
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func test_drag_under_can_surface_beside_a_monster() -> void:
	var c: ClassData = BF.hero_class([])
	c.move = load("res://data/moves/drag_under.tres") as MoveData
	var b: Battle = _battle([c])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), u.hex + Vector2i(3, 0))
	var opt: MoveOption = b.move_option(u)
	var beside: int = 0
	for h: Vector2i in opt.destinations:
		if HexCoord.distance_v(h, m.hex) == 1:
			beside += 1
	assert_gt(beside, 0, "a free hex beside the monster is a landing hex")


func test_valve_ward_socket_spares_adjacent_allies() -> void:
	var stoker: ClassData = BF.hero_class([_card("blow_the_valve")])
	stoker.gauge = (load("res://data/classes/stoker.tres") as ClassData).gauge
	var b: Battle = _battle([stoker, BF.hero_class([])])
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var ally_hex: Vector2i = u.hex + HexCoord.DIRECTIONS[0]
	b.board.place(ally, ally_hex)
	var m: Unit = b.spawn_monster(BF.enemy(30), u.hex + HexCoord.DIRECTIONS[3])
	u.hero.gauge = 5
	BF.face(b, u, "ward_1")
	BF.act(b, BattleCommand.play(0, u.id, &"blow_the_valve"))
	assert_eq(30 - m.hp, 5, "the monster takes the Boiler")
	assert_eq(ally.hp, ally.max_hp, "the ally takes nothing")
	assert_eq(ally.hex, ally_hex, "and is not pushed")
	assert_eq(u.hero.gauge, 0)


func test_bot_aims_the_patch_away_from_heroes_and_reads_it_as_danger() -> void:
	var c: ClassData = BF.hero_class([_card("spore_bloom")])
	c.gauge = (load("res://data/classes/the_half_drowned.tres") as ClassData).gauge
	var b: Battle = _battle([c, BF.hero_class([])])
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, u.hex + Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30), u.hex + Vector2i(3, 0))
	b.spawn_monster(BF.enemy(30), u.hex + Vector2i(0, 3))
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var plan: Array = bot._patch_plan(b, u, _card("spore_bloom"))
	assert_false(plan.is_empty())
	var cmd: BattleCommand = plan[1]
	assert_gt(HexCoord.distance_v(cmd.target_hex, ally.hex), 1, "no hero in the patch")
	assert_gt(HexCoord.distance_v(cmd.target_hex, u.hex), 1)
	BF.act(b, cmd)
	var danger: Dictionary[Vector2i, int] = bot._danger(b)
	assert_true(danger.has(cmd.target_hex), "the live patch counts as danger")


func test_bot_does_not_steam_dash_through_an_ally() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var b: Battle = _battle([c, BF.hero_class([])])
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, u.hex + HexCoord.DIRECTIONS[0])
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var opt: MoveOption = b.move_option(u)
	for h: Vector2i in opt.destinations:
		var through: bool = bot._path_hits_ally(b, u, opt.paths.get(h, []))
		var path: Array = opt.paths.get(h, [])
		assert_eq(through, path.has(ally.hex), "path to %s" % h)
	var none: Dictionary[Vector2i, int] = {}
	var dest: Vector2i = bot._move_dest(b, u, none, true)
	var path2: Array = opt.paths.get(dest, [])
	assert_false(path2.has(ally.hex), "the chosen dash does not pass the ally")


func test_bot_keeps_clear_of_a_nearly_full_boiler() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var b: Battle = _battle([c, BF.hero_class([])])
	var stoker: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var none: Dictionary[Vector2i, int] = {}
	var beside: Vector2i = stoker.hex + HexCoord.DIRECTIONS[0]
	stoker.hero.gauge = c.gauge.max_value - BotPolicy.HOT_GAUGE_MARGIN - 1
	assert_false(bot._with_hot_gauges(b, ally, none).has(beside), "a cool Boiler marks nothing")
	stoker.hero.gauge = c.gauge.max_value - BotPolicy.HOT_GAUGE_MARGIN
	assert_eq(bot._with_hot_gauges(b, ally, none).get(beside, 0), c.gauge.at_max_adjacent_damage, "allies read the hot Stoker's ring as danger")
	assert_true(bot._with_hot_gauges(b, stoker, none).has(ally.hex + HexCoord.DIRECTIONS[0]), "the hot Stoker keeps out of the ally's ring")
	assert_true(none.is_empty(), "the shared danger map is not changed")
