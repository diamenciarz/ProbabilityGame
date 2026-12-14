extends GutTest
## A client that drops mid-fight leaves its hero standing in the fight and the
## host and other clients carry on; a host that quits sends its clients back to
## Play with a message. Over ENet on 127.0.0.1.

const PORT: int = 36410
const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch", &"lamplighter"]

var _sessions: Array[NetSession] = []
var _apps: Array[MenuApp] = []


func after_each() -> void:
	for s: NetSession in _sessions:
		if is_instance_valid(s):
			s.leave()
	_sessions.clear()
	for app: MenuApp in _apps:
		if is_instance_valid(app):
			app.close_net()
	_apps.clear()
	for i: int in 2:
		for p: String in ["user://test_net_drop_settings_%d.cfg" % i, "user://test_net_drop_unlocks_%d.tres" % i]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)


func test_client_drop_mid_fight_leaves_its_hero_and_the_fight_goes_on() -> void:
	var host: NetSession = _mount()
	assert_eq(host.host(PORT), OK)
	var a: NetSession = _mount()
	var b: NetSession = _mount()
	assert_eq(a.join("127.0.0.1", PORT), OK)
	assert_eq(b.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool: return a.joined and b.joined and host.clients_connected == 2, 3.0), "both clients connected")
	var ids: Array[int] = [1, a.multiplayer.get_unique_id(), b.multiplayer.get_unique_id()]
	host.send_setup(ids, CLASSES, 99)
	assert_true(await _until(func() -> bool: return a.battle != null and b.battle != null, 3.0), "both clients built the fight")
	for n: int in 60:
		host.pump_tick()
	assert_true(await _until(func() -> bool: return b.ticks_stepped >= 60, 3.0))
	var a_player: int = a.my_player_id
	a.leave()
	assert_true(await _until(func() -> bool: return host.dropped_peers.has(ids[1]), 3.0), "the host notices the drop")
	var hero_hex: Vector2i = Vector2i.ZERO
	for u: Unit in host.battle.heroes():
		if u.hero.player_id == a_player:
			hero_hex = u.hex
	for n: int in NetSession.HASH_EVERY_TICKS * 2:
		host.pump_tick()
	assert_true(await _until(func() -> bool: return b.ticks_stepped >= 60 + NetSession.HASH_EVERY_TICKS * 2, 3.0), "the other client keeps getting ticks")
	assert_eq(host.battle.heroes().size(), 3, "the dropped hero stays in the fight")
	assert_eq(BattleStateHash.of(b.battle), BattleStateHash.of(host.battle))
	assert_eq(b.desync_count, 0)
	assert_gt(b.hash_ok_count, 0)
	var still: Unit = null
	for u: Unit in host.battle.heroes():
		if u.hero.player_id == a_player:
			still = u
	assert_not_null(still)
	assert_eq(still.hex, hero_hex, "nobody moves the dropped hero")


func test_host_quit_sends_clients_to_play_with_a_message() -> void:
	var host: MenuApp = _app(0)
	var client: MenuApp = _app(1)
	assert_eq(host.net.host(PORT + 1), OK)
	host.lobby.open_as_host()
	host.push(&"net_lobby")
	assert_eq(client.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return client.lobby.local_player() != null, 5.0), "client in the roster")
	client.session.hosting = false
	client.push(&"play")
	client.push(&"net_lobby")
	host.lobby.set_local_ready(true)
	client.lobby.set_local_ready(true)
	assert_true(await _until(func() -> bool: return host.lobby.state.can_start(), 5.0))
	(host.top().get(&"start_button") as Button).pressed.emit()
	assert_eq(host.top().name, "fight")
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "fight", 5.0), "the client follows the host into the fight")
	var cf: FightScreen = client.top() as FightScreen
	assert_true(cf.session.is_mirror(), "the client plays the host's fight")
	host.to_title()
	assert_true(await _until(func() -> bool: return client.top() != null and client.top().name == "play", 5.0), "the client is back on Play (stack %s, role %d)" % [client.stack_ids(), client.net.role])
	assert_eq(client.net.role, NetSession.Role.OFFLINE)
	var notice: Label = client.top().get(&"notice") as Label
	assert_eq(notice.text, "The host left the game.")
	assert_true(notice.visible)


func _app(i: int) -> MenuApp:
	var root: Node = Node.new()
	root.name = "Peer%d" % i
	add_child_autofree(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var app: MenuApp = MenuApp.new()
	app.name = "App"
	app.auto_start = false
	app.settings_path = "user://test_net_drop_settings_%d.cfg" % i
	app.unlocks_path = "user://test_net_drop_unlocks_%d.tres" % i
	root.add_child(app)
	app.lobby.local_name = "P%d" % i
	app.lobby.local_key = "drop-key-%d" % i
	_apps.append(app)
	return app


func _mount() -> NetSession:
	var root: Node = Node.new()
	root.name = "NetRoot"
	add_child_autofree(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var session: NetSession = NetSession.new()
	session.name = "NetSession"
	root.add_child(session)
	_sessions.append(session)
	return session


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
