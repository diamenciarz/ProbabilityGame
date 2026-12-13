class_name LobbySlotView
extends Control
## One player plaque on the network lobby (art guide section 26).
##
## Plaques are 2× art, drawn at half size. The portrait sits under the frame
## so the plaque's hole shows it. A missing texture is a plain shape.

const SCALE: float = 0.5
## Brass rectangle when the occupied plaque file is missing.
const BRASS: Color = Color("b08d46")
## Iron rectangle when the empty plaque file is missing.
const IRON: Color = Color("3e4248")
## Lamp glow for the circle drawn when the lamp file is missing.
const LAMP: Color = Color("d9b98a")
## Written on an empty plaque.
const WAITING: String = "Waiting for a player…"

## Filled circle when ready, ring when not. Used only when the lamp file is missing.
class LampFallback extends Control:
	var lit: bool = false

	func _draw() -> void:
		var radius: float = minf(size.x, size.y) * 0.28
		var centre: Vector2 = size * 0.5
		if lit:
			draw_circle(centre, radius, LAMP)
		else:
			draw_arc(centre, radius, 0.0, TAU, 24, LAMP, 2.0, true)


func _init() -> void:
	custom_minimum_size = AssetLookup.LOBBY_SLOT_SIZE * SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## `player_slot` is 1 to 6 for a seated player, and 0 for an empty plaque.
func present(player_slot: int, player_name: String, class_id: StringName, class_label: String, is_ready: bool, host_slot: bool, filled: bool) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.free()
	var frame_tex: Texture2D = AssetLookup.lobby_slot_frame(player_slot if filled else 0)
	if frame_tex != null:
		if filled:
			_add_portrait(class_id, class_label)
		_add_texture("Frame", frame_tex, Rect2(Vector2.ZERO, AssetLookup.LOBBY_SLOT_SIZE), TextureRect.STRETCH_SCALE)
	else:
		var plate := ColorRect.new()
		plate.name = "Frame"
		plate.color = BRASS if filled else IRON
		plate.position = Vector2.ZERO
		plate.size = AssetLookup.LOBBY_SLOT_SIZE * SCALE
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
		if filled:
			_add_portrait(class_id, class_label)
	if filled:
		_add_label("Name", player_name, &"name", false)
		_add_ready_word(is_ready)
		_add_lamp(is_ready)
		if host_slot:
			_add_host()
	else:
		_add_label("Name", WAITING, &"name", true)


func _add_portrait(class_id: StringName, class_label: String) -> void:
	var tex: Texture2D = AssetLookup.class_portrait(class_id)
	if tex != null:
		_add_texture("Portrait", tex, AssetLookup.LOBBY_SLOT_RECTS[&"portrait"], TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		return
	var shown: String = class_label if class_label != "" else "choosing class"
	var l: Label = _add_label("Portrait", shown, &"portrait", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _add_lamp(is_ready: bool) -> void:
	var tex: Texture2D = AssetLookup.ready_lamp(is_ready)
	if tex != null:
		_add_texture("Lamp", tex, AssetLookup.LOBBY_SLOT_RECTS[&"lamp"], TextureRect.STRETCH_SCALE)
		return
	var mark := LampFallback.new()
	mark.name = "Lamp"
	mark.lit = is_ready
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(mark, &"lamp")
	add_child(mark)


func _add_host() -> void:
	var tex: Texture2D = AssetLookup.host_mark()
	if tex != null:
		_add_texture("Host", tex, AssetLookup.LOBBY_SLOT_RECTS[&"host"], TextureRect.STRETCH_SCALE)
		return
	var l: Label = _add_label("Host", "Host", &"host", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _add_ready_word(is_ready: bool) -> void:
	var l: Label = UiKit.label("Ready" if is_ready else "Not ready")
	l.name = "ReadyWord"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var name_r: Rect2 = _rect(&"name")
	var width: float = 220.0
	l.position = Vector2(name_r.end.x - width, name_r.position.y)
	l.size = Vector2(width, name_r.size.y)
	add_child(l)


func _add_texture(node_name: String, tex: Texture2D, rect: Rect2, stretch: TextureRect.StretchMode) -> TextureRect:
	var view := TextureRect.new()
	view.name = node_name
	view.texture = tex
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = stretch
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = rect.position * SCALE
	view.size = rect.size * SCALE
	add_child(view)
	return view


func _add_label(node_name: String, text: String, key: StringName, full_width: bool) -> Label:
	var l: Label = UiKit.label(text)
	l.name = node_name
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if full_width:
		_place(l, key)
	else:
		var name_r: Rect2 = _rect(&"name")
		l.position = name_r.position
		l.size = Vector2(name_r.size.x - 230.0, name_r.size.y)
	add_child(l)
	return l


func _place(c: Control, key: StringName) -> void:
	var rect: Rect2 = _rect(key)
	c.position = rect.position
	c.size = rect.size


func _rect(key: StringName) -> Rect2:
	var rect: Rect2 = AssetLookup.LOBBY_SLOT_RECTS[key]
	return Rect2(rect.position * SCALE, rect.size * SCALE)
