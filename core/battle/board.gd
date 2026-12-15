class_name Board
extends RefCounted
## Hex terrain, occupancy and timed terrain effects for one fight.

enum Cell { NONE, STREET, CANAL, WELLSPRING, WALL, BUILDING }

var arena: ArenaData
var _cells: Dictionary[Vector2i, Cell] = {}
var _units: Dictionary[Vector2i, Unit] = {}
## Timed terrain effects: hex -> status data, and Bells left.
var terrain: Dictionary[Vector2i, StatusData] = {}
var terrain_bells: Dictionary[Vector2i, int] = {}
## Who laid it: hex -> [credit unit id, card id], for damage it deals.
var terrain_source: Dictionary[Vector2i, Array] = {}
var _hex_list: Array[Vector2i] = []
## Butter (core rules 8.1): hex -> Bells left, hex -> hero who laid it,
## hex -> laying order (oldest melts first when a hero runs over the cap).
var butter: Dictionary[Vector2i, int] = {}
var butter_owner: Dictionary[Vector2i, int] = {}
## Card that laid each butter hex ("" for a Move).
var butter_card: Dictionary[Vector2i, StringName] = {}
var butter_order: Dictionary[Vector2i, int] = {}
var _parents: Dictionary[Vector2i, Vector2i] = {}
## Flooded street hexes (High Water): hex -> Bells left. They are canal until then.
var flood: Dictionary[Vector2i, int] = {}
## Standing building hexes: current HP and the HP they started with.
var building_hp: Dictionary[Vector2i, int] = {}
var building_max_hp: Dictionary[Vector2i, int] = {}


func _init(p_arena: ArenaData) -> void:
	arena = p_arena
	if not arena.streets.is_empty():
		var listed: Array[Vector2i] = arena.streets.duplicate()
		for extra: Array[Vector2i] in [arena.canal, arena.wellsprings, arena.walls, arena.buildings]:
			listed.append_array(extra)
		listed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		for h: Vector2i in listed:
			if not _cells.has(h):
				_cells[h] = Cell.STREET
				_hex_list.append(h)
	else:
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
	for h: Vector2i in arena.buildings:
		if _cells.has(h):
			_cells[h] = Cell.BUILDING


func cell(h: Vector2i) -> Cell:
	return _cells.get(h, Cell.NONE)


func hexes() -> Array[Vector2i]:
	return _hex_list


func is_water(h: Vector2i) -> bool:
	var c: Cell = cell(h)
	return c == Cell.CANAL or c == Cell.WELLSPRING


## Blocks movement and lines (walls, buildings and off-map).
func is_solid(h: Vector2i) -> bool:
	var c: Cell = cell(h)
	return c == Cell.NONE or c == Cell.WALL or c == Cell.BUILDING


func is_building(h: Vector2i) -> bool:
	return cell(h) == Cell.BUILDING


## Standing building hexes, in board order.
func building_hexes() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h: Vector2i in _hex_list:
		if is_building(h):
			out.append(h)
	return out


func building_hp_of(h: Vector2i) -> int:
	var hp: int = building_hp.get(h, 0)
	return hp


## Gives every standing building `hp`. Called once when the fight starts.
func arm_buildings(hp: int) -> void:
	for h: Vector2i in building_hexes():
		building_hp[h] = hp
		building_max_hp[h] = hp


## The building on `h` is gone. The hex becomes street.
func fall_building(h: Vector2i) -> void:
	set_cell(h, Cell.STREET)


## Changes a hex's terrain (flooding, a building falling).
func set_cell(h: Vector2i, c: Cell) -> void:
	if not _cells.has(h):
		return
	_cells[h] = c
	if c != Cell.BUILDING:
		building_hp.erase(h)
		building_max_hp.erase(h)


## Whether an object on `h` blocks lines (Rusted Lock Gate, cheese wheel).
func blocks_line(h: Vector2i) -> bool:
	var v: Unit = unit_at(h)
	return v != null and v.summon != null and v.summon.blocks_lines


func beside_canal(h: Vector2i) -> bool:
	for d: int in 6:
		if is_water(h + HexCoord.DIRECTIONS[d]):
			return true
	return false


