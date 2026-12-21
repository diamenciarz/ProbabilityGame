class_name WatchPanel
extends PanelContainer
## Waiting at the meeting spot (onboarding.md 4): an arrived player watches a
## walker's road from the light spectate feed (read-only: the street, units,
## telegraphs, hand, Tray and edge lines), sends emotes, voices an enemy with
## preset or typed lines, or replays a beat of their own road. Shown while the
## local player has arrived and anyone is still on a road. The shoulder
## buttons switch between walkers; Free look (hold the right mouse button on
## the street, or push the right stick) pans away from the walker's street
## and snaps back on release.

## Free look: right-stick pan speed in pixels a second, and the dead zone.
const LOOK_STICK_SPEED: float = 320.0
const LOOK_DEAD_ZONE: float = 0.2
## Furthest free look pans from the walker's street, in pixels.
const LOOK_MAX: float = 400.0

var app: MenuApp
var board: Control
var info: Label
var emotes: HBoxContainer
var enemies: HBoxContainer
var presets: HBoxContainer
var line: LineEdit
var replay_button: Button
var stop_button: Button
var feed: Dictionary = {}
var _feed_from: int = 0
var _drawn: String = ""
## Free look: how far the street is panned from the walker's view.
var look_offset: Vector2 = Vector2.ZERO
var _look_dragging: bool = false


func setup(p_app: MenuApp) -> void:
	app = p_app
	name = "WatchPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	offset_left = -460
	offset_right = -12
	offset_top = -300
	offset_bottom = 300
	var v: VBoxContainer = VBoxContainer.new()
	add_child(v)
	board = Control.new()
	board.name = "WatchBoard"
	board.custom_minimum_size = Vector2(420, 260)
	board.clip_contents = true
	board.draw.connect(_draw_board)
	board.gui_input.connect(_on_board_input)
	v.add_child(board)
	info = UiKit.dim("")
	info.name = "WatchInfo"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	emotes = HBoxContainer.new()
	emotes.name = "Emotes"
	v.add_child(emotes)
	for i: int in PartyRoad.EMOTES.size():
		var id: String = PartyRoad.EMOTES[i]
		var b: Button = UiKit.button(PartyRoad.EMOTE_NAMES[i], func() -> void: app.lobby.local_emote(id))
		b.name = "Emote_" + id
		emotes.add_child(b)
	enemies = HBoxContainer.new()
	enemies.name = "Voice"
	v.add_child(enemies)
	presets = HBoxContainer.new()
	presets.name = "Presets"
	v.add_child(presets)
	line = LineEdit.new()
	line.name = "HeckleLine"
	line.placeholder_text = "Say something as the monster"
	line.max_length = PartyRoad.HECKLE_MAX_CHARS
	line.text_submitted.connect(func(t: String) -> void:
		app.lobby.local_heckle(t)
		line.clear())
	v.add_child(line)
	var foot: HBoxContainer = HBoxContainer.new()
	v.add_child(foot)
	replay_button = UiKit.button("Replay a beat", _replay)
	replay_button.name = "Replay"
	foot.add_child(replay_button)
	stop_button = UiKit.button("Stop watching", func() -> void: app.lobby.local_watch(0))
	stop_button.name = "StopWatching"
	foot.add_child(stop_button)
	app.lobby.feed_received.connect(_on_feed)
	visible = false


