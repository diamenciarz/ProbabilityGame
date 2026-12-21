class_name HeckleLayer
extends Control
## Heckle bubbles over the enemies of a road fight (onboarding.md 4.3), on
## the walker's screen. One bubble per watcher: a new line from the same
## watcher replaces their last. Each bubble follows its enemy and keeps off
## telegraphs and intent icons; it goes when its time is up or its enemy is
## gone. Cosmetic only: nothing here reaches the Battle.
##
## The fight screen supplies where things are, in this layer's coordinates:
## `anchor_of(unit_id)` returns the enemy's screen position or null when it is
## gone, `blocked_rects()` the telegraph and intent icon rectangles, and
## `hex_width()` the on-screen width of a hex.

var style: HeckleBubbleStyle
var anchor_of: Callable
var blocked_rects: Callable
var hex_width: Callable
var bubbles: Array[HeckleBubble] = []


func setup(p_anchor_of: Callable, p_blocked: Callable, p_hex_width: Callable, p_style: HeckleBubbleStyle = null) -> void:
	name = "HeckleLayer"
	anchor_of = p_anchor_of
	blocked_rects = p_blocked
	hex_width = p_hex_width
	style = p_style if p_style != null else HeckleBubbleStyle.load_default()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Shows `text` as enemy `unit_id`'s bubble, tagged in `ring`. False when the
## enemy is not on screen.
func add(from_peer: int, unit_id: int, text: String, ring: Color, seconds: float) -> bool:
	if anchor_of.call(unit_id) == null:
		return false
	for b: HeckleBubble in bubbles.duplicate():
		if b.from_peer == from_peer:
			_remove(b)
	var bubble: HeckleBubble = HeckleBubble.new()
	bubble.setup(style, from_peer, unit_id, text, ring, seconds)
	add_child(bubble)
	bubbles.append(bubble)
	layout()
	return true


func clear() -> void:
	for b: HeckleBubble in bubbles.duplicate():
		_remove(b)


func _process(delta: float) -> void:
	for b: HeckleBubble in bubbles.duplicate():
		b.seconds_left -= delta
		if b.seconds_left <= 0.0:
			_remove(b)
	layout()


## Places every bubble beside its enemy, clear of telegraphs, intent icons and
## earlier bubbles.
func layout() -> void:
	if bubbles.is_empty():
		return
	var blocked: Array[Rect2] = []
	blocked.assign(blocked_rects.call())
	var radius: float = float(hex_width.call()) * style.body_radius
	for b: HeckleBubble in bubbles.duplicate():
		var at: Variant = anchor_of.call(b.unit_id)
		if at == null:
			_remove(b)
			continue
		var spot: Dictionary = HeckleBubble.place(at, radius, b.full_size(), style.icon_size, style.gap, blocked, Rect2(Vector2.ZERO, size), b.tip_x())
		if bool(spot["shrunk"]) != b.shrunk:
			b.set_shrunk(bool(spot["shrunk"]))
		b.set_spot(spot["spot"])
		var r: Rect2 = spot["rect"]
		b.position = r.position
		b.size = r.size
		blocked.append(r)


func _remove(b: HeckleBubble) -> void:
	bubbles.erase(b)
	if is_instance_valid(b):
		b.queue_free()
