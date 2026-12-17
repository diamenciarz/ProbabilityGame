class_name HintView
extends Control
## Draws the HintDirector's current hint (first-night.md 2.1): a short line at
## an edge of the screen with a pointer to what it means. It picks the edge
## spot nearest its target whose box covers no telegraph hex. A tap dismisses
## it; F1 or Select opens its Codex entry (the fight screen handles the key).

signal dismissed
signal codex_requested(key: String)

const MARGIN: float = 24.0
const BOX_SIZE: Vector2 = Vector2(440, 56)
## Kept clear at the bottom for the table (hand, dice, Tray).
const BOTTOM_RESERVE: float = 300.0

var shown: HintDirector.Shown
var target: Vector2 = Vector2.ZERO
var has_target: bool = false
var box: PanelContainer
var label: Label
## The free board band to keep the hint inside (the HUD's board_rect), or an
## empty rect for the whole view less the bottom reserve.
var area: Rect2 = Rect2()


func _init() -> void:
	name = "EdgeHint"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box = PanelContainer.new()
	box.name = "HintBox"
	box.custom_minimum_size = BOX_SIZE
	box.size = BOX_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_box_input)
	add_child(box)
	label = UiKit.label("")
	label.name = "HintText"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	box.visible = false


## Shows `s` (or hides with null), pointing at `p_target` in this Control's
## coordinates, kept clear of `blocked` (telegraph hex boxes on screen).
func present(s: HintDirector.Shown, p_target: Vector2, p_has_target: bool, blocked: Array[Rect2]) -> void:
	shown = s
	target = p_target
	has_target = p_has_target
	box.visible = s != null
	if s == null:
		queue_redraw()
		return
	label.text = s.data.text
	box.set_meta(UiKit.CODEX_META, s.data.codex_key)
	var aim: Vector2 = p_target if p_has_target else Vector2(size.x / 2.0, 0.0)
	if area.has_area():
		var shifted: Array[Rect2] = []
		for r: Rect2 in blocked:
			shifted.append(Rect2(r.position - area.position, r.size))
		box.position = area.position + pick_spot(area.size, BOX_SIZE, aim - area.position, shifted, 0.0)
	else:
		box.position = pick_spot(size, BOX_SIZE, aim, blocked)
	box.size = BOX_SIZE
	queue_redraw()


## The top-left of a `box` sized hint at the screen edge nearest `aim` whose box
## overlaps none of `blocked`; with every spot blocked, the least covered one.
static func pick_spot(view: Vector2, box_size: Vector2, aim: Vector2, blocked: Array[Rect2], bottom_reserve: float = BOTTOM_RESERVE) -> Vector2:
	var low: float = maxf(MARGIN, view.y - bottom_reserve - box_size.y)
	var mid_y: float = clampf(aim.y - box_size.y / 2.0, MARGIN, low)
	var mid_x: float = clampf(aim.x - box_size.x / 2.0, MARGIN, maxf(MARGIN, view.x - box_size.x - MARGIN))
	var spots: Array[Vector2] = [
		Vector2(mid_x, MARGIN),
		Vector2(MARGIN, mid_y),
		Vector2(view.x - box_size.x - MARGIN, mid_y),
		Vector2(MARGIN, MARGIN),
		Vector2(view.x - box_size.x - MARGIN, MARGIN),
		Vector2((view.x - box_size.x) / 2.0, MARGIN),
		Vector2(MARGIN, low),
		Vector2(view.x - box_size.x - MARGIN, low),
	]
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return (a + box_size / 2.0).distance_squared_to(aim) < (b + box_size / 2.0).distance_squared_to(aim))
	var best: Vector2 = spots[0]
	var best_cover: float = INF
	for sp: Vector2 in spots:
		var r: Rect2 = Rect2(sp, box_size)
		var cover: float = 0.0
		for bl: Rect2 in blocked:
			if r.intersects(bl):
				cover += r.intersection(bl).get_area()
		if cover <= 0.0:
			return sp
		if cover < best_cover:
			best_cover = cover
			best = sp
	return best


func _on_box_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or (touch != null and touch.pressed):
		accept_event()
		dismissed.emit()


## F1 / Select while the hint is up.
func request_codex() -> bool:
	if shown == null or shown.data.codex_key.is_empty():
		return false
	codex_requested.emit(shown.data.codex_key)
	return true


func _draw() -> void:
	if shown == null or not has_target:
		return
	var r: Rect2 = Rect2(box.position, box.size)
	var from: Vector2 = Vector2(clampf(target.x, r.position.x, r.end.x), clampf(target.y, r.position.y, r.end.y))
	if from.distance_to(target) < 8.0:
		return
	draw_line(from, target, FightPalette.BONE, 3.0, true)
	draw_circle(target, 7.0, FightPalette.BONE)
	draw_arc(target, 14.0, 0.0, TAU, 24, Color(FightPalette.BONE, 0.6), 2.0, true)
