class_name FaceView
extends Button
## One face in the Tray, with a ring that drains until it expires.

var uid: int = -1
var face_text: String = ""
var colour: Color = FightPalette.BONE
var life: float = 1.0
var marked: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	focus_mode = Control.FOCUS_NONE


func show_face(f: Face, p_life: float, p_marked: bool) -> void:
	uid = f.uid
	var t: String = ""
	match f.kind:
		Face.Kind.PIPS:
			t = str(f.pips)
		Face.Kind.ESSENCE:
			t = String(f.element).substr(0, 3).capitalize()
		Face.Kind.MOTION:
			t = "Mot"
		Face.Kind.WARD:
			t = "Wrd"
		Face.Kind.STAR:
			t = "★"
		Face.Kind.CRACK:
			t = "Crk"
		_:
			t = "-"
	colour = FightPalette.element(f.element) if f.kind == Face.Kind.ESSENCE else FightPalette.BONE
	if t != face_text or not is_equal_approx(p_life, life) or p_marked != marked:
		face_text = t
		life = p_life
		marked = p_marked
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size / 2.0
	draw_circle(c, 28.0, FightPalette.INK)
	draw_arc(c, 28.0, 0.0, TAU, 32, Color(FightPalette.DIM, 0.5), 4.0)
	draw_arc(c, 28.0, -PI / 2.0, -PI / 2.0 + TAU * life, 32, FightPalette.LAMP, 4.0)
	if marked:
		draw_arc(c, 32.0, 0.0, TAU, 32, FightPalette.SIGNAL, 3.0)
	draw_string(ThemeDB.fallback_font, c + Vector2(-28, 8), face_text, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 22, colour)