## Up to `count` connected street hexes beside a canal, starting at `start`
## (High Water), in breadth-first order. Empty if `start` does not qualify.
func flood_hexes(start: Vector2i, count: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if cell(start) != Cell.STREET or not beside_canal(start):
		return out
	out.append(start)
	var i: int = 0
	while i < out.size() and out.size() < count:
		for d: int in 6:
			var n: Vector2i = out[i] + HexCoord.DIRECTIONS[d]
			if out.size() < count and not out.has(n) and cell(n) == Cell.STREET and beside_canal(n):
				out.append(n)
		i += 1
	return out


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
	if u.canal_bound and not is_water(h):
		return false
	return true


## Off the map. Walls and buildings sit inside the arena and are not this edge.
func is_arena_edge(h: Vector2i) -> bool:
	return cell(h) == Cell.NONE


## Closest water hex `u` can stand on that is empty or already holds `u`.
## Equal distances keep the first hex in board order. Returns `from` when
## no such hex exists.
func nearest_water(u: Unit, from: Vector2i) -> Vector2i:
	var best: Vector2i = from
	var best_d: int = 1 << 30
	for c: Vector2i in _hex_list:
		if not is_water(c) or not can_stand(u, c):
			continue
		var occ: Unit = unit_at(c)
		if occ != null and occ != u:
			continue
		var d: int = HexCoord.distance_v(c, from)
		if d < best_d:
			best_d = d
			best = c
	return best


func is_free(u: Unit, h: Vector2i) -> bool:
	return can_stand(u, h) and unit_at(h) == null


## Hexes `u` can reach within `steps` moves, with the step count, BFS order.
## `avoid_butter` keeps the search off butter hexes (monsters, core rules 8.1).
## The search's parent links are kept for path_to().
func reachable(u: Unit, steps: int, avoid_butter: bool = false) -> Dictionary[Vector2i, int]:
	var seen: Dictionary[Vector2i, int] = {u.hex: 0}
	_parents = {}
	var frontier: Array[Vector2i] = [u.hex]
	for d: int in range(1, steps + 1):
		var next: Array[Vector2i] = []
		for h: Vector2i in frontier:
			for i: int in 6:
				var n: Vector2i = h + HexCoord.DIRECTIONS[i]
				if seen.has(n) or not is_free(u, n) or (avoid_butter and butter.has(n)):
					continue
				seen[n] = d
				_parents[n] = h
				next.append(n)
		frontier = next
	return seen


## Path from the last reachable() origin to `dest`, origin excluded.
func path_to(dest: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var h: Vector2i = dest
	while _parents.has(h):
		out.push_front(h)
		h = _parents[h]
	return out


## A copy of the path links reachable() stores, so a read-only query can
## put them back.
func copy_path_parents() -> Dictionary[Vector2i, Vector2i]:
	var copy: Dictionary[Vector2i, Vector2i] = {}
	for h: Vector2i in _parents:
		copy[h] = _parents[h]
	return copy


func restore_path_parents(copy: Dictionary[Vector2i, Vector2i]) -> void:
	_parents.clear()
	for h: Vector2i in copy:
		_parents[h] = copy[h]


## Nearest free hex for `u` to stand on, searching outwards from `h`.
## `want_street` restricts to street hexes (climbing out of the canal).
## When `use_vacant` is set, `vacant_hex` counts as empty: the preview of a
## climb asks this while the unit still stands on the hex it is leaving.
func nearest_free(u: Unit, h: Vector2i, want_street: bool, vacant_hex: Vector2i = Vector2i.ZERO, use_vacant: bool = false) -> Vector2i:
	var best: Vector2i = h
	var best_d: int = 1 << 30
	for c: Vector2i in _hex_list:
		var taken: bool = unit_at(c) != null and not (use_vacant and c == vacant_hex)
		if taken or is_solid(c):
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


## The butter trail connected to `h` (empty if `h` has none).
func butter_trail(h: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not butter.has(h):
		return out
	out.append(h)
	var i: int = 0
	while i < out.size():
		for d: int in 6:
			var n: Vector2i = out[i] + HexCoord.DIRECTIONS[d]
			if butter.has(n) and not out.has(n):
				out.append(n)
		i += 1
	return out


## Direction 0..5 if `to` lies on a straight line from `from`, else -1.
static func line_direction(from: Vector2i, to: Vector2i) -> int:
	var dist: int = HexCoord.distance_v(from, to)
	if dist == 0:
		return -1
	for d: int in 6:
		if from + HexCoord.DIRECTIONS[d] * dist == to:
			return d
	return -1


## Hexes from `origin` along `direction` for up to `length`, stopping at walls
## and buildings, and after an object that blocks lines.
func line(origin: Vector2i, direction: int, length: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var h: Vector2i = origin
	for i: int in length:
		h += HexCoord.DIRECTIONS[posmod(direction, 6)]
		if is_solid(h):
			break
		out.append(h)
		if blocks_line(h):
			break
	return out


## Hexes on the straight hex line from `from` to `to`, `from` excluded and
## `to` included (cube interpolation, nudged so ties fall one way).
static func hex_line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n: int = HexCoord.distance_v(from, to)
	for i: int in range(1, n + 1):
		var t: float = float(i) / float(n)
		var q: float = lerpf(float(from.x) + 1e-6, float(to.x) + 1e-6, t)
		var r: float = lerpf(float(from.y) + 2e-6, float(to.y) + 2e-6, t)
		out.append(HexCoord.round_axial(q, r).to_vector())
	return out
