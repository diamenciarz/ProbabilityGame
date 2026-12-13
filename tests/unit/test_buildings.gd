extends GutTest
## Building hexes: HP, objective, intent damage, marked tie-break, and a
## loss felling whatever still stands (core rules 1, 6.2, 10, 16.5, 16.6).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type


func _arena(buildings: Array[Vector2i], walls: Array[Vector2i] = []) -> ArenaData:
	var a: ArenaData = BF.arena()
	a.buildings = buildings
	a.walls = walls
	return a


func _rules(hp: int, last_breath: bool = true) -> RulesData:
	var r: RulesData = BF.rules()
	r.building_hp = hp
	r.solo_last_breath = last_breath
	return r


func _marked(offsets: Array[Vector2i], damage: int, marked_range: int) -> IntentData:
	return BF.intent(offsets, damage, IntentData.Speed.STANDARD, IntentData.Anchor.MARKED, marked_range)


func _pair() -> Array[Vector2i]:
	return [Vector2i(0, 0), Vector2i(1, 0)]


func test_building_hex_has_hp_and_blocks() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]))
	var h: Vector2i = Vector2i(1, 0)
	assert_eq(b.board.cell(h), Board.Cell.BUILDING)
	assert_true(b.board.is_solid(h))
	assert_false(b.board.can_stand(b.heroes()[0], h))
	assert_eq(b.board.building_hp_of(h), 12)
	assert_eq(b.board.building_max_hp[h], 12)
	var row: Dictionary = b.result()["buildings"]
	assert_eq(row["start"], 1)
	assert_eq(row["standing"], 1)


func test_intent_damages_a_building_and_zero_hp_fells_it() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]), _rules(8))
	b.spawn_monster(BF.enemy(30, _marked(_pair(), 4, 4), 0), Vector2i(0, 2))
	BF.advance_to(b, 1)
	var it: Intent = b.intents[0]
	assert_true(b.intent_hexes(it).has(Vector2i(1, 0)), "the tie-break covers the building")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.board.building_hp_of(Vector2i(1, 0)), 4)
	assert_eq(b.board.cell(Vector2i(1, 0)), Board.Cell.BUILDING)
	var hit: BattleEvent = BF.last_of(b, T.BUILDING_DAMAGED)
	assert_eq(hit.amount, 4)
	assert_eq(hit.hex, Vector2i(1, 0))
	assert_false(b.ended, "a hurt building does not end the fight")
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(b.board.cell(Vector2i(1, 0)), Board.Cell.STREET)
	assert_eq(b.board.building_hp_of(Vector2i(1, 0)), 0)
	assert_eq(BF.last_of(b, T.BUILDING_FELL).key, &"damage")
	assert_false(b.ended)


func test_aimed_line_strikes_a_building_and_stops() -> void:
	var line: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]), _rules(20))
	b.board.place(b.heroes()[0], Vector2i(2, 0))
	b.spawn_monster(BF.enemy(20, BF.intent(line, 5)), Vector2i(0, 0))
	BF.advance_to(b, 1)
	var hexes: Array[Vector2i] = b.intent_hexes(b.intents[0])
	assert_eq(hexes.size(), 1)
	assert_eq(hexes[0], Vector2i(1, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.heroes()[0].hp, b.heroes()[0].max_hp, "the hero behind the building is safe")
	assert_eq(b.board.building_hp_of(Vector2i(1, 0)), 15)


func test_aimed_line_passes_a_wall_and_stops_on_a_building() -> void:
	var line: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var a: ArenaData = BF.arena()
	a.walls = [Vector2i(1, 0)]
	var b: Battle = BF.make([BF.hero_class()], 1, a)
	b.board.place(b.heroes()[0], Vector2i(2, 0))
	b.spawn_monster(BF.enemy(20, BF.intent(line, 5)), Vector2i(0, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.heroes()[0].hp, b.heroes()[0].max_hp - 5, "a wall does not stop the ray")
	assert_eq(b.board.cell(Vector2i(1, 0)), Board.Cell.WALL)


func test_marked_tie_prefers_a_building_over_fewer_steps() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]))
	b.spawn_monster(BF.enemy(20, _marked(_pair(), 3, 2), 1), Vector2i(-3, 1))
	BF.advance_to(b, 1)
	assert_eq(b.units[b.units.size() - 1].hex, Vector2i(-2, 1), "steps aside to cover the building")
	var hexes: Array[Vector2i] = b.intent_hexes(b.intents[0])
	assert_eq(hexes.size(), 2)
	assert_true(hexes.has(Vector2i(0, 0)))
	assert_true(hexes.has(Vector2i(1, 0)))


func test_marked_tie_prefers_more_heroes_than_buildings() -> void:
	var b: Battle = BF.make([BF.hero_class(), BF.hero_class()], 1, _arena([Vector2i(-1, 0)]))
	b.board.place(b.heroes()[1], Vector2i(1, 0))
	b.spawn_monster(BF.enemy(20, _marked(_pair(), 3, 4), 0), Vector2i(0, 3))
	BF.advance_to(b, 1)
	var hexes: Array[Vector2i] = b.intent_hexes(b.intents[0])
	assert_true(hexes.has(Vector2i(0, 0)))
	assert_true(hexes.has(Vector2i(1, 0)))
	assert_false(hexes.has(Vector2i(-1, 0)))


