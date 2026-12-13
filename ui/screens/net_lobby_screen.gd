extends MenuScreen
## Network lobby. The host's LobbyRoom is the roster every peer shows.
## Each row is a name, a class and ready. Start is enabled only for the
## host, and only when every player is ready. Start loads a local fight.

var start_button: Button
var class_pick: OptionButton
var ready_toggle: CheckButton
var _players: VBoxContainer
var _classes: Array[ClassData] = []
var _class_ids: Array[StringName] = []
var _syncing: bool = false
var _sent_default: bool = false
var _left: bool = false


func build() -> void:
	var c: VBoxContainer = layout("Lobby")
	if app.net.role == NetSession.Role.HOST and app.session.host_ip != "":
		c.add_child(UiKit.dim("Share %s:%d" % [app.session.host_ip, app.session.host_port]))
	elif app.net.role == NetSession.Role.CLIENT:
		c.add_child(UiKit.dim("Joined %s:%d" % [app.session.host_ip, app.session.host_port]))
	c.add_child(UiKit.dim("Start loads a fight on this machine. The setup is not sent to other players yet."))
	c.add_child(UiKit.header("Players"))
	_players = UiKit.vbox(6)
	_players.name = "Players"
	c.add_child(_players)
	_classes = FightRunner.class_registry()
	var names: PackedStringArray = PackedStringArray()
	for class_data: ClassData in _classes:
		_class_ids.append(class_data.id)
		names.append(class_data.display_name)
	class_pick = UiKit.option_row(c, "Class", names, 0, _on_class)
	class_pick.name = "ClassPick"
	ready_toggle = UiKit.check_row(c, "Ready", false, _on_ready)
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


func _refresh() -> void:
	if _syncing or not is_inside_tree() or _players == null:
		return
	_syncing = true
	UiKit.clear(_players)
	var mine: LobbyState.Player = app.lobby.local_player()
	for row: LobbyState.Player in app.lobby.state.players:
		var ready: String = "Ready" if row.ready else "Not ready"
		_players.add_child(UiKit.label("%s · %s · %s" % [row.display_name, _class_label(row.class_id), ready]))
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
	if need_default:
		_sent_default = true
		app.lobby.set_local_class(_class_ids[0])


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


## Loads a fight on this machine from the host's class.
func _start_fight() -> void:
	# TODO step 2: send this setup (class ids and seed) to the other peers.
	if app.net.role != NetSession.Role.HOST or not app.lobby.state.can_start():
		return
	var class_id: StringName = &""
	var mine: LobbyState.Player = app.lobby.local_player()
	if mine != null:
		class_id = mine.class_id
	var class_data: ClassData = _class_data(class_id)
	var rng_seed: int = randi()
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
