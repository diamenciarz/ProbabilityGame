extends MenuScreen
## Network lobby. The host's LobbyRoom is the roster every peer shows.
## Six plaques (art guide section 26): a seated player uses slot 1 to 6 in
## peer-id order, and an empty seat uses the empty plaque. Start is enabled
## only for the host, and only when every player is ready. Start sends the
## class list and seed, then loads a local fight for the host's class.

var start_button: Button
var class_pick: OptionButton
var ready_toggle: CheckButton
var _slots: VBoxContainer
var _voice: AudioStreamPlayer
var _classes: Array[ClassData] = []
var _class_ids: Array[StringName] = []
var _syncing: bool = false
var _sent_default: bool = false
var _left: bool = false
## Peer id to the ready flag last drawn, so Ready plays only when it turns on.
var _was_ready: Dictionary[int, bool] = {}
var _heard_ready: bool = false


func build() -> void:
	var c: VBoxContainer = layout("Lobby")
	_install_background()
	_voice = AudioStreamPlayer.new()
	_voice.name = "LobbySfx"
	_voice.bus = &"UI"
	add_child(_voice)
	if app.net.role == NetSession.Role.HOST and app.session.host_ip != "":
		c.add_child(UiKit.dim("Share %s:%d" % [app.session.host_ip, app.session.host_port]))
	elif app.net.role == NetSession.Role.CLIENT:
		c.add_child(UiKit.dim("Joined %s:%d" % [app.session.host_ip, app.session.host_port]))
	c.add_child(UiKit.dim("Start sends the class list and seed. This machine still loads its own fight."))
	c.add_child(UiKit.header("Players"))
	_slots = UiKit.vbox(8)
	_slots.name = "Slots"
	var scroll: ScrollContainer = UiKit.scroll(_slots)
	scroll.name = "SlotScroll"
	c.add_child(scroll)
	var form: Container = _form_panel(c)
	_classes = FightRunner.class_registry()
	var names: PackedStringArray = PackedStringArray()
	for class_data: ClassData in _classes:
		_class_ids.append(class_data.id)
		names.append(class_data.display_name)
	class_pick = UiKit.option_row(form, "Class", names, 0, _on_class)
	class_pick.name = "ClassPick"
	ready_toggle = UiKit.check_row(form, "Ready", false, _on_ready)
	ready_toggle.name = "Ready"
	start_button = UiKit.button("Start", _start_fight)
	start_button.name = "Start"
	footer.add_child(start_button)
	if not app.lobby.roster_changed.is_connected(_refresh):
		app.lobby.roster_changed.connect(_refresh)
	if not app.lobby.kicked.is_connected(_on_kicked):
		app.lobby.kicked.connect(_on_kicked)
	_refresh()


func on_shown() -> void:
	_refresh()
	if ready_toggle.disabled:
		focus_first()
	else:
		ready_toggle.grab_focus()


func has_unsaved_choice() -> bool:
	return true


func _exit_tree() -> void:
	if app != null and is_instance_valid(app) and app.lobby != null and is_instance_valid(app.lobby):
		if app.lobby.roster_changed.is_connected(_refresh):
			app.lobby.roster_changed.disconnect(_refresh)
		if app.lobby.kicked.is_connected(_on_kicked):
			app.lobby.kicked.disconnect(_on_kicked)
	# The host screen still holds the server. A client leaving this screen drops it.
	if app != null and is_instance_valid(app) and app.net != null and is_instance_valid(app.net) and app.net.role == NetSession.Role.CLIENT:
		app.close_net()


func _install_background() -> void:
	var tex: Texture2D = AssetLookup.lobby_background()
	if tex == null:
		return
	var bg := TextureRect.new()
	bg.name = "LobbyBackground"
	bg.texture = tex
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	var plain: Panel = get_child(1) as Panel
	if plain != null:
		plain.visible = false


## The class picker and Ready sit on the brass panel. With no texture they sit in the column.
func _form_panel(column: VBoxContainer) -> Container:
	var tex: Texture2D = AssetLookup.lobby_panel()
	if tex == null:
		return column
	var panel := PanelContainer.new()
	panel.name = "LobbyPanel"
	var style := StyleBoxTexture.new()
	style.texture = tex
	var margin: int = AssetLookup.LOBBY_PANEL_MARGIN
	style.texture_margin_left = margin
	style.texture_margin_top = margin
	style.texture_margin_right = margin
	style.texture_margin_bottom = margin
	style.content_margin_left = float(margin)
	style.content_margin_top = float(margin)
	style.content_margin_right = float(margin)
	style.content_margin_bottom = float(margin)
	panel.add_theme_stylebox_override(&"panel", style)
	column.add_child(panel)
	return panel


