class_name HeckleBubble
extends PanelContainer
## One heckle line as its enemy's speech bubble (onboarding.md 4.3): the
## line, with the watcher's tag in their ring colour at the top right. Its
## look comes from a HeckleBubbleStyle: the painted nine-patch, flipped so its
## pointer faces the enemy, or the style's fallback panel. HeckleLayer places
## it. A bubble that has no clear side shrinks to a small speech icon.

enum Spot { ABOVE, RIGHT, LEFT, BELOW }
## The order sides are tried in.
const SPOTS: Array[Spot] = [Spot.ABOVE, Spot.RIGHT, Spot.LEFT, Spot.BELOW]

var style: HeckleBubbleStyle
var from_peer: int = 0
var unit_id: int = -1
var seconds_left: float = 0.0
var shrunk: bool = false
var spot: Spot = Spot.ABOVE
var tag: ColorRect
var text_label: Label
var icon_view: Control
var _row: HBoxContainer
var _frame: Texture2D
var _frame_box: StyleBoxTexture


func setup(p_style: HeckleBubbleStyle, p_from: int, p_unit: int, text: String, ring: Color, seconds: float) -> void:
	style = p_style
	from_peer = p_from
	unit_id = p_unit
	seconds_left = seconds
	name = "Heckle%d" % p_from
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	text_label = Label.new()
	text_label.name = "Line"
	text_label.text = text
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_color_override(&"font_color", style.font_colour)
	text_label.add_theme_font_size_override(&"font_size", style.font_size)
	if style.font != null:
		text_label.add_theme_font_override(&"font", style.font)
	_row.add_child(text_label)
	if style.icon != null:
		var t: TextureRect = TextureRect.new()
		t.texture = style.icon
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = style.icon_size * 0.7
		icon_view = t
	else:
		var l: Label = Label.new()
		l.text = style.icon_text
		l.add_theme_color_override(&"font_color", style.font_colour)
		l.add_theme_font_size_override(&"font_size", style.font_size)
		icon_view = l
	icon_view.name = "Icon"
	icon_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_view.visible = false
	_row.add_child(icon_view)
	tag = ColorRect.new()
	tag.name = "Tag"
	tag.color = ring
	tag.custom_minimum_size = Vector2(style.tag_size, style.tag_size)
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(tag)
	_frame = style.frame_texture()
	if _frame != null:
		_frame_box = StyleBoxTexture.new()
		_frame_box.texture = _frame
		_frame_box.texture_margin_left = style.frame_margin.x
		_frame_box.texture_margin_top = style.frame_margin.y
		_frame_box.texture_margin_right = style.frame_margin.z
		_frame_box.texture_margin_bottom = style.frame_margin.w
	_fit_text()
	set_shrunk(false)


## Bubble size with the full line: one line up to the style's max width, then wrapped.
func full_size() -> Vector2:
	var pad: Vector2 = _padding(false).get_minimum_size()
	var text_size: Vector2 = text_label.get_combined_minimum_size()
	return Vector2(text_size.x + _row.get_theme_constant(&"separation") + style.tag_size, maxf(text_size.y, style.tag_size)) + pad


func set_shrunk(on: bool) -> void:
	shrunk = on
	text_label.visible = not on
	icon_view.visible = on
	_apply_frame()
	reset_size()


## Points the painted pointer at the enemy for `p_spot`: as painted for a
## bubble above or to the right, mirrored for one on the left, upside down
## for one below.
func set_spot(p_spot: Spot) -> void:
	if spot == p_spot:
		return
	spot = p_spot
	_apply_frame()


## Pixels from the full bubble's left edge to its pointer, on screen; -1
## when it has no painted pointer.
func tip_x() -> float:
	return style.frame_tip.x * style.frame_scale if _frame != null else -1.0


func _flip() -> Vector2:
	return Vector2(-1.0 if spot == Spot.LEFT else 1.0, -1.0 if spot == Spot.BELOW else 1.0)


## The painted frame draws itself in _draw; the panel only pads the text.
func _apply_frame() -> void:
	add_theme_stylebox_override(&"panel", _padding(shrunk))
	queue_redraw()


func _padding(small: bool) -> StyleBox:
	if _frame == null or small:
		var box: StyleBox = style.icon_panel if small and style.icon_panel != null else style.panel
		return box if box != null else StyleBoxEmpty.new()
	var pad: StyleBoxEmpty = StyleBoxEmpty.new()
	var m: Vector4 = Vector4(style.frame_content_margin) * style.frame_scale
	var f: Vector2 = _flip()
	pad.content_margin_left = m.z if f.x < 0.0 else m.x
	pad.content_margin_right = m.x if f.x < 0.0 else m.z
	pad.content_margin_top = m.w if f.y < 0.0 else m.y
	pad.content_margin_bottom = m.y if f.y < 0.0 else m.w
	return pad


func _draw() -> void:
	if _frame_box == null or shrunk:
		return
	var k: float = style.frame_scale
	var f: Vector2 = _flip()
	var origin: Vector2 = Vector2(size.x if f.x < 0.0 else 0.0, size.y if f.y < 0.0 else 0.0)
	draw_set_transform(origin, 0.0, Vector2(k * f.x, k * f.y))
	draw_style_box(_frame_box, Rect2(Vector2.ZERO, size / k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _fit_text() -> void:
	var font: Font = style.font if style.font != null else ThemeDB.fallback_font
	var one_line: float = font.get_string_size(text_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, style.font_size).x
	if one_line > style.max_width:
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_label.custom_minimum_size.x = style.max_width
	else:
		text_label.autowrap_mode = TextServer.AUTOWRAP_OFF


## Where a bubble of `full` size goes beside an enemy drawn at `anchor`
## whose body is `radius` from its centre: the first side (above, right, left,
## below) where it stays inside `area` and overlaps no `blocked` rectangle
## (telegraph hexes and intent icons). With no clear side it shrinks to `icon`
## size and tries again; with still none it sits above, shrunk. `tip`, when
## 0 or more, is the pointer's distance from the bubble's left edge: a bubble
## above or below then puts its pointer over the enemy instead of centring.
## Pure.
## Returns {"rect": Rect2, "spot": Spot, "shrunk": bool}.
static func place(anchor: Vector2, radius: float, full: Vector2, icon: Vector2, gap: float, blocked: Array[Rect2], area: Rect2, tip: float = -1.0) -> Dictionary:
	for small: bool in [false, true]:
		var s: Vector2 = icon if small else full
		for sd: Spot in SPOTS:
			var r: Rect2 = rect_on(sd, anchor, radius, s, gap, -1.0 if small else tip)
			if area.has_area() and not area.encloses(r):
				continue
			var clear: bool = true
			for b: Rect2 in blocked:
				if b.intersects(r):
					clear = false
					break
			if clear:
				return {"rect": r, "spot": sd, "shrunk": small}
	return {"rect": rect_on(Spot.ABOVE, anchor, radius, icon, gap), "spot": Spot.ABOVE, "shrunk": true}


static func rect_on(sd: Spot, anchor: Vector2, radius: float, s: Vector2, gap: float, tip: float = -1.0) -> Rect2:
	var d: float = radius + gap
	var left: float = anchor.x - (tip if tip >= 0.0 else s.x / 2.0)
	match sd:
		Spot.RIGHT:
			return Rect2(anchor + Vector2(d, -s.y / 2.0), s)
		Spot.LEFT:
			return Rect2(anchor + Vector2(-d - s.x, -s.y / 2.0), s)
		Spot.BELOW:
			return Rect2(Vector2(left, anchor.y + d), s)
	return Rect2(Vector2(left, anchor.y - d - s.y), s)
