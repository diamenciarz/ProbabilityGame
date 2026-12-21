class_name HeckleBubble
extends PanelContainer
## One heckle line as its enemy's speech bubble (onboarding.md 4.3): the
## watcher's tag in their ring colour, then the line. Its look comes from a
## HeckleBubbleStyle; HeckleLayer places it. A bubble that has no clear side
## shrinks to a small speech icon.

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
	tag = ColorRect.new()
	tag.name = "Tag"
	tag.color = ring
	tag.custom_minimum_size = Vector2(style.tag_size, style.tag_size)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(tag)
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
	_fit_text()
	set_shrunk(false)


## Bubble size with the full line: one line up to the style's max width, then wrapped.
func full_size() -> Vector2:
	var box: StyleBox = _panel(false)
	var pad: Vector2 = box.get_minimum_size() if box != null else Vector2.ZERO
	var text_size: Vector2 = text_label.get_combined_minimum_size()
	return Vector2(style.tag_size + _row.get_theme_constant(&"separation") + text_size.x, maxf(text_size.y, style.tag_size)) + pad


func set_shrunk(on: bool) -> void:
	shrunk = on
	text_label.visible = not on
	icon_view.visible = on
	var box: StyleBox = _panel(on)
	if box != null:
		add_theme_stylebox_override(&"panel", box)
	reset_size()


func _panel(small: bool) -> StyleBox:
	if small and style.icon_panel != null:
		return style.icon_panel
	return style.panel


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
## size and tries again; with still none it sits above, shrunk. Pure.
## Returns {"rect": Rect2, "spot": Spot, "shrunk": bool}.
static func place(anchor: Vector2, radius: float, full: Vector2, icon: Vector2, gap: float, blocked: Array[Rect2], area: Rect2) -> Dictionary:
	for small: bool in [false, true]:
		var s: Vector2 = icon if small else full
		for sd: Spot in SPOTS:
			var r: Rect2 = rect_on(sd, anchor, radius, s, gap)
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


static func rect_on(sd: Spot, anchor: Vector2, radius: float, s: Vector2, gap: float) -> Rect2:
	var d: float = radius + gap
	match sd:
		Spot.RIGHT:
			return Rect2(anchor + Vector2(d, -s.y / 2.0), s)
		Spot.LEFT:
			return Rect2(anchor + Vector2(-d - s.x, -s.y / 2.0), s)
		Spot.BELOW:
			return Rect2(anchor + Vector2(-s.x / 2.0, d), s)
	return Rect2(anchor + Vector2(-s.x / 2.0, -d - s.y), s)
