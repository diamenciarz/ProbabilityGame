class_name DieView
extends Control
## One die on the table, seen from above.
##
## The tumble is presentation. `begin_tumble` is given the face the
## simulation already rolled; this view never rolls and never touches the
## sim RNG. The face is drawn upright on the frame the tumble ends, with
## rotation and scale left at identity (no settle wobble).

var category: String = "d6"
## Full sim label ("4", "essence:steam", "motion", …). Empty before a roll.
var result_token: String = ""
var tumbling: bool = false
var landed: bool = false
var tumble_left: float = 0.0
var tumble_total: float = 0.5


func _init() -> void:
	custom_minimum_size = Vector2(48, 48)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Starts a tumble that lands on `result`. `seconds` <= 0 lands this call.
func begin_tumble(result: String, seconds: float, p_category: String) -> void:
	category = p_category
	result_token = result
	tumble_total = maxf(seconds, 0.0)
	tumble_left = tumble_total
	landed = false
	tumbling = tumble_total > 0.0
	rotation = 0.0
	scale = Vector2.ONE
	if not tumbling:
		_land()
	else:
		queue_redraw()


## Moves the tumble forward. True on the frame it lands.
func advance(delta: float) -> bool:
	if not tumbling:
		return false
	pivot_offset = size * 0.5
	tumble_left -= delta
	if tumble_left <= 0.0:
		_land()
		return true
	var u: float = 1.0 - tumble_left / tumble_total
	rotation = u * TAU * 2.0
	queue_redraw()
	return false


func _land() -> void:
	tumbling = false
	landed = true
	tumble_left = 0.0
	rotation = 0.0
	scale = Vector2.ONE
	queue_redraw()


## True when the landed face is shown upright, with no leftover motion.
func readable() -> bool:
	return landed and not tumbling and is_zero_approx(rotation) and scale.is_equal_approx(Vector2.ONE)


## Text drawn on a landed face. Empty while tumbling or before the first roll.
func caption() -> String:
	if not landed or result_token.is_empty():
		return ""
	if result_token.begins_with("essence:"):
		return result_token.trim_prefix("essence:").substr(0, 3).capitalize()
	match result_token:
		"motion":
			return "Mot"
		"ward":
			return "Wrd"
		"star":
			return "★"
		"crack":
			return "Crk"
		"blank":
			return ""
		_:
			return result_token


func _draw() -> void:
	var rect := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var tex: Texture2D = null
	if landed and not result_token.is_empty():
		tex = AssetLookup.dice_face(category, result_token)
	if tex != null:
		draw_texture_rect(tex, rect, false)
	else:
		_draw_body(rect)
	var text: String = caption()
	if text.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var col: Color = FightPalette.BONE
	if result_token.begins_with("essence:"):
		col = FightPalette.element(StringName(result_token.trim_prefix("essence:")))
	draw_string(font, Vector2(0, size.y * 0.5 + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, col)


func _draw_body(rect: Rect2) -> void:
	var c: Vector2 = rect.get_center()
	var ink: Color = FightPalette.INK if not tumbling else FightPalette.SLATE
	var r: float = minf(rect.size.x, rect.size.y) * 0.46
	match category:
		"d2":
			draw_circle(c, r, ink)
			draw_arc(c, r, 0.0, TAU, 24, FightPalette.BRASS, 2.0)
		"d4":
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)])
			draw_colored_polygon(pts, ink)
		"d8":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0),
			]), ink)
		"d10":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -r), c + Vector2(r * 0.7, -r * 0.2), c + Vector2(r * 0.45, r),
				c + Vector2(-r * 0.45, r), c + Vector2(-r * 0.7, -r * 0.2),
			]), ink)
		"d12":
			var poly := PackedVector2Array()
			for i: int in 5:
				var a: float = -PI / 2.0 + TAU * float(i) / 5.0
				poly.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(poly, ink)
		_:
			draw_rect(rect, ink)
			draw_rect(rect, FightPalette.BRASS, false, 2.0)
