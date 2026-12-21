extends Control
## Title screen art: layered night-canal background with subtle parallax, the
## logo and the menu buttons. This script only animates the background. The
## screen router wires the buttons (%PlayButton, %CodexButton, %SettingsButton,
## %CreditsButton, %QuitButton) and fills %VersionLabel, %NoticeLabel and
## %UpdateLabel.

## Maximum shift in pixels per background layer, back to front.
const PARALLAX_PX: Array[float] = [4.0, 10.0, 18.0, 24.0, 30.0, 48.0]
const PARALLAX_SMOOTHING: float = 3.0
const FOG_DRIFT_PX: float = 24.0
const FOG_PERIOD_S: float = 18.0

## Turned off by the reduced-motion setting.
@export var motion_enabled: bool = true

var _layers: Array[Control] = []
var _base_positions: Array[Vector2] = []
var _fog_index: int = 3
var _time: float = 0.0
var _pointer: Vector2 = Vector2.ZERO


func _ready() -> void:
	for node_name: String in ["Sky", "Far", "Mid", "Fog", "Canal", "Near"]:
		var layer: Control = get_node("Background/" + node_name) as Control
		_layers.append(layer)
		_base_positions.append(layer.position)
	var play_button: Button = %PlayButton
	play_button.grab_focus.call_deferred()


func _process(delta: float) -> void:
	if not motion_enabled:
		return
	_time += delta
	var view_size: Vector2 = get_viewport_rect().size
	var target: Vector2 = Vector2.ZERO
	if view_size.x > 0.0 and view_size.y > 0.0:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		target = ((mouse / view_size) - Vector2(0.5, 0.5)) * 2.0
		target = target.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	_pointer = _pointer.lerp(target, 1.0 - exp(-delta * PARALLAX_SMOOTHING))
	for i: int in _layers.size():
		var offset: Vector2 = -_pointer * PARALLAX_PX[i]
		if i == _fog_index:
			offset.x += sin(_time * TAU / FOG_PERIOD_S) * FOG_DRIFT_PX
		_layers[i].position = _base_positions[i] + offset
