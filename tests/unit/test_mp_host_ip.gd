extends GutTest
## Host-IP lobby: address checks, 1-player start, a mid-lobby drop, and a
## returning seat. Menu join errors stay on the join screen or return to Play.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const PORT: int = 36610

var app: MenuApp
var _roots: Array[Node] = []
var _apps: Array[MenuApp] = []


func after_each() -> void:
	if app != null and is_instance_valid(app):
		app.close_net()
	app = null
	for extra: MenuApp in _apps:
		if is_instance_valid(extra):
			extra.close_net()
	_apps.clear()
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
		if root.get_node_or_null("App") != null:
			root.queue_free()
	_roots.clear()
	Fixture.clean()
	for i: int in 2:
		for p: String in ["user://gut_mp_host_settings_%d.cfg" % i, "user://gut_mp_host_unlocks_%d.tres" % i]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)


func test_address_problem_names_bad_ips_and_accepts_localhost() -> void:
	assert_eq(NetSession.address_problem(""), "Enter an IP address and a port from 1 to 65535.")
	assert_eq(NetSession.address_problem("999.1.1.1"), "That is not a valid IP address.")
	assert_eq(NetSession.address_problem("not a host"), "That is not a valid IP address or host name.")
	assert_eq(NetSession.address_problem("127.0.0.1"), "")
	assert_eq(NetSession.address_problem("localhost"), "")
	assert_eq(NetSession.address_problem("192.168.0.12"), "")


func test_bad_ip_stays_on_the_join_screen() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	_press("PlayButton")
	_press("JoinbyIP")
	var join: Node = app.top()
	(join.get(&"ip_field") as LineEdit).text = "999.1.1.1"
	_press("Join")
	assert_eq(app.top().name, "join")
	assert_string_contains((join.get(&"error_label") as Label).text, "not a valid IP")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)


func test_unreachable_host_returns_to_play_with_a_message() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	_press("PlayButton")
	_press("JoinbyIP")
	var join: Node = app.top()
	(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
	(join.get(&"port_field") as SpinBox).value = 40124
	join.set(&"timeout_seconds", 0.4)
	_press("Join")
	assert_true(await _until(func() -> bool: return app.top().name == "play", 2.0), "failed join returns to Play")
	var notice: Label = app.top().find_child("NetNotice", true, false) as Label
	assert_string_contains(notice.text, "did not answer")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)


func test_one_player_host_can_ready_and_start() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	_press("PlayButton")
	_press("Host")
	_press("OpenLobby")
	assert_eq(app.lobby.state.players.size(), 1)
	(app.top().get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_true(app.lobby.state.can_start(), "the host alone is a party of one")
	_press("Start")
	assert_eq(app.top().name, "fight")
	app.to_title()


func test_lobby_drop_and_rejoin_restore_the_seat() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: LobbyRoom = _mount("host-key")
	var client: LobbyRoom = _mount("seat-bo")
	host.local_name = "Ada"
	client.local_name = "Bo"
	assert_eq(host.net.host(PORT), OK)
	host.open_as_host()
	host.set_campaign(CampaignSave.new())
	host.set_local_class(&"stoker")
	host.set_local_ready(true)
	assert_eq(client.net.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool: return host.state.players.size() == 2 and client.local_player() != null, 3.0))
	client.set_local_class(&"lamplighter")
	client.set_local_ready(true)
	assert_true(await _until(func() -> bool: return host.state.can_start(), 3.0), "both ready")
	client.net.leave()
	assert_true(await _until(func() -> bool: return host.state.players.size() == 1, 3.0), "the drop leaves the host alone")
	assert_true(host.state.can_start(), "the remaining host can still start")
	assert_eq(client.net.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool:
		var me: LobbyState.Player = client.local_player()
		return host.state.players.size() == 2 and me != null and me.class_id == &"lamplighter"
	, 3.0), "the returning player gets the seat and class back")
	assert_false(host.state.can_start(), "ready is cleared on the new row until they ready again")


func test_host_drop_sends_the_client_back_to_play() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: MenuApp = _mount_app(0, PORT + 2)
	host.push(&"host")
	host.push(&"net_lobby")
	var client: MenuApp = _mount_app(1, PORT + 2)
	var join: MenuScreen = client.push(&"join")
	(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
	(join.get(&"port_field") as SpinBox).value = PORT + 2
	(join.get(&"join_button") as Button).pressed.emit()
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "net_lobby" and client.lobby.local_player() != null, 6.0), "client joined the lobby")
	host.to_title()
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "play", 5.0), "the client is back on Play")
	var notice: Label = client.top().find_child("NetNotice", true, false) as Label
	assert_not_null(notice)
	if notice != null:
		assert_eq(notice.text, "The host left the game.")
	assert_eq(client.net.role, NetSession.Role.OFFLINE)


func test_six_lobby_peers_ready_and_a_seventh_is_refused() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: LobbyRoom = _mount("h")
	host.local_name = "Host"
	assert_eq(host.net.host(PORT + 1), OK)
	host.open_as_host()
	host.set_local_ready(true)
	var clients: Array[LobbyRoom] = []
	for i: int in NetSession.MAX_CLIENTS:
		var c: LobbyRoom = _mount("c%d" % i)
		c.local_name = "P%d" % i
		assert_eq(c.net.join("127.0.0.1", PORT + 1), OK)
		clients.append(c)
	assert_true(await _until(func() -> bool: return host.state.players.size() == NetSession.MAX_PEERS, 4.0), "six players in the lobby")
	for c: LobbyRoom in clients:
		c.set_local_ready(true)
	assert_true(await _until(func() -> bool: return host.state.can_start(), 3.0), "six ready players can start")
	var extra: LobbyRoom = _mount("extra")
	assert_eq(extra.net.join("127.0.0.1", PORT + 1), OK)
	await _until(func() -> bool: return extra.net.joined or extra.net.did_fail, 1.0)
	assert_false(extra.net.joined, "a seventh peer never joins")
	assert_eq(host.state.players.size(), NetSession.MAX_PEERS)


func _press(node_name: String) -> void:
	var b: BaseButton = app.top().find_child(node_name, true, false) as BaseButton
	assert_not_null(b, "button %s on %s" % [node_name, app.top().name])
	if b != null:
		b.pressed.emit()


func _mount_app(index: int, port: int) -> MenuApp:
	var root: Node = Node.new()
	root.name = "HostIpPeer%d" % index
	add_child(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var made: MenuApp = MenuApp.new()
	made.name = "App"
	made.auto_start = false
	made.settings_path = "user://gut_mp_host_settings_%d.cfg" % index
	made.unlocks_path = "user://gut_mp_host_unlocks_%d.tres" % index
	made.campaign_slots_root = ""
	root.add_child(made)
	made.settings.set_value("network", "player_name", "Host" if index == 0 else "Client")
	made.settings.set_value("network", "player_key", "gut-mp-host-%d" % index)
	made.settings.set_value("network", "default_port", port)
	made.settings.set_value("audio", "master_volume", 0)
	_roots.append(root)
	_apps.append(made)
	return made


func _mount(key: String) -> LobbyRoom:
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


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
