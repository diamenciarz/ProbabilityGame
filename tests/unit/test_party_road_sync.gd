extends GutTest
## Headless 2-peer party road sync (onboarding.md 3, 4 and 8): host and client
## in one process over ENet on localhost. Each road stays on its walker's
## machine; only progress, watch state, emotes, heckles and the light feed
## travel through the host. Set BELL_LOBBY_LOOPBACK=0 to skip.

const PORT: int = 36251

var _roots: Array[Node] = []


func after_each() -> void:
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
	_roots.clear()


func test_progress_watch_emotes_heckles_and_feed_sync() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: LobbyRoom = _mount()
	var client: LobbyRoom = _mount()
	host.local_name = "Ada"
	client.local_name = "Bo"
	assert_eq(host.net.host(PORT), OK)
	host.open_as_host()
	assert_eq(client.net.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool: return host.state.players.size() == 2 and client.state.players.size() == 2, 3.0), "both in the roster")
	var guest: int = client.local_peer_id()
	# The host walks 5 beats; the guest has nothing to walk.
	host.local_road_start(5)
	client.local_road_start(0)
	assert_true(await _until(func() -> bool: return host.party.row(guest) != null and client.party.row(1) != null, 3.0), "both rows reach both peers")
	assert_eq(client.party.row(1).state, PartyRoad.State.WALKING)
	assert_eq(host.party.row(guest).state, PartyRoad.State.ARRIVED)
	host.local_road_progress(2, 3, false)
	assert_true(await _until(func() -> bool: return client.party.row(1).done == 2, 3.0), "the strip's pips reach the client")
	# The guest watches the host's road.
	client.local_watch(1)
	assert_true(await _until(func() -> bool: return host.party.watchers_of(1) == 1 and client.party.row(guest).state == PartyRoad.State.WATCHING, 3.0), "watching syncs")
	var got: Dictionary = {}
	host.emote_received.connect(func(from: int, emote: String) -> void: got["emote"] = [from, emote])
	host.heckle_received.connect(func(from: int, unit_id: int, text: String) -> void: got["heckle"] = [from, unit_id, text])
	client.feed_received.connect(func(walker: int, feed: Dictionary) -> void: got["feed"] = [walker, feed])
	client.local_emote("bravo")
	client.local_voice(7)
	await _until(func() -> bool: return host.party.row(guest).voicing == 7, 3.0)
	client.local_heckle("We waited up.")
	host.local_feed({"title": "Shovel", "bell": 3})
	assert_true(await _until(func() -> bool: return got.has("emote") and got.has("heckle") and got.has("feed"), 3.0), "emote, heckle and feed arrive")
	assert_eq(got["emote"], [guest, "bravo"])
	assert_eq(got["heckle"], [guest, 7, "We waited up."])
	assert_eq((got["feed"] as Array)[0], 1)
	assert_eq(((got["feed"] as Array)[1] as Dictionary)["title"], "Shovel")
	# The host arrives: the whole party is at the meeting spot.
	host.local_road_progress(5, 5, false)
	assert_true(await _until(func() -> bool: return client.party.all_arrived() and host.party.all_arrived(), 3.0), "both see everyone arrived")
	assert_eq(client.party.row(guest).state, PartyRoad.State.ARRIVED, "the watcher stops when the walker arrives")


func test_a_dropped_walker_shows_disconnected_and_the_host_can_start_without() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var host: LobbyRoom = _mount()
	var client: LobbyRoom = _mount()
	assert_eq(host.net.host(PORT + 1), OK)
	host.open_as_host()
	assert_eq(client.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return host.state.players.size() == 2, 3.0))
	var guest: int = client.local_peer_id()
	host.now_override = 100.0
	host.local_road_start(0)
	client.local_road_start(5)
	assert_true(await _until(func() -> bool: return host.party.row(guest) != null, 3.0))
	client.net.leave()
	assert_true(await _until(func() -> bool: return host.party.row(guest) != null and host.party.row(guest).state == PartyRoad.State.DISCONNECTED, 3.0), "Disconnected on the strip")
	assert_eq(host.party.waiting_for(), [guest] as Array[int])
	assert_false(host.start_without(guest), "not before 60 s")
	host.now_override = 160.0
	assert_true(host.start_without(guest))
	assert_true(host.party.all_arrived())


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
