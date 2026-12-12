class_name HexCoord
extends RefCounted
## Axial hex coordinate (q, r) on a pointy-top grid.
##
## Pure value type: no Node or scene dependencies. A hex is HEX_WIDTH px wide
## at 1x (art is authored at 2x). The third cube coordinate is s = -q - r.

## Width of one hex in pixels at 1x (flat side to flat side, horizontal).
const HEX_WIDTH: float = 128.0
## Center-to-corner radius derived from the width: width = sqrt(3) * size.
const HEX_SIZE: float = HEX_WIDTH / sqrt(3.0)
## Height of one hex (corner to corner, vertical).
const HEX_HEIGHT: float = HEX_SIZE * 2.0
## Vertical distance between row centers.
const ROW_SPACING: float = HEX_SIZE * 1.5

## Neighbor offsets, clockwise starting from east.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

var q: int
var r: int


func _init(p_q: int = 0, p_r: int = 0) -> void:
	q = p_q
	r = p_r


static func from_vector(v: Vector2i) -> HexCoord:
	return HexCoord.new(v.x, v.y)


func to_vector() -> Vector2i:
	return Vector2i(q, r)


## Third cube coordinate.
func s() -> int:
	return -q - r


func equals(other: HexCoord) -> bool:
	return other != null and other.q == q and other.r == r


func add(other: HexCoord) -> HexCoord:
	return HexCoord.new(q + other.q, r + other.r)


func subtract(other: HexCoord) -> HexCoord:
	return HexCoord.new(q - other.q, r - other.r)


## Neighbor in a direction 0..5 (see DIRECTIONS).
func neighbor(direction: int) -> HexCoord:
	var d: Vector2i = DIRECTIONS[posmod(direction, 6)]
	return HexCoord.new(q + d.x, r + d.y)


func neighbors() -> Array[HexCoord]:
	var result: Array[HexCoord] = []
	for i: int in 6:
		result.append(neighbor(i))
	return result


## Number of steps between two hexes.
func distance_to(other: HexCoord) -> int:
	var dq: int = q - other.q
	var dr: int = r - other.r
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## Center of this hex in pixels at 1x, with hex (0, 0) centered at the origin.
func to_pixel() -> Vector2:
	var x: float = HEX_WIDTH * (float(q) + float(r) / 2.0)
	var y: float = ROW_SPACING * float(r)
	return Vector2(x, y)


## Hex containing the given pixel position (1x).
static func from_pixel(point: Vector2) -> HexCoord:
	var fr: float = point.y / ROW_SPACING
	var fq: float = point.x / HEX_WIDTH - fr / 2.0
	return round_axial(fq, fr)


## Rounds fractional axial coordinates to the nearest hex (cube rounding).
static func round_axial(fq: float, fr: float) -> HexCoord:
	var fs: float = -fq - fr
	var rq: float = roundf(fq)
	var rr: float = roundf(fr)
	var rs: float = roundf(fs)
	var dq: float = absf(rq - fq)
	var dr: float = absf(rr - fr)
	var ds: float = absf(rs - fs)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return HexCoord.new(int(rq), int(rr))


func _to_string() -> String:
	return "Hex(%d, %d)" % [q, r]
