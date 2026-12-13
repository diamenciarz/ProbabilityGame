class_name GloamClapperView
extends Node2D
## The clapper layer on Old Gloam. Pivot is the top centre. 0° hangs down.
## Hidden until a Gloam phase is supplied. Art, when present, replaces the rod.

signal rim_hit(anim: StringName)

var strike_name: StringName = &""
var strike_left: float = 0.0

var _swing: int = -1
var _seen: bool = false
var _sprite: Sprite2D


func _init() -> void:
	var tex: Texture2D = AssetLookup.gloam_clapper()
	if tex == null:
		return
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = tex
	_sprite.centered = true
	_sprite.offset = Vector2(0.0, tex.get_height() * 0.5)
	add_child(_sprite)


func apply_phase(phase: GloamPhase) -> void:
	if phase == null:
		visible = false
		_seen = false
		return
	visible = true
	var ratio: float = GloamClapper.ratio_of(phase)
	rotation_degrees = GloamClapper.clapper_angle(phase.phase, phase.swing_index, GloamClapper.MAX_ANGLE, ratio)
	if not _seen:
		_seen = true
		_swing = phase.swing_index
		if phase.phase <= 0.0001:
			_strike(phase.swing_index, ratio)
		return
	if phase.swing_index != _swing:
		_swing = phase.swing_index
		_strike(phase.swing_index, ratio)


func _ball_local() -> Vector2:
	if _sprite != null and _sprite.texture != null:
		return Vector2(0.0, _sprite.texture.get_height())
	return Vector2(0.0, GloamClapper.ROD_LENGTH + 8.0)


## The side is the ball's screen x against the pivot at this tick.
func _strike(_swing_index: int, _ratio: float) -> void:
	var local: Vector2 = _ball_local()
	var ball: Vector2
	var pivot: Vector2
	if is_inside_tree():
		var canvas: Transform2D = get_global_transform_with_canvas()
		ball = canvas * local
		pivot = canvas * Vector2.ZERO
	else:
		ball = transform * local
		pivot = position
	strike_name = GloamClapper.strike_for_x(ball.x, pivot.x)
	strike_left = GloamClapper.STRIKE_SECONDS
	modulate = Color(1.45, 1.25, 0.75)
	rim_hit.emit(strike_name)
	queue_redraw()


func _process(delta: float) -> void:
	if strike_left <= 0.0:
		return
	strike_left = maxf(strike_left - delta, 0.0)
	if strike_left <= 0.0:
		modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	if _sprite != null:
		return
	var col: Color = FightPalette.BONE if strike_left <= 0.0 else FightPalette.LAMP
	draw_line(Vector2.ZERO, Vector2(0.0, GloamClapper.ROD_LENGTH), col, 6.0)
	draw_circle(Vector2(0.0, GloamClapper.ROD_LENGTH + 8.0), 10.0, col)
	draw_circle(Vector2.ZERO, 5.0, FightPalette.BRASS)
