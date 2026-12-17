class_name FaceView
extends Button
## One face in the Tray, with a ring that drains until it expires.

var uid: int = -1
var face_text: String = ""
var colour: Color = FightPalette.BONE
var life: float = 1.0
var marked: bool = false
## The face's landed d6 picture (AssetLookup.symbol_face), or null to draw its text.
var art: Texture2D
var _art_key: String = ""


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	focus_mode = Control.FOCUS_NONE
	# No button frame: the face draws itself, and its size is only its own.
	var none: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, none)


func show_face(f: Face, p_life: float, p_marked: bool) -> void:
	uid = f.uid
	var t: String = FaceView.short_text(f)
	colour = FightPalette.LAMP if f.is_bright() else FightPalette.BONE
	var key: String = f.label()
	if key != _art_key:
		_art_key = key
		art = AssetLookup.symbol_face(f.symbols)
		queue_redraw()
	if t != face_text or not is_equal_approx(p_life, life) or p_marked != marked:
		face_text = t
		life = p_life
		marked = p_marked
		queue_redraw()


## Short text for a face: "F2", "M", "F1+Hk"; "-" for a Blank.
static func short_text(f: Face) -> String:
	if f.is_blank():
		return "-"
	const SHORT: Dictionary[StringName, String] = {
		&"force": "F", &"motion": "M", &"ward": "W", &"spring": "S",
		&"hook": "Hk", &"fork": "Fk", &"poppet": "Pp", &"key": "Ky",
	}
	var parts: PackedStringArray = PackedStringArray()
	for k: StringName in Face.ALL:
		if f.has(k):
			var n: int = f.count(k)
			parts.append(SHORT.get(k, String(k)) + (str(n) if n > 1 or k == Face.FORCE else ""))
	return "+".join(parts)


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = maxf(minf(size.x, size.y) / 2.0 - 4.0, 6.0)
	var ring: float = maxf(r / 7.0, 2.0)
	draw_circle(c, r, FightPalette.INK)
	if art != null:
		var side: float = r * 1.5
		draw_texture_rect(art, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false)
	draw_arc(c, r, 0.0, TAU, 32, Color(FightPalette.DIM, 0.5), ring)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * life, 32, FightPalette.LAMP, ring)
	if marked:
		draw_arc(c, r + 3.0, 0.0, TAU, 32, FightPalette.SIGNAL, 3.0)
	if art == null:
		var fs: int = maxi(int(r * 0.8), 9)
		draw_string(ThemeDB.fallback_font, c + Vector2(-r, fs * 0.35), face_text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, colour)
