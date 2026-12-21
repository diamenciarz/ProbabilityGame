extends GutTest
## Multiplayer campaign start: each peer walks their own Road at Dusk at the
## same time. The host finishing first does not yank a client off their road,
## and a walker who drops mid-road can rejoin without leaving the host waiting
## on a stale disconnected chip.

const PORT: int = 36640
const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch"]

var _apps: Array[MenuApp] = []
var _roots: Array[Node] = []


func after_each() -> void:
	for app: MenuApp in _apps:
		if is_instance_valid(app):
			app.close_net()
	_apps.clear()
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
		root.queue_free()
	_roots.clear()
	for i: int in 4:
		for p: String in ["user://gut_mp_road_settings_%d.cfg" % i, "user://gut_mp_road_unlocks_%d.tres" % i]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)


func test_two_players_walk_roads_in_parallel_and_meet() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: MenuApp = await _lobby(PORT)
	var client: MenuApp = _apps[1]
	_start_campaign(host)
	assert_true(await _until(func() -> bool: return host.top() != null and host.top().name == "story_intro" and client.top() != null and client.top().name == "story_intro", 5.0), "both open the story intro")
	_press(host, "Skip")
	_press(client, "Skip")
	assert_true(await _until(func() -> bool: return _on_road(host) and _on_road(client), 5.0), "both walk their own road at once")
	assert_true(_on_road(host) and _on_road(client), "neither waits for the other to start")
	_finish_road(host)
	assert_true(await _until(func() -> bool: return host.top() != null and host.top().name == "story_intro", 3.0), "the host returns to the bridge")
	assert_true(_on_road(client), "the client stays on their road after the host arrives")
	_finish_road(client)
	assert_true(await _until(func() -> bool: return host.lobby.party.all_arrived() or not host.lobby.party.active(), 5.0), "the party is together")
	var intro: Node = host.top()
	if intro != null and intro.get(&"_together_left") != null:
		intro.set(&"_together_left", 0.0)
	assert_true(await _until(func() -> bool: return host.top() != null and host.top().name == "tallow_map", 12.0), "the night begins once both have arrived")
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "tallow_map", 5.0), "the client follows to the chart")


func test_a_walker_who_drops_mid_road_can_rejoin_without_a_soft_lock() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: LobbyRoom = _mount_room("host")
	var client: LobbyRoom = _mount_room("seat-bo")
	host.local_name = "Ada"
	client.local_name = "Bo"
	var save: CampaignSave = CampaignSave.new()
	assert_eq(host.net.host(PORT + 1), OK)
	host.open_as_host()
	host.set_campaign(save)
	host.set_local_class(&"stoker")
	assert_eq(client.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return host.state.players.size() == 2 and client.local_player() != null, 3.0))
	client.set_local_class(&"kitchen_witch")
	assert_true(await _until(func() -> bool: return host.state.find(client.local_peer_id()) != null and host.state.find(client.local_peer_id()).class_id == &"kitchen_witch", 3.0))
	host.local_road_start(5)
	client.local_road_start(5)
	assert_true(await _until(func() -> bool: return host.party.row(client.local_peer_id()) != null, 3.0))
	var old_id: int = client.local_peer_id()
	host.party.report_progress(old_id, 2, 3, false, host.now())
	client.net.leave()
	assert_true(await _until(func() -> bool: return host.party.row(old_id) != null and host.party.row(old_id).state == PartyRoad.State.DISCONNECTED, 3.0), "Disconnected chip stays")
	assert_eq(host.party.waiting_for().has(old_id), true)
	assert_eq(client.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return client.local_player() != null and host.party.row(old_id) == null, 4.0), "the old peer id is gone")
	var new_id: int = client.local_peer_id()
	assert_true(await _until(func() -> bool: return host.party.row(new_id) != null, 3.0), "the chip follows the new peer id")
	assert_eq(host.party.row(new_id).done, 2, "progress is kept")
	assert_ne(host.party.row(new_id).state, PartyRoad.State.DISCONNECTED)
	assert_false(host.party.waiting_for().has(old_id), "the host is not waiting on the old id")
	host.party.report_progress(1, 5, 5, false, host.now())
	host.party.report_progress(new_id, 5, 5, false, host.now())
	assert_true(host.party.all_arrived(), "both arrived after the rejoin")


