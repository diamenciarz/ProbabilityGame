class_name Board
extends RefCounted
## Hex terrain, occupancy and timed terrain effects for one fight.

enum Cell { NONE, STREET, CANAL, WELLSPRING, WALL }

var arena: ArenaData
var _cells: Dictionary[Vector2i, Cell] = {}
var _units: Dictionary[Vector2i, Unit] = {}
## Timed terrain effects: hex -> status data, and Bells left.
var terrain: Dictionary[Vector2i, StatusData] = {}
var terrain_bells: Dictionary[Vector2i, int] = {}
var _hex_list: Array[Vector2i] = []


func _init(p_arena: ArenaData) -> void:
	arena = p_arena
	var rad: int = arena.radius
	for r: int in range(-rad, rad + 1):
		for q: int in range(-rad, rad + 1):
			var h: Vector2i = Vector2i(q, r)
			if HexCoord.distance_v(h, Vector2i.ZERO) <= rad:
				_cells[h] = Cell.STREET
				_hex_list.append(h)
	for h: Vector2i in arena.canal:
		if _cells.has(h):
			_cells[h] = Cell.CANAL
	for h: Vector2i in arena.wellsprings:
		if _cells.has(h):
			_cells[h] = Cell.WELLSPRING
	for h: Vector2i in arena.walls:
		if _cells.has(h):
			_cells[h] = Cell.WALL


func cell(h: Vector2i) -> Cell:
	return _cells.get(h, Cell.NONE)


func hexes() -> Array[Vector2i]:
	return _hex_list


func is_water(h: Vector2i) -> bool:
	var c: Cell = cell(h)
	return c == Cell.CANAL or c == Cell.WELLSPRING


## Blocks movement and lines (walls and off-map).
func is_solid(h: Vector2i) -> bool:
	var c: Cell = cell(h)
	return c == Cell.NONE or c == Cell.WALL


func unit_at(h: Vector2i) -> Unit:
	return _units.get(h, null)


func place(u: Unit, h: Vector2i) -> void:
	if _units.get(h, null) == u:
		return
	if _units.get(u.hex, null) == u:
		_units.erase(u.hex)
	u.hex = h
	_units[h] = u


func remove(u: Unit) -> void:
	if _units.get(u.hex, null) == u:
		_units.erase(u.hex)


## Whether `u` may stand on `h` by its own movement (ignores occupancy).
func can_stand(u: Unit, h: Vector2i) -> bool:
	if is_solid(h):
		return false
	if is_water(h) and not (u.canal_born or u.canal_walker):
		return false
	if u.canal_born and terrain.has(h) and terrain[h].terrain_blocks_canal_born:
		return false
	return true


func is_free(u: Unit, h: Vector2i) -> bool:
	return can_stand(u, h) and unit_at(h) == null


## Hexes `u` can reach within `steps` moves, with the step count, BFS order.
func reachable(u: Unit, steps: int) -> Dictionary[Vector2i, int]:
	var seen: Dictionary[Vector2i, int] = {u.hex: 0}
	var frontier: Array[Vector2i] = [u.hex]
	for d: int in range(1, steps + 1):
		var next: Array[Vector2i] = []
		for h: Vector2i in frontier:
			for i: int in 6:
				var n: Vector2i = h + HexCoord.DIRECTIONS[i]
				if seen.has(n) or not is_free(u, n):
					continue
				seen[n] = d
				next.append(n)
		frontier = next
	return seen


## Nearest free hex for `u` to stand on, searching outwards from `h`.
## `want_street` restricts to street hexes (climbing out of the canal).
func nearest_free(u: Unit, h: Vector2i, want_street: bool) -> Vector2i:
	var best: Vector2i = h
	var best_d: int = 1 << 30
	for c: Vector2i in _hex_list:
		if unit_at(c) != null or is_solid(c):
			continue
		if want_street and cell(c) != Cell.STREET:
			continue
		if not want_street and not can_stand(u, c) and not is_water(c):
			continue
		var d: int = HexCoord.distance_v(c, h)
		if d < best_d:
			best_d = d
			best = c
	return best


## Hexes from `origin` along `direction` for up to `length`, stopping at walls.
func line(origin: Vector2i, direction: int, length: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var h: Vector2i = origin
	for i: int in length:
		h += HexCoord.DIRECTIONS[posmod(direction, 6)]
		if is_solid(h):
			break
		out.append(h)
	return out
