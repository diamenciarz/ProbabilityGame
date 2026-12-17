class_name BoardCamera
extends RefCounted
## Local fight camera: wheel zoom, edge pan and the arena clamp.
## It never reads or writes the simulation. `BoardView` copies `zoom` and
## `position` onto its Camera2D.

## HUD bands the fit framing keeps clear, in screen pixels. Same numbers
## BoardView has always used.
const MARGIN_TOP: float = 120.0
const MARGIN_BOTTOM: float = 260.0
const MARGIN_SIDE: float = 40.0
## Scales of the zoom that fits the arena in the free band (the old default).
## Start sits a little wider than that fit. The wheel cannot leave this range.
const START_ZOOM_SCALE: float = 0.85
const MIN_ZOOM_SCALE: float = 0.70
const MAX_ZOOM_SCALE: float = 2.50
## Each wheel notch multiplies zoom by this (a precision wheel uses its factor).
const WHEEL_FACTOR: float = 1.12
## Pointer this close to a screen edge, inclusive, starts an edge pan.
const EDGE_MARGIN_PX: float = 16.0
## Screen pixels per second while the pointer stays in that band.
const EDGE_PAN_SPEED: float = 720.0

## The HUD bands this camera keeps clear. The fight screen sets them from the
## HUD's board area; they start at the constants above.
var margin_top: float = MARGIN_TOP
var margin_bottom: float = MARGIN_BOTTOM
var margin_side: float = MARGIN_SIDE
var zoom: float = 1.0
var position: Vector2 = Vector2.ZERO
## The fit-the-arena zoom from the last `fit`. Limits are scales of this.
var fit_zoom: float = 1.0
var edge_pan_enabled: bool = true
var fitted: bool = false


func min_zoom() -> float:
	return fit_zoom * MIN_ZOOM_SCALE


func max_zoom() -> float:
	return fit_zoom * MAX_ZOOM_SCALE


## Frames `arena` in the free band, then zooms out to the start scale.
func fit(arena: Rect2, view_size: Vector2) -> void:
	if arena.size.x <= 1.0 or arena.size.y <= 1.0 or view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var free: Vector2 = _free_size(view_size)
	fit_zoom = minf(free.x / arena.size.x, free.y / arena.size.y)
	zoom = clampf(fit_zoom * START_ZOOM_SCALE, min_zoom(), max_zoom())
	position = arena.get_center() + _shift()
	clamp_to(arena, view_size)
	fitted = true


## Multiplies zoom by `WHEEL_FACTOR ^ notches` (positive notches zoom in)
## and keeps the world point under `cursor` put, then clamps to the arena.
func zoom_at(cursor: Vector2, view_size: Vector2, notches: float, arena: Rect2) -> void:
	if not fitted or is_zero_approx(notches) or zoom <= 0.0 or view_size.x <= 0.0:
		return
	var next: float = clampf(zoom * pow(WHEEL_FACTOR, notches), min_zoom(), max_zoom())
	if is_equal_approx(next, zoom):
		zoom = next
		return
	var center: Vector2 = view_size * 0.5
	var world: Vector2 = position + (cursor - center) / zoom
	zoom = next
	position = world - (cursor - center) / zoom
	clamp_to(arena, view_size)


## Pans while `cursor` is within `EDGE_MARGIN_PX` of a screen edge.
## No movement unless edge pan is on, the window is focused and the pointer
## is not over the table HUD. Returns true when the position changed.
func pan_edge(cursor: Vector2, view_size: Vector2, delta: float, focused: bool, over_hud: bool, arena: Rect2) -> bool:
	if not edge_pan_enabled or not focused or over_hud or delta <= 0.0 or zoom <= 0.0:
		return false
	var dir: Vector2 = edge_direction(cursor, view_size)
	if dir == Vector2.ZERO:
		return false
	var before: Vector2 = position
	position += dir.normalized() * EDGE_PAN_SPEED * delta / zoom
	clamp_to(arena, view_size)
	return not position.is_equal_approx(before)


## (-1, -1) at the top-left corner, and zero when the pointer is outside the band.
static func edge_direction(cursor: Vector2, view_size: Vector2) -> Vector2:
	var dir: Vector2 = Vector2.ZERO
	if cursor.x <= EDGE_MARGIN_PX:
		dir.x = -1.0
	elif cursor.x >= view_size.x - EDGE_MARGIN_PX:
		dir.x = 1.0
	if cursor.y <= EDGE_MARGIN_PX:
		dir.y = -1.0
	elif cursor.y >= view_size.y - EDGE_MARGIN_PX:
		dir.y = 1.0
	return dir


## True when `pos` is over a HUD control that receives the mouse.
## A control with mouse filter Ignore does not count, but its children can.
static func blocks_pointer(root: Control, pos: Vector2) -> bool:
	if root == null or not root.visible:
		return false
	return _blocks(root, pos)


## Holds the free band (the viewport inside the HUD margins) inside `arena`.
## When the band is larger than the arena, the camera stays on the framed centre.
func clamp_to(arena: Rect2, view_size: Vector2) -> void:
	if zoom <= 0.0 or arena.size.x <= 0.0 or arena.size.y <= 0.0:
		return
	var half: Vector2 = _free_size(view_size) / (2.0 * zoom)
	var shift: Vector2 = _shift()
	var look: Vector2 = position - shift
	look.x = _clamp_axis(look.x, arena.position.x, arena.end.x, half.x)
	look.y = _clamp_axis(look.y, arena.position.y, arena.end.y, half.y)
	position = look + shift


## World rect of the free band. Tests use this to check the clamp.
func free_view_rect(view_size: Vector2) -> Rect2:
	var free: Vector2 = _free_size(view_size) / zoom
	var look: Vector2 = position - _shift()
	return Rect2(look - free * 0.5, free)


## World point under a screen cursor. The camera position is the screen centre.
func world_at(cursor: Vector2, view_size: Vector2) -> Vector2:
	return position + (cursor - view_size * 0.5) / zoom


func _free_size(view_size: Vector2) -> Vector2:
	return Vector2(
		view_size.x - margin_side * 2.0,
		view_size.y - margin_top - margin_bottom
	).max(Vector2(64, 64))


func _shift() -> Vector2:
	return Vector2(0.0, (margin_bottom - margin_top) / 2.0) / zoom


func _clamp_axis(center: float, lo: float, hi: float, half: float) -> float:
	if half * 2.0 >= hi - lo:
		return (lo + hi) * 0.5
	return clampf(center, lo + half, hi - half)


static func _blocks(c: Control, pos: Vector2) -> bool:
	if not c.visible:
		return false
	for child: Node in c.get_children():
		var cc: Control = child as Control
		if cc != null and _blocks(cc, pos):
			return true
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	return c.get_global_rect().has_point(pos)
