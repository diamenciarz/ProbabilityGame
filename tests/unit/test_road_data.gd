extends GutTest
## The Road at Dusk data (docs/campaign/road-at-dusk/): the loader, the shape
## of every road resource, and the README's arenas, line limits and lengths.

var book: RoadBook


func before_each() -> void:
	book = RoadBook.load_default()


const HEROES: Array[StringName] = [&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper", &"notary_of_the_deep", &"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter"]


func test_loader_finds_out_the_door_and_every_heros_road() -> void:
	assert_eq(book.roads.size(), 11)
	assert_not_null(book.out_the_door())
	assert_true(book.roads[0].is_out_the_door(), "Out the Door sorts first")
	for id: StringName in HEROES:
		assert_not_null(book.across_town(id), String(id))
	assert_null(book.across_town(&""), "Out the Door is not anyone's Across Town")
	assert_eq(book.find(&"stoker"), book.across_town(&"stoker"))


func test_out_the_door_has_six_beats_and_a_kit_per_hero() -> void:
	var otd: RoadData = book.out_the_door()
	assert_eq(otd.beats.size(), 6)
	for id: StringName in HEROES:
		var kit: RoadKitData = otd.kit_for(id)
		assert_not_null(kit, String(id))
		if kit == null:
			continue
		assert_false(kit.socket_faces.is_empty(), "%s kit names the faces its socket reads" % id)
		assert_false(kit.keepsakes.is_empty() and kit.deck.is_empty(), "%s kit deals its own cards" % id)
	for id: StringName in [&"bellringer", &"underwriter"]:
		var kit: RoadKitData = otd.kit_for(id)
		assert_eq(kit.ally.id, &"carter", "%s meets the carter in beat 6" % id)
		assert_gt(kit.ally_flask, 0)


func test_later_heroes_end_at_the_meeting_spot_of_the_night_they_join() -> void:
	var nights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/nights.json"))
	var unlocked_after: Dictionary = {}
	for n: Variant in nights["nights"]:
		for c: Variant in (n as Dictionary).get("unlock_classes", []):
			unlocked_after[StringName(str(c))] = int((n as Dictionary)["number"])
	for id: StringName in HEROES:
		var want: int = int(unlocked_after.get(id, 0)) + 1
		var r: RoadData = book.across_town(id)
		assert_eq(r.meeting_night, want, "%s ends at Night %d's meeting spot" % [id, want])
		assert_eq(r.arrival, RoadData.MEETING_SPOTS[want - 1], "%s arrival line names that spot" % id)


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
				# Lulled is spent the moment it lands, so no monster ever carries it.
				assert_false(g.statuses.has(&"lulled"), "%s goal %s waits on Lulled, which never stays on a monster" % [where, g.counter])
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
	for id: StringName in HEROES:
		var want: float = 301.0 if id == &"lamplighter" else 296.0
		assert_eq(book.across_town(id).estimate_seconds(), want, "%s Across Town length" % id)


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