func test_equal_building_cover_prefers_fewer_steps() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([]))
	b.spawn_monster(BF.enemy(20, _marked([Vector2i(0, 0)], 3, 2), 2), Vector2i(0, 3))
	BF.advance_to(b, 1)
	assert_eq(b.units[b.units.size() - 1].hex, Vector2i(0, 2))
	var marked: Array[Vector2i] = b.intent_hexes(b.intents[0])
	assert_eq(marked.size(), 1)
	assert_eq(marked[0], Vector2i(0, 0))


func test_marked_intent_does_not_aim_at_a_building_alone() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]), _rules(12))
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	b.spawn_monster(BF.enemy(20, _marked([Vector2i(0, 0)], 6, 1), 0), Vector2i(0, 0))
	BF.advance_to(b, 1)
	var aimed_away: Array[Vector2i] = b.intent_hexes(b.intents[0])
	assert_eq(aimed_away.size(), 1)
	assert_eq(aimed_away[0], Vector2i(0, 1))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.board.building_hp_of(Vector2i(1, 0)), 12)
	assert_eq(b.board.cell(Vector2i(1, 0)), Board.Cell.BUILDING)


func test_bump_into_a_building_does_not_damage_it() -> void:
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(EffectData.Kind.PUSH, 2)])
	var b: Battle = BF.make([BF.hero_class([shove])], 1, _arena([Vector2i(0, 2)]))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(0, 1))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"shove", m.id))
	assert_eq(m.hex, Vector2i(0, 1))
	assert_eq(m.hp, 18, "Bump into the building")
	assert_eq(b.board.building_hp_of(Vector2i(0, 2)), 12)
	assert_null(BF.last_of(b, T.BUILDING_DAMAGED))


func test_loss_fells_standing_buildings() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(0, 2)]), _rules(12, false))
	b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 80)), Vector2i(1, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.outcome, "loss")
	assert_eq(b.board.cell(Vector2i(0, 2)), Board.Cell.STREET)
	assert_eq(BF.last_of(b, T.BUILDING_FELL).key, &"loss")
	assert_null(BF.last_of(b, T.BUILDING_DAMAGED))
	var row: Dictionary = b.result()["buildings"]
	assert_eq(row["start"], 1)
	assert_eq(row["standing"], 0)
	assert_eq(row["fallen"], 1)
	assert_eq(row["saved"], 0)


func test_win_saves_buildings_still_standing() -> void:
	var buildings: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 2)]
	var b: Battle = BF.make([BF.hero_class([BF.strike()])], 1, _arena(buildings), _rules(4))
	var m: Unit = b.spawn_monster(BF.enemy(2, _marked(_pair(), 4, 4), 0), Vector2i(0, 3))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.board.cell(Vector2i(1, 0)), Board.Cell.STREET, "the covered hex fell")
	assert_eq(b.board.cell(Vector2i(0, 2)), Board.Cell.BUILDING)
	assert_false(b.ended)
	BF.advance_to(b, 130)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"strike", m.id))
	assert_eq(b.outcome, "win")
	var row: Dictionary = b.result()["buildings"]
	assert_eq(row["start"], 2)
	assert_eq(row["standing"], 1)
	assert_eq(row["fallen"], 1)
	assert_eq(row["saved"], 1)


func test_timeout_leaves_buildings_standing_and_saves_none() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class()], 1, _arena([Vector2i(1, 0)]))
	s.max_seconds = 0.0
	var b: Battle = Battle.new(s)
	b.spawn_monster(BF.enemy(10), Vector2i(2, 0))
	b.step()
	assert_eq(b.outcome, "timeout")
	assert_true(b.board.is_building(Vector2i(1, 0)))
	assert_null(BF.last_of(b, T.BUILDING_FELL))
	var row: Dictionary = b.result()["buildings"]
	assert_eq(row["standing"], 1)
	assert_eq(row["fallen"], 0)
	assert_eq(row["saved"], 0)


func test_standard_arenas_defend_three_buildings_behind_the_heroes() -> void:
	var paths: Array[String] = [
		"res://data/arenas/lockhaven_small.tres",
		"res://data/arenas/lockhaven_medium.tres",
		"res://data/arenas/lockhaven_large.tres",
	]
	for path: String in paths:
		var a: ArenaData = load(path) as ArenaData
		assert_eq(a.buildings.size(), 3, path)
		var board: Board = Board.new(a)
		board.arm_buildings(12)
		for h: Vector2i in a.buildings:
			assert_eq(board.cell(h), Board.Cell.BUILDING, "%s %s" % [path, h])
			assert_eq(board.building_hp_of(h), 12, path)
			assert_false(a.canal.has(h), path)
			assert_false(a.walls.has(h), path)
			assert_false(a.wellsprings.has(h), path)
			assert_false(a.hero_spawns.has(h), path)
			assert_false(a.monster_spawns.has(h), path)
			assert_lte(HexCoord.distance_v(h, Vector2i.ZERO), a.radius, path)


func test_board_view_refreshes_a_building() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, _arena([Vector2i(1, 0)]))
	var view: BoardView = BoardView.new()
	add_child_autofree(view)
	view.setup(b, b.heroes()[0].id)
	await get_tree().process_frame
	view.refresh()
	await get_tree().process_frame
	assert_eq(b.board.building_hp_of(Vector2i(1, 0)), 12)
