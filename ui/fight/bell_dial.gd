class_name BellDial
extends Control
## The Bell dial: how far through the current Bell the fight is, the time
## until enemies act, and the Bell count.

var fraction: float = 0.0
var seconds_left: float = 0.0
var bell: int = 0


func _init() -> void:
	custom_minimum_size = Vector2(360, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(p_fraction: float, p_seconds: float, p_bell: int) -> void:
	fraction = p_fraction
	seconds_left = p_seconds
	bell = p_bell
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(size.x / 2.0, 78.0)
	var frame: Texture2D = AssetLookup.hud("bell_dial_frame")
	draw_circle(c, 70.0, FightPalette.INK)
	if frame != null:
		draw_texture_rect(frame, Rect2(c - Vector2(78, 78), Vector2(156, 156)), false)
	draw_arc(c, 62.0, 0.0, TAU, 48, Color(FightPalette.DIM, 0.4), 10.0)
	draw_arc(c, 62.0, -PI / 2.0, -PI / 2.0 + TAU * fraction, 48, FightPalette.LAMP, 10.0)
	var font: Font = ThemeDB.fallback_font
	if frame == null:
		draw_string(font, c + Vector2(-60, 10), "Bell", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 24, FightPalette.BONE)
	draw_string(font, Vector2(0, 182), "Bell %d   Enemies act in %.1f s" % [maxi(bell, 0), seconds_left], HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, FightPalette.BONE)
