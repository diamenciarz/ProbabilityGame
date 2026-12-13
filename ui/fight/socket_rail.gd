class_name SocketRail
extends Control
## The drawn socket row above the selected card (art guide section 31). A view
## only: the HUD works out each socket's type and state from the host-driven
## battle state and hands them over. Draws nothing when art is missing and says
## so, so the HUD can fall back to its text hint.

const SOCKET_PX: float = 112.0 * AssetLookup.SOCKET_ART_SCALE
const BADGE_PX: float = 36.0 * AssetLookup.SOCKET_ART_SCALE
const GAP: float = 6.0
const RAIL_H: float = 72.0
const SOCKET_TOP: float = 4.0
const FX_SECONDS: float = 0.5


## One socket to draw, in display order.
class Entry extends RefCounted:
	## The index in the card's `sockets`, so events can find it.
	var index: int = 0
	## A type AssetLookup.socket() takes ("force", "motion", ...).
	var type: String = ""
	## "empty", "valid", "invalid" or "filled".
	var state: String = "empty"
	var needs: bool = false
	## The sim label of the face in it ("4", "essence:steam"), or "".
	var face_token: String = ""


## True while the sockets are drawn.
var drawn: bool = false
## Number of fill effects played since this node was made (tests read it).
var fx_played: int = 0
var _key: String = ""
var _centres: Dictionary[int, Vector2] = {}
var _parts: Control
var _fx: Control


func _init() -> void:
	name = "SocketRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_parts = Control.new()
	_parts.name = "Parts"
	_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parts)
	_fx = Control.new()
	_fx.name = "Effects"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)


## Draws `entries` centred on a card `card_w` wide. Returns false (and hides
## itself) when a socket's art is missing.
func show_entries(entries: Array[Entry], card_w: float) -> bool:
	var key: String = "%d|%s" % [int(card_w), AssetLookup.enabled]
	for e: Entry in entries:
		key += "|%d:%s:%s:%s:%s" % [e.index, e.type, e.state, e.needs, e.face_token]
	if key == _key:
		return drawn
	_key = key
	_clear_parts()
	var textures: Array[Texture2D] = []
	for e: Entry in entries:
		var tex: Texture2D = AssetLookup.socket(e.type, e.state)
		if tex == null:
			drawn = false
			visible = false
			return false
		textures.append(tex)
	var n: int = entries.size()
	var row_w: float = SOCKET_PX * float(n) + GAP * float(maxi(n - 1, 0))
	var margin: float = float(AssetLookup.SOCKET_RAIL_MARGIN)
	var rail_w: float = maxf(card_w, row_w + margin * 2.0)
	size = Vector2(rail_w, RAIL_H)
	var rail_tex: Texture2D = AssetLookup.socket_rail()
	if rail_tex != null:
		var rail: NinePatchRect = NinePatchRect.new()
		rail.name = "Rail"
		rail.texture = rail_tex
		rail.patch_margin_left = AssetLookup.SOCKET_RAIL_MARGIN
		rail.patch_margin_right = AssetLookup.SOCKET_RAIL_MARGIN
		rail.size = size
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_parts.add_child(rail)
	var badge: Texture2D = AssetLookup.socket_needs_badge()
	var x: float = (rail_w - row_w) / 2.0
	for i: int in n:
		var e: Entry = entries[i]
		var at: Vector2 = Vector2(x, SOCKET_TOP)
		var sock: TextureRect = _icon(textures[i], Vector2(SOCKET_PX, SOCKET_PX), at)
		sock.name = "Socket%d" % e.index
		sock.set_meta(&"state", e.state)
		_parts.add_child(sock)
		_centres[e.index] = at + Vector2(SOCKET_PX, SOCKET_PX) / 2.0
		if e.state == "filled" and not e.face_token.is_empty():
			_add_face(e, at)
		if e.needs and e.state != "filled" and badge != null:
			var bd: TextureRect = _icon(badge, Vector2(BADGE_PX, BADGE_PX), at + Vector2(SOCKET_PX - BADGE_PX + 4.0, -4.0))
			bd.name = "Needs%d" % e.index
			_parts.add_child(bd)
		x += SOCKET_PX + GAP
	drawn = true
	visible = true
	return true


## The state of the socket at card index `index`, or "" when it is not drawn.
func state_of(index: int) -> String:
	var sock: Node = _parts.get_node_or_null("Socket%d" % index)
	return String(sock.get_meta(&"state", "")) if sock != null else ""


func has_needs_badge(index: int) -> bool:
	return _parts.has_node("Needs%d" % index)


func hide_rail() -> void:
	_key = ""
	drawn = false
	visible = false
	_clear_parts()


## Plays the fill effect at socket `index`'s centre. False when it is not
## drawn or the effect file is missing.
func play_fill_effect(index: int) -> bool:
	if not drawn or not _centres.has(index):
		return false
	var scene: PackedScene = AssetLookup.socket_fill_vfx()
	if scene == null:
		return false
	var node: Node = scene.instantiate()
	var item: Node2D = node as Node2D
	if item != null:
		item.position = _centres[index]
	_fx.add_child(node)
	fx_played += 1
	if is_inside_tree():
		get_tree().create_timer(FX_SECONDS).timeout.connect(node.queue_free)
	return true


func _add_face(e: Entry, at: Vector2) -> void:
	var rect: Rect2 = AssetLookup.SOCKET_FACE_RECT
	var scale: float = AssetLookup.SOCKET_ART_SCALE
	var pos: Vector2 = at + rect.position * scale
	var tex: Texture2D = AssetLookup.face_icon(e.face_token)
	if tex != null:
		var face: TextureRect = _icon(tex, rect.size * scale, pos)
		face.name = "Face%d" % e.index
		_parts.add_child(face)
		return
	var label: Label = UiKit.label(e.face_token)
	label.name = "Face%d" % e.index
	label.position = pos
	label.size = rect.size * scale
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parts.add_child(label)


func _icon(tex: Texture2D, px: Vector2, at: Vector2) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = at
	r.size = px
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _clear_parts() -> void:
	_centres.clear()
	for c: Node in _parts.get_children():
		_parts.remove_child(c)
		c.free()
