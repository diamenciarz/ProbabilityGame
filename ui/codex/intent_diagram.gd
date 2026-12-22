class_name IntentDiagram
extends Control
## A small hex diagram of one intent, drawn as the fight shows it: aimed
## intents in the aimed colour with a hatch fill and a tether to the monster,
## marked intents in the marked colour with a rune sigil in each hex. Colours
## follow the player's telegraph preset.

const HEX_SCALE: float = 0.28

var intent: IntentData
var aimed_colour: Color = Color("#FC6E0A")
var marked_colour: Color = Color("#A861F2")


func setup(p_intent: IntentData, settings: GameSettings) -> void:
	intent = p_intent
	aimed_colour = Color.html(settings.get_string("accessibility", "aimed_colour"))
	marked_colour = Color.html(settings.get_string("accessibility", "marked_colour"))
	custom_minimum_size = Vector2(260, 200)
	queue_redraw()


func _hex_points(centre: Vector2) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var radius: float = HexCoord.HEX_WIDTH / sqrt(3.0) * HEX_SCALE
	for i: int in 6:
		var a: float = deg_to_rad(60.0 * i - 30.0)
		pts.append(centre + Vector2(cos(a), sin(a)) * radius)
	return pts


func _draw() -> void:
	if intent == null:
		return
	var origin: Vector2 = size * 0.5
	if intent.support:
		draw_circle(origin, 28.0, Color(marked_colour, 0.25))
		draw_arc(origin, 28.0, 0.0, TAU, 24, marked_colour, 2.0)
		draw_line(origin + Vector2(-10, 8), origin + Vector2(10, -8), marked_colour, 2.0)
		return
	if intent.pair_line:
		var left: Vector2 = origin + Vector2(-48, 0)
		var right: Vector2 = origin + Vector2(48, 0)
		var centres: Array[Vector2] = [left, origin, right]
		for centre: Vector2 in centres:
			var pts: PackedVector2Array = _hex_points(centre)
			draw_colored_polygon(pts, Color(aimed_colour, 0.35 if centre == origin else 0.15))
			draw_polyline(pts + PackedVector2Array([pts[0]]), aimed_colour, 2.0)
		draw_line(left, right, aimed_colour, 3.0)
		return
	var aimed: bool = intent.anchor == IntentData.Anchor.AIMED
	var colour: Color = aimed_colour if aimed else marked_colour
	if aimed:
		# The monster's own hex.
		var own: PackedVector2Array = _hex_points(origin)
		draw_colored_polygon(own, Color(0.3, 0.3, 0.32))
		draw_polyline(own + PackedVector2Array([own[0]]), Color(0.75, 0.75, 0.78), 2.0)
	var first: Vector2 = Vector2.ZERO
	for i: int in intent.offsets.size():
		var centre: Vector2 = origin + HexCoord.from_vector(intent.offsets[i]).to_pixel() * HEX_SCALE
		if i == 0:
			first = centre
		var pts: PackedVector2Array = _hex_points(centre)
		draw_colored_polygon(pts, Color(colour, 0.35))
		draw_polyline(pts + PackedVector2Array([pts[0]]), colour, 2.0)
		var r: float = HexCoord.HEX_WIDTH * 0.5 * HEX_SCALE
		if aimed:
			for k: int in range(-2, 3):
				var o: Vector2 = Vector2(k * r * 0.45, 0)
				draw_line(centre + o + Vector2(-r * 0.4, r * 0.4), centre + o + Vector2(r * 0.4, -r * 0.4), colour, 1.5)
		else:
			draw_arc(centre, r * 0.5, 0.0, TAU, 16, colour, 2.0)
			draw_line(centre + Vector2(0, -r * 0.5), centre + Vector2(0, r * 0.5), colour, 2.0)
			draw_line(centre + Vector2(-r * 0.43, r * 0.25), centre + Vector2(r * 0.43, -r * 0.25), colour, 2.0)
	if aimed and not intent.offsets.is_empty():
		draw_line(origin, first, colour, 3.0)
