class_name GloamClapperIcon
extends Control
## The small clapper beside the Bell bar. Same angle as the boss clapper.
## Shown only while Old Gloam is alive and off the screen, and only when a
## Gloam phase exists. No numbers.

const ICON_SIZE: float = 48.0

var strike_name: StringName = &""
var strike_left: float = 0.0

var _angle: float = 0.0
var _swing: int = -1
var _seen: bool = false
var _pivot: Vector2 = Vector2(ICON_SIZE * 0.5, 8.0)


func _init() -> void:
	custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func apply(alive: bool, on_screen: bool, phase: GloamPhase) -> void:
	visible = GloamClapper.icon_visible(alive, on_screen, phase != null)
	if phase == null:
		_seen = false
		queue_redraw()
		return
	var ratio: float = GloamClapper.ratio_of(phase)
	_angle = GloamClapper.clapper_angle(phase.phase, phase.swing_index, GloamClapper.MAX_ANGLE, ratio)
	if _seen and phase.swing_index != _swing:
		var ball: Vector2 = GloamClapper.ball_offset(_angle, GloamClapper.ROD_LENGTH)
		strike_name = GloamClapper.strike_for_x(ball.x, 0.0)
		strike_left = GloamClapper.STRIKE_SECONDS
	_seen = true
	_swing = phase.swing_index
	queue_redraw()


func _process(delta: float) -> void:
	if strike_left <= 0.0:
		return
	strike_left = maxf(strike_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var body: Texture2D = AssetLookup.gloam_clapper_icon()
	if body != null:
		draw_texture_rect(body, Rect2(Vector2.ZERO, size), false)
	else:
		var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.42)
		draw_arc(c, 14.0, PI, TAU, 16, FightPalette.BRASS, 3.0)
		draw_line(Vector2(c.x - 14.0, c.y), Vector2(c.x + 14.0, c.y), FightPalette.BRASS, 3.0)
	var clapper: Texture2D = AssetLookup.gloam_clapper_icon_clapper()
	draw_set_transform(_pivot, deg_to_rad(_angle), Vector2.ONE)
	if clapper != null:
		var h: float = clapper.get_height()
		var s: float = 32.0 / h if h > 0.0 else 1.0
		var w: float = clapper.get_width() * s
		var dh: float = h * s
		draw_texture_rect(clapper, Rect2(-w * 0.5, 0.0, w, dh), false)
	else:
		var col: Color = FightPalette.LAMP if strike_left > 0.0 else FightPalette.BONE
		draw_line(Vector2.ZERO, Vector2(0.0, 26.0), col, 3.0)
		draw_circle(Vector2(0.0, 28.0), 4.0, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
