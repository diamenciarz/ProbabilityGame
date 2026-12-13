class_name TableTop
extends Control
## Flat tabletop, seen from above. A missing texture is a drawn plank.

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var tex: Texture2D = AssetLookup.table_surface()
	if tex != null:
		draw_texture_rect(tex, rect, false)
		return
	draw_rect(rect, Color("#2A2118"))
	draw_rect(rect.grow(-6.0), Color("#4A3828"))
	draw_rect(rect, FightPalette.BRASS, false, 3.0)
	draw_rect(rect.grow(-10.0), Color(FightPalette.BRASS, 0.35), false, 1.0)
