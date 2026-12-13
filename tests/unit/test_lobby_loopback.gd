extends GutTest
## Host and client in one process sync the lobby roster over ENet on localhost.
## Set BELL_LOBBY_LOOPBACK=0 to skip this if loopback ENet is flaky. The roster
## rules themselves are in test_lobby_state.gd.

const PORT: int = 36240
const PORT_SETUP: int = 36251

var _roots: Array[Node] = []


func after_each() -> void:
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
	_roots.clear()


func test_host_and_client_share_class_and_ready() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host_room: LobbyRoom = _mount()
	var client_room: LobbyRoom = _mount()
	host_room.local_name = "Ada"
	client_room.local_name = "Bo"
	assert_eq(host_room.net.host(PORT), OK)
	host_room.open_as_host()
	host_room.set_local_class(&"stoker")
	assert_eq(client_room.net.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool:
		return _has_name(host_room.state, "Bo") and _has_name(client_room.state, "Ada") and _has_name(client_room.state, "Bo")
	, 3.0), "both peers list Ada and Bo")
	var guest_id: int = _guest_id(host_room.state)
	assert_gt(guest_id, 1)
	client_room.set_local_class(&"lamplighter")
	client_room.set_local_ready(true)
	assert_true(await _until(func() -> bool:
		var guest: LobbyState.Player = host_room.state.find(guest_id)
		return guest != null and guest.class_id == &"lamplighter" and guest.ready and client_room.state.find(1) != null and client_room.state.find(1).class_id == &"stoker"
	, 3.0), "class and ready reach the host, and the host's class reaches the client")
	host_room.set_local_ready(true)
	assert_true(host_room.state.can_start())
	assert_true(await _until(func() -> bool: return client_room.state.can_start(), 3.0), "client sees that everyone is ready")
	assert_eq(client_room.state.snapshot(), host_room.state.snapshot())
	client_room.net.leave()
	assert_true(await _until(func() -> bool: return host_room.state.players.size() == 1, 3.0), "a disconnect leaves the host's roster")
	assert_eq(host_room.state.players[0].display_name, "Ada")
	assert_true(host_room.state.find(1).ready)
	assert_true(host_room.state.can_start(), "the host remains ready alone")


func test_host_sends_the_setup_and_binds_heroes() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host_room: LobbyRoom = _mount()
	var client_room: LobbyRoom = _mount()
	host_room.local_name = "Ada"
	client_room.local_name = "Bo"
	assert_eq(host_room.net.host(PORT_SETUP), OK)
	host_room.open_as_host()
	host_room.set_local_class(&"stoker")
	host_room.set_local_ready(true)
	assert_eq(client_room.net.join("127.0.0.1", PORT_SETUP), OK)
	assert_true(await _until(func() -> bool:
		return client_room.local_player() != null and _has_name(client_room.state, "Ada")
	, 3.0), "client is in the roster")
	client_room.set_local_class(&"lamplighter")
	client_room.set_local_ready(true)
	assert_true(await _until(func() -> bool: return host_room.state.can_start(), 3.0), "both ready")
	assert_false(client_room.begin_fight(1), "a client cannot start")
	assert_true(host_room.begin_fight(4242))
	assert_eq(host_room.fight.rng_seed, 4242)
	assert_eq(host_room.net.hero_for_peer(1), 1)
	assert_null(host_room.net.battle)
	assert_false(host_room.net.running)
	assert_true(await _until(func() -> bool:
		return client_room.fight != null and client_room.fight.rng_seed == 4242
	, 3.0), "client receives the seed")
	assert_eq(client_room.fight.peer_ids, host_room.fight.peer_ids)
	assert_eq(client_room.fight.class_ids[0], &"stoker")
	assert_eq(client_room.fight.class_ids[1], &"lamplighter")
	var guest: int = _guest_id(host_room.state)
	assert_eq(host_room.fight.hero_id_for(guest), 2)
	assert_eq(client_room.net.hero_for_peer(guest), 2)
	assert_eq(client_room.net.hero_for_peer(1), 1)
	assert_true(client_room.net.heroes_bound)


func _has_name(state: LobbyState, display_name: String) -> bool:
	for row: LobbyState.Player in state.players:
		if row.display_name == display_name:
			return true
	return false


func _guest_id(state: LobbyState) -> int:
	for row: LobbyState.Player in state.players:
		if row.peer_id != 1:
			return row.peer_id
	return 0


func _mount() -> LobbyRoom:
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
