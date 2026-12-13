extends GutTest
## Each Night 1 arena defends its building. Tallow Lock has the dry basin
## and the one-hex lane.

const NAMES: Dictionary = {
	&"tallow_quay": "the Lamp-house",
	&"brewers_steps": "the Brewhouse",
	&"tallow_lock": "the Lock-house",
	&"sunken_steps": "the Chapel of the Bell",
}


func _night() -> NightData:
	return load(NightContent.NIGHT1_PATH) as NightData


func _node(arena_id: StringName) -> MapNodeData:
	for node: MapNodeData in _night().map.nodes:
		if node.arena != null and node.arena.id == arena_id:
			return node
	return null


func test_each_arena_defends_its_building() -> void:
	for arena_id: StringName in NAMES:
		var node: MapNodeData = _node(arena_id)
		assert_not_null(node, String(arena_id))
		assert_eq(node.building, NAMES[arena_id], String(arena_id))
		var a: ArenaData = node.arena
		var board: Board = Board.new(a)
		assert_eq(a.buildings.size(), 3, String(arena_id))
		for h: Vector2i in a.buildings:
			assert_eq(board.cell(h), Board.Cell.BUILDING, "%s %s" % [arena_id, h])
			assert_lte(HexCoord.distance_v(h, Vector2i.ZERO), a.radius, String(arena_id))
			assert_false(a.canal.has(h), String(arena_id))
			assert_false(a.walls.has(h), String(arena_id))
			assert_false(a.wellsprings.has(h), String(arena_id))
			assert_false(a.hero_spawns.has(h), String(arena_id))
			assert_false(a.monster_spawns.has(h), String(arena_id))
		if arena_id == &"sunken_steps":
			for h: Vector2i in a.buildings:
				assert_eq(HexCoord.distance_v(h, Vector2i.ZERO), a.radius, "chapel on the rim")
		else:
			for h: Vector2i in a.buildings:
				for spawn: Vector2i in a.hero_spawns:
					assert_lt(h.y, spawn.y, "%s building is north of the heroes" % arena_id)


func test_tallow_lock_lane_is_the_only_street_between_canal_and_heroes() -> void:
	var a: ArenaData = _node(&"tallow_lock").arena
	var board: Board = Board.new(a)
	var lane := Vector2i(0, 0)
	assert_eq(board.cell(lane), Board.Cell.STREET)
	assert_false(_reaches(board, lane), "closing the lane cuts the lock-house off from the canal")
	var cuts: int = 0
	for h: Vector2i in board.hexes():
		if board.cell(h) != Board.Cell.STREET:
			continue
		if not _reaches(board, h):
			cuts += 1
			assert_eq(h, lane)
	assert_eq(cuts, 1)
	for h: Vector2i in a.buildings:
		assert_lt(h.y, lane.y, "the lock-house is north of the lane")
	var canal_south: bool = false
	for h: Vector2i in a.canal:
		if h.y > lane.y:
			canal_south = true
	assert_true(canal_south, "the canal is south of the lane")


func test_tallow_lock_dry_basin_packs_three_around_one_hex() -> void:
	var a: ArenaData = _node(&"tallow_lock").arena
	var board: Board = Board.new(a)
	var best: int = 0
	var at := Vector2i.ZERO
	for h: Vector2i in board.hexes():
		if board.cell(h) != Board.Cell.STREET or h.y <= 0:
			continue
		var n: int = 0
		for d: int in 6:
			var nb: Vector2i = h + HexCoord.DIRECTIONS[d]
			if a.monster_spawns.has(nb) and board.cell(nb) == Board.Cell.STREET:
				n += 1
		if n > best:
			best = n
			at = h
	assert_gte(best, 3, "3+ monster spawns stand adjacent to one dry hex")
	assert_eq(board.cell(at), Board.Cell.STREET)
	assert_false(board.is_water(at))
	assert_gt(at.y, 0, "the basin is south of the gate, on the canal side")


## Street path from a hero spawn to a street hex beside the canal, with `blocked` removed.
func _reaches(board: Board, blocked: Vector2i) -> bool:
	var goals: Dictionary[Vector2i, bool] = {}
	for h: Vector2i in board.hexes():
		if board.cell(h) != Board.Cell.STREET or h == blocked:
			continue
		for d: int in 6:
			if board.is_water(h + HexCoord.DIRECTIONS[d]):
				goals[h] = true
	var seen: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2i] = []
	for h: Vector2i in board.arena.hero_spawns:
		if board.cell(h) == Board.Cell.STREET and h != blocked:
			queue.append(h)
			seen[h] = true
	var i: int = 0
	while i < queue.size():
		var h: Vector2i = queue[i]
		i += 1
		if goals.has(h):
			return true
		for d: int in 6:
			var n: Vector2i = h + HexCoord.DIRECTIONS[d]
			if n == blocked or seen.has(n):
				continue
			if board.cell(n) != Board.Cell.STREET:
				continue
			seen[n] = true
			queue.append(n)
	return false