func _refresh() -> void:
	if _syncing or not is_inside_tree() or _slots == null:
		return
	_syncing = true
	UiKit.clear(_slots)
	var players: Array[LobbyState.Player] = app.lobby.state.players
	for i: int in LobbyState.MAX_PLAYERS:
		var view := LobbySlotView.new()
		view.name = "Slot%d" % (i + 1)
		if i < players.size():
			var row: LobbyState.Player = players[i]
			view.present(i + 1, row.display_name, row.class_id, _class_label(row.class_id), row.ready, row.peer_id == 1, true)
		else:
			view.present(0, "", &"", "", false, false, false)
		_slots.add_child(view)
	var mine: LobbyState.Player = app.lobby.local_player()
	var picked: int = 0
	if mine != null:
		for i: int in _class_ids.size():
			if _class_ids[i] == mine.class_id:
				picked = i
				break
	if class_pick.selected != picked:
		class_pick.selected = picked
	var ready: bool = false
	var need_default: bool = false
	if mine != null:
		ready = mine.ready
		if mine.class_id == &"" and not _class_ids.is_empty() and not _sent_default:
			need_default = true
	ready_toggle.set_pressed_no_signal(ready)
	class_pick.disabled = mine == null
	ready_toggle.disabled = mine == null
	var hosting: bool = app.net.role == NetSession.Role.HOST
	start_button.disabled = not (hosting and app.lobby.state.can_start())
	if start_button.disabled:
		start_button.tooltip_text = "Everyone must be ready" if hosting else "The host starts the fight"
	else:
		start_button.tooltip_text = ""
	_syncing = false
	_play_new_ready(players)
	if need_default:
		_sent_default = true
		app.lobby.set_local_class(_class_ids[0])


func _play_new_ready(players: Array[LobbyState.Player]) -> void:
	for row: LobbyState.Player in players:
		var was: bool = false
		if _was_ready.has(row.peer_id):
			was = _was_ready[row.peer_id]
		if _heard_ready and row.ready and not was:
			_play(AssetLookup.LOBBY_READY)
		_was_ready[row.peer_id] = row.ready
	_heard_ready = true


func _play(file: String) -> void:
	if _voice == null:
		return
	var stream: AudioStream = AssetLookup.sfx(file)
	if stream == null:
		return
	_voice.stream = stream
	_voice.play()


func _class_label(class_id: StringName) -> String:
	if class_id == &"":
		return "choosing class"
	for class_data: ClassData in _classes:
		if class_data.id == class_id:
			return class_data.display_name
	return String(class_id)


func _on_class(index: int) -> void:
	if _syncing or index < 0 or index >= _class_ids.size():
		return
	app.lobby.set_local_class(_class_ids[index])


func _on_ready(on: bool) -> void:
	if _syncing:
		return
	app.lobby.set_local_ready(on)


func _on_kicked(reason: String) -> void:
	if _left or app == null:
		return
	_left = true
	app.net_notice = reason if reason.begins_with("Could not join") else "Could not join: %s" % reason
	app.close_net()
	app.return_to(&"play")


## Sends the setup, then loads a fight on this machine from the host's class.
func _start_fight() -> void:
	if app.net.role != NetSession.Role.HOST or not app.lobby.state.can_start():
		return
	var rng_seed: int = randi()
	if not app.lobby.begin_fight(rng_seed):
		return
	_play(AssetLookup.LOBBY_START)
	var class_id: StringName = &""
	var mine: LobbyState.Player = app.lobby.local_player()
	if mine != null:
		class_id = mine.class_id
	var class_data: ClassData = _class_data(class_id)
	app.session.quick_fight = true
	app.session.chosen_class = class_data
	app.session.fight_seed = rng_seed
	app.push(&"fight", {"class_data": class_data, "seed": rng_seed})


func _class_data(class_id: StringName) -> ClassData:
	for class_data: ClassData in _classes:
		if class_data.id == class_id:
			return class_data
	if not _classes.is_empty():
		return _classes[0]
	return load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
