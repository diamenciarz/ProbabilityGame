class_name FaceView
extends Button
## One face in the Tray, with a ring that drains until it expires.

var uid: int = -1
var face_text: String = ""
var colour: Color = FightPalette.BONE
var life: float = 1.0
var marked: bool = false
## A Spoil drawback on the card being aimed would discard this face.
var spoiled: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	focus_mode = Control.FOCUS_NONE


func show_face(f: Face, p_life: float, p_marked: bool, p_spoiled: bool = false) -> void:
	uid = f.uid
	var t: String = FaceView.short_text(f)
	colour = FightPalette.LAMP if f.is_bright() else FightPalette.BONE
	if t != face_text or not is_equal_approx(p_life, life) or p_marked != marked or p_spoiled != spoiled:
		face_text = t
		life = p_life
		marked = p_marked
		spoiled = p_spoiled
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
	draw_circle(c, 28.0, FightPalette.INK)
	draw_arc(c, 28.0, 0.0, TAU, 32, Color(FightPalette.DIM, 0.5), 4.0)
	draw_arc(c, 28.0, -PI / 2.0, -PI / 2.0 + TAU * life, 32, FightPalette.LAMP, 4.0)
	if marked:
		draw_arc(c, 32.0, 0.0, TAU, 32, FightPalette.SIGNAL, 3.0)
	draw_string(ThemeDB.fallback_font, c + Vector2(-28, 8), face_text, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 22, colour)
	if spoiled:
		var tex: Texture2D = AssetLookup.hud("drawback_spoil_face")
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
		else:
			draw_arc(c, 32.0, 0.0, TAU, 32, FightPalette.HOSTILE, 3.0)
			draw_line(c + Vector2(-18, -18), c + Vector2(18, 18), FightPalette.HOSTILE, 4.0)
			draw_line(c + Vector2(18, -18), c + Vector2(-18, 18), FightPalette.HOSTILE, 4.0)
