extends GutTest
## The Road at Dusk data (docs/campaign/road-at-dusk/): the loader, the shape
## of every road resource, and the README's arenas, line limits and lengths.

var book: RoadBook


func before_each() -> void:
	book = RoadBook.load_default()


func test_loader_finds_out_the_door_and_both_phase_one_roads() -> void:
	assert_eq(book.roads.size(), 3)
	assert_not_null(book.out_the_door())
	assert_true(book.roads[0].is_out_the_door(), "Out the Door sorts first")
	assert_not_null(book.across_town(&"kitchen_witch"))
	assert_not_null(book.across_town(&"stoker"))
	assert_null(book.across_town(&"lamplighter"), "the other heroes' roads come later")
	assert_null(book.across_town(&""), "Out the Door is not anyone's Across Town")
	assert_eq(book.find(&"stoker"), book.across_town(&"stoker"))


func test_out_the_door_has_six_beats_and_a_kit_per_phase_one_hero() -> void:
	var otd: RoadData = book.out_the_door()
	assert_eq(otd.beats.size(), 6)
	for id: StringName in [&"kitchen_witch", &"stoker"]:
		var kit: RoadKitData = otd.kit_for(id)
		assert_not_null(kit, String(id))
		assert_false(kit.socket_faces.is_empty(), "%s kit names the faces its socket reads" % id)
		assert_false(kit.keepsakes.is_empty() and kit.deck.is_empty(), "%s kit deals its own cards" % id)
	assert_null(otd.kit_for(&"lamplighter"))


func test_every_beat_follows_the_readme_rules() -> void:
	for r: RoadData in book.roads:
		var want: int = 1
		for b: RoadBeatData in r.beats:
			var where: String = "%s beat %d" % [r.id, b.index]
			assert_eq(b.index, want, where + " is in order")
			want += 1
			assert_not_null(b.arena, where)
			assert_true(b.street_line.split(" ", false).size() <= 8, where + " street line is at most 8 words")
			assert_true(b.codex_note.split(" ", false).size() <= 20, where + " Codex note is at most 20 words")
			assert_false(b.win.is_empty(), where + " has a success condition")
			assert_gt(b.fail_bell, 0, where + " has a Bell limit")
			assert_false(b.gold.is_empty(), where + " has a Gold goal")
			for g: RoadGoalData in b.win + b.gold:
				assert_true(RoadRunner.COUNTERS.has(g.counter), "%s counter %s" % [where, g.counter])
			if b.edge_hint != null:
				assert_true(RoadRunner.HINT_TRIGGERS.has(b.edge_hint.trigger), "%s hint trigger %s" % [where, b.edge_hint.trigger])
			for w: RoadWaveData in b.waves:
				assert_not_null(w.enemy, where)
				assert_lt(w.bell, b.fail_bell, where + " wave lands before the Bell limit")
			if not b.shuffle and not b.use_kit:
				pass
		var last: RoadBeatData = r.beats.back()
		if not r.is_out_the_door():
			assert_true(last.shuffle or last.deck_order.is_empty(), "%s final fight shuffles its deck" % r.id)
			assert_null(last.edge_hint, "%s final fight has no edge hint" % r.id)


func test_road_decks_hold_only_the_heros_own_cards() -> void:
	for r: RoadData in book.roads:
		if r.is_out_the_door():
			continue
		var cls: ClassData = load("res://data/classes/%s.tres" % r.class_id) as ClassData
		var own: Array[StringName] = []
		for c: CardData in cls.keepsakes + cls.deck:
			own.append(c.id)
		for b: RoadBeatData in r.beats:
			for c: CardData in b.keepsakes + b.deck_order:
				assert_true(own.has(c.id), "%s beat %d: %s is the hero's own card" % [r.id, b.index, c.id])


func test_lengths_match_readme_section_7() -> void:
	assert_eq(book.out_the_door().estimate_seconds(), 271.0, "Out the Door 4 min 31 s")
	assert_eq(book.across_town(&"kitchen_witch").estimate_seconds(), 296.0, "4 min 56 s")
	assert_eq(book.across_town(&"stoker").estimate_seconds(), 296.0, "4 min 56 s")


func test_arenas_match_readme_section_4() -> void:
	var yard: Board = Board.new(load("res://data/arenas/road_yard.tres") as ArenaData)
	assert_eq(_count(yard, Board.Cell.STREET), 37, "yard: 37 street hexes")
	var quay: Board = Board.new(load("res://data/arenas/road_quay.tres") as ArenaData)
	assert_eq(_count(quay, Board.Cell.STREET), 28, "quay: 28 street hexes")
	assert_eq(_count(quay, Board.Cell.CANAL) + _count(quay, Board.Cell.WELLSPRING), 9, "quay: two southern rows of canal")
	assert_eq(_count(quay, Board.Cell.WELLSPRING), 2)
	var lane: Board = Board.new(load("res://data/arenas/road_lane.tres") as ArenaData)
	assert_eq(_count(lane, Board.Cell.STREET), 15, "lane: a 7-hex pocket and 8 hexes of street")
	for q: int in range(2, 10):
		assert_eq(lane.cell(Vector2i(q, -1)), Board.Cell.WALL, "wall north of lane hex %d" % q)
		assert_eq(lane.cell(Vector2i(q, 1)), Board.Cell.CANAL, "canal south of lane hex %d" % q)
	assert_eq(lane.cell(Vector2i(0, -3)), Board.Cell.NONE, "nothing outside the lane")


func test_heckles_are_listed_for_every_road() -> void:
	for r: RoadData in book.roads:
		assert_between(r.heckles.size(), 2, 3, String(r.id))


func _count(b: Board, c: Board.Cell) -> int:
	var n: int = 0
	for h: Vector2i in b.hexes():
		if b.cell(h) == c:
			n += 1
	return n