func _process(delta: float) -> void:
	var mine: PartyRoad.Row = _mine()
	var on: bool = mine != null and mine.state in [PartyRoad.State.ARRIVED, PartyRoad.State.WATCHING] and not app.lobby.party.waiting_for().is_empty() and not (app.top() is RoadScreen) and not (app.top() is FightScreen)
	visible = on
	if not on:
		return
	var watching: bool = mine.state == PartyRoad.State.WATCHING
	_stick_look(delta, watching)
	emotes.visible = watching
	enemies.visible = watching
	presets.visible = watching
	line.visible = watching
	stop_button.visible = watching
	if not watching:
		feed = {}
		info.text = "You've arrived. Click a player on the strip to watch their road, or replay a beat."
	elif _feed_from != mine.watching:
		feed = {}
		info.text = "Watching %s..." % app.lobby.names_of([mine.watching])[0]
	var key: String = str(mine.watching) + str(feed.get("units", [])).md5_text()
	if key != _drawn:
		_drawn = key
		_rebuild_voice()
		board.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	if jb != null and jb.pressed and jb.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		switch_walker(1 if jb.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
		get_viewport().set_input_as_handled()


## The shoulder buttons: watch the next (1) or previous (-1) player on a road.
func switch_walker(step: int) -> void:
	var mine: PartyRoad.Row = _mine()
	if mine == null:
		return
	var next: int = app.lobby.party.next_walker(mine.peer_id, mine.watching, step)
	if next != 0 and next != mine.watching:
		look_offset = Vector2.ZERO
		app.lobby.local_watch(next)


## Free look with the mouse: hold the right button on the street and drag;
## letting go snaps back to the walker's view.
func _on_board_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:
		_look_dragging = mb.pressed
		if not mb.pressed:
			snap_back()
		board.accept_event()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and _look_dragging:
		pan_look(mm.relative)
		board.accept_event()


## Moves the free-look view by `delta` pixels, up to LOOK_MAX from the walker's.
func pan_look(delta: Vector2) -> void:
	look_offset = (look_offset + delta).limit_length(LOOK_MAX)
	board.queue_redraw()


func snap_back() -> void:
	_look_dragging = false
	if look_offset != Vector2.ZERO:
		look_offset = Vector2.ZERO
		board.queue_redraw()


## Free look with the right stick: pans while pushed, snaps back when let go.
func _stick_look(delta: float, watching: bool) -> void:
	if _look_dragging:
		return
	var stick: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if watching and stick.length() > LOOK_DEAD_ZONE:
		pan_look(-stick * LOOK_STICK_SPEED * delta)
	else:
		snap_back()


func _mine() -> PartyRoad.Row:
	if app == null or app.lobby == null or app.net == null or app.net.role == NetSession.Role.OFFLINE:
		return null
	return app.lobby.party.row(app.lobby.local_peer_id())


func _on_feed(walker: int, f: Dictionary) -> void:
	_feed_from = walker
	feed = f
	var hand: PackedStringArray = PackedStringArray()
	for c: Variant in f.get("hand", []):
		var d: Dictionary = c
		if str(d.get("name", "")) != "":
			hand.append("%s%s" % [d["name"], "" if bool(d.get("ready", false)) else " (cooling)"])
	info.text = "%s · Bell %d\n%s\n%s\nHand: %s\nTray: %s" % [f.get("title", ""), int(f.get("bell", 0)), f.get("street_line", ""), f.get("hint", ""), ", ".join(hand), ", ".join(PackedStringArray(f.get("tray", [])))]
	board.queue_redraw()


func _rebuild_voice() -> void:
	UiKit.clear(enemies)
	UiKit.clear(presets)
	for u: Variant in feed.get("units", []):
		var d: Dictionary = u
		if d.get("kind", "") == "monster":
			var id: int = int(d["id"])
			var b: Button = UiKit.button("Voice %s" % d.get("name", "?"), func() -> void: app.lobby.local_voice(id))
			enemies.add_child(b)
	var r: RoadData = RoadBook.load_default().find(StringName(str(feed.get("road", ""))))
	if r != null:
		for h: String in r.heckles:
			var text: String = h.get_slice(": ", 1) if h.contains(": ") else h
			presets.add_child(UiKit.button(text.left(24) + "...", func() -> void: app.lobby.local_heckle(text)))


func _replay() -> void:
	var cls: ClassData = app.session.chosen_class
	if cls == null:
		return
	var r: RoadData = RoadBook.load_default().across_town(cls.id)
	if r == null:
		return
	app.lobby.local_watch(0)
	app.push(&"road", {"class_data": cls, "replay_road": r.id, "replay_beat": 1})


## The walker's street from the feed: hexes, telegraphs, units with HP.
func _draw_board() -> void:
	var hexes: Array = feed.get("hexes", [])
	if hexes.is_empty():
		return
	var size: float = 14.0
	var centre: Vector2 = board.size / 2.0 + look_offset
	var danger: Dictionary = {}
	for d: Variant in feed.get("danger", []):
		danger[Vector2i(int(d[0]), int(d[1]))] = true
	for h: Variant in hexes:
		var q: int = int(h[0])
		var r: int = int(h[1])
		var p: Vector2 = centre + _pixel(q, r, size)
		var col: Color = Color(0.35, 0.3, 0.25) if int(h[2]) == 1 else Color(0.15, 0.25, 0.35)
		if danger.has(Vector2i(q, r)):
			col = Color(0.85, 0.45, 0.1)
		board.draw_circle(p, size * 0.85, col)
	for u: Variant in feed.get("units", []):
		var d: Dictionary = u
		var p: Vector2 = centre + _pixel(int(d["q"]), int(d["r"]), size)
		var col: Color = Color(0.95, 0.85, 0.4) if d["kind"] == "hero" else (Color(0.8, 0.2, 0.25) if d["kind"] == "monster" else Color(0.6, 0.8, 0.9))
		board.draw_circle(p, size * 0.55, col)
		board.draw_string(ThemeDB.fallback_font, p + Vector2(-size, size + 8), "%d" % int(d["hp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10)


static func _pixel(q: int, r: int, size: float) -> Vector2:
	return Vector2(size * sqrt(3.0) * (q + r / 2.0), size * 1.5 * r)