func _mount_room(key: String) -> LobbyRoom:
	var root: Node = Node.new()
	root.name = "NetRoot"
	add_child_autofree(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var session: NetSession = NetSession.new()
	session.name = "NetSession"
	var room: LobbyRoom = LobbyRoom.new()
	room.name = "LobbyRoom"
	room.net = session
	room.local_key = key
	root.add_child(session)
	root.add_child(room)
	_roots.append(root)
	return room


func _lobby(port: int) -> MenuApp:
	var host: MenuApp = _mount(0, false)
	var save: CampaignSave = CampaignSave.new()
	save.rng_seed = 7
	host.session.save = save
	host.session.night = 1
	host.session.mode = MenuSession.Mode.CAMPAIGN
	host.settings.set_value("network", "default_port", port)
	host.push(&"host")
	host.push(&"net_lobby")
	host.lobby.set_local_class(CLASSES[0])
	var client: MenuApp = _mount(1, false)
	client.settings.set_value("network", "player_key", "gut-mp-road-1")
	client.lobby.local_key = "gut-mp-road-1"
	var join: MenuScreen = client.push(&"join")
	(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
	(join.get(&"port_field") as SpinBox).value = port
	(join.get(&"join_button") as Button).pressed.emit()
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "net_lobby" and client.lobby.local_player() != null, 6.0), "client joined")
	client.lobby.set_local_class(CLASSES[1])
	assert_true(await _until(func() -> bool: return client.lobby.local_player() != null and client.lobby.local_player().class_id == CLASSES[1], 4.0))
	client.lobby.set_local_ready(true)
	host.lobby.set_local_ready(true)
	assert_true(await _until(func() -> bool: return host.lobby.state.can_start(), 4.0), "both ready")
	return host


func _start_campaign(host: MenuApp) -> void:
	(host.top().get(&"start_button") as Button).pressed.emit()


func _mount(index: int, walked: bool) -> MenuApp:
	var root: Node = Node.new()
	root.name = "Peer%d" % index
	add_child(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var app: MenuApp = MenuApp.new()
	app.name = "App"
	app.auto_start = false
	app.settings_path = "user://gut_mp_road_settings_%d.cfg" % index
	app.unlocks_path = "user://gut_mp_road_unlocks_%d.tres" % index
	app.campaign_slots_root = ""
	root.add_child(app)
	if walked:
		RoadBook.load_default().mark_all_walked(app.unlocks)
	app.settings.set_value("network", "player_name", "Host" if index == 0 else "Client")
	app.settings.set_value("audio", "master_volume", 0)
	_roots.append(root)
	_apps.append(app)
	return app


func _on_road(app: MenuApp) -> bool:
	if app.top() == null:
		return false
	if app.top().name == "road":
		return true
	return app.top() is FightScreen and (app.top() as FightScreen).road != null


func _finish_road(app: MenuApp) -> void:
	var guard: int = 0
	while guard < 8 and _on_road(app):
		guard += 1
		if app.top().name == "fight":
			app.pop()
		if app.top() != null and app.top().name == "road":
			var road: RoadScreen = app.top() as RoadScreen
			road.legs.clear()
			road.call(&"_close")
		elif app.top() != null and app.top().name == "fight":
			app.pop()


func _press(app: MenuApp, node_name: String) -> void:
	var b: BaseButton = app.top().find_child(node_name, true, false) as BaseButton
	assert_not_null(b, "%s on %s" % [node_name, app.top().name if app.top() != null else "none"])
	if b != null:
		b.pressed.emit()


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
