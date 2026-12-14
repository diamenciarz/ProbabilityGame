extends GutTest
## Drop-in joining (docs/campaign-save.md): a peer joins between fights, a
## connection during a fight waits for it to end, and a player who leaves gets
## their seat back. Host and clients run in one process over ENet on localhost.

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
const PORT: int = 36310
const SAVE_PATH: String = "user://gut_campaign_join.json"
const CLIENT_PATH: String = "user://gut_campaign_join_client.json"

var _roots: Array[Node] = []


func after_each() -> void:
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
	_roots.clear()
	for p: String in [SAVE_PATH, SAVE_PATH + ".tmp", CLIENT_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _campaign() -> CampaignSave:
	var s: CampaignSave = CampaignSave.new()
	s.record_clear(1)
	s.rng_seed = 99
	BagFixture.award(s, &"old_ladle", 2)
	BagFixture.award(s, &"wet_pennies", 1)
	return s


func _mount(key: String = "") -> LobbyRoom:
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
	if key != "":
		room.local_key = key
	root.add_child(session)
	root.add_child(room)
	_roots.append(root)
	return room


func _host(port: int, save: CampaignSave) -> LobbyRoom:
	var host: LobbyRoom = _mount()
	host.local_name = "Ada"
	assert_eq(host.net.host(port), OK)
	host.open_as_host()
	host.set_campaign(save)
	host.save_path = SAVE_PATH
	host.set_local_class(&"stoker")
	return host


func _join(room: LobbyRoom, port: int, class_id: StringName) -> void:
	assert_eq(room.net.join("127.0.0.1", port), OK)
	assert_true(await _until(func() -> bool: return room.campaign != null and room.state.find(room.local_peer_id()) != null, 3.0), "the client gets the roster and the campaign")
	room.set_local_class(class_id)
	assert_true(await _until(func() -> bool:
		var me: LobbyState.Player = room.local_player()
		return me != null and me.class_id == class_id, 3.0), "the class pick came back in the roster")


## Starts a fight for everyone in the host's roster and returns the hashes of
## every peer's Battle once they all have one.
func _fight(host: LobbyRoom, clients: Array[LobbyRoom]) -> Array[String]:
	var host_dict: Dictionary = host.campaign.to_dict()
	for c: LobbyRoom in clients:
		assert_true(await _until(func() -> bool: return c.campaign != null and c.campaign.to_dict() == host_dict, 3.0), "a client holds the host's snapshot")
	var ids: Array[int] = []
	var classes: Array[StringName] = []
	for row: LobbyState.Player in host.state.players:
		ids.append(row.peer_id)
		classes.append(row.class_id)
	host.begin_fight()
	host.net.send_setup(ids, classes, host.campaign.fight_seed())
	for c: LobbyRoom in clients:
		assert_true(await _until(func() -> bool: return c.net.battle != null and c.net.battle.heroes().size() == ids.size(), 3.0), "a client built the fight")
	var out: Array[String] = [BattleStateHash.of(host.net.battle)]
	for c: LobbyRoom in clients:
		out.append(BattleStateHash.of(c.net.battle))
	return out


func test_peers_join_between_fights_and_every_hash_agrees() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT, save)
	var a: LobbyRoom = _mount("key-a")
	a.local_name = "Bo"
	await _join(a, PORT, &"lamplighter")
	var first: Array[String] = await _fight(host, [a])
	assert_eq(first[0], first[1], "host and client agree in fight 1")
	var budget_two: int = host.net.battle.threat_budget
	assert_eq(host.end_fight(true), 0)
	assert_eq(save.fights_cleared, 1, "the won fight is recorded")
	assert_true(FileAccess.file_exists(SAVE_PATH), "the host saved after the fight")
	var saved: CampaignSave = CampaignSave.load_or_new(SAVE_PATH)
	assert_eq(saved.fights_cleared, 1)
	assert_true(saved.same_as(save))

	var b: LobbyRoom = _mount("key-b")
	b.local_name = "Cy"
	await _join(b, PORT, &"kitchen_witch")
	assert_eq(b.campaign.fights_cleared, 1, "the newcomer got the campaign snapshot")
	assert_eq(b.campaign.rng_seed, 99)
	assert_eq(host.state.players.size(), 3)
	var second: Array[String] = await _fight(host, [a, b])
	assert_eq(second[0], second[1], "host and client A agree in fight 2")
	assert_eq(second[0], second[2], "host and the new client B agree in fight 2")
	assert_eq(host.net.battle.heroes().size(), 3)
	assert_gt(host.net.battle.threat_budget, budget_two, "the threat budget was recomputed for 3 players")
	assert_eq(b.net.my_player_id, host.net.owners[b.local_peer_id()], "the newcomer owns its own hero")
	assert_ne(b.net.my_player_id, a.net.my_player_id)
	assert_ne(first[0], second[0])


func test_a_connection_during_a_fight_is_held_until_it_ends() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT + 1, save)
	var a: LobbyRoom = _mount("key-a")
	await _join(a, PORT + 1, &"lamplighter")
	await _fight(host, [a])
	var late: LobbyRoom = _mount("key-late")
	late.local_name = "Late"
	var notices: Array[String] = []
	late.join_held.connect(func(reason: String) -> void: notices.append(reason))
	assert_eq(late.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return host.held_peers().size() == 1 and not notices.is_empty(), 3.0), "the host holds it and tells it why")
	assert_eq(host.state.players.size(), 2, "the roster did not change mid-fight")
	assert_eq(save.slots.size(), 2, "and no seat was taken")
	assert_null(late.campaign, "the held peer has no campaign yet")
	var before: String = BattleStateHash.of(host.net.battle)
	late.request_class.rpc_id(1, "stoker")
	for i: int in 5:
		host.net.pump_tick()
	await get_tree().process_frame
	assert_eq(host.state.players.size(), 2, "a held peer cannot act")
	assert_eq(host.net.battle.heroes().size(), 2, "the fight kept its two heroes")
	assert_ne(BattleStateHash.of(host.net.battle), before, "the fight itself went on")
	assert_eq(host.end_fight(true), 1, "one held connection was admitted")
	assert_true(await _until(func() -> bool: return late.campaign != null and late.state.players.size() == 3, 3.0), "it is in the roster and has the snapshot")
	assert_eq(host.held_peers().size(), 0)
	late.set_local_class(&"kitchen_witch")
	assert_true(await _until(func() -> bool: return host.state.find(late.local_peer_id()).class_id == &"kitchen_witch", 3.0))
	var hashes: Array[String] = await _fight(host, [a, late])
	assert_eq(hashes[0], hashes[1])
	assert_eq(hashes[0], hashes[2], "the deferred player takes part in the next fight")


func test_a_held_connection_that_drops_is_forgotten() -> void:
	var host: LobbyRoom = _host(PORT + 2, _campaign())
	host.begin_fight()
	var late: LobbyRoom = _mount("key-late")
	assert_eq(late.net.join("127.0.0.1", PORT + 2), OK)
	assert_true(await _until(func() -> bool: return host.held_peers().size() == 1, 3.0))
	late.net.leave()
	assert_true(await _until(func() -> bool: return host.held_peers().is_empty(), 3.0))
	assert_eq(host.end_fight(false), 0)
	assert_eq(host.state.players.size(), 1)


func test_a_player_who_leaves_gets_their_seat_back_on_return() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT + 3, save)
	var a: LobbyRoom = _mount("key-a")
	a.local_name = "Bo"
	await _join(a, PORT + 3, &"lamplighter")
	assert_eq(a.request_bag(&"wet_pennies"), "")
	assert_true(await _until(func() -> bool: return save.loadout(&"lamplighter").size() == 2, 3.0))
	var loadout: Array[StringName] = save.loadout(&"lamplighter")
	a.net.leave()
	assert_true(await _until(func() -> bool: return host.state.players.size() == 1, 3.0), "the roster drops them")
	var seat: CampaignSave.PlayerSlot = save.slot_for_key("key-a")
	assert_not_null(seat, "the seat stays in the campaign")
	assert_false(seat.present)
	assert_eq(seat.class_id, &"lamplighter")
	assert_eq(save.loadout(&"lamplighter"), loadout, "with its loadout")
	assert_eq(CampaignSave.load_or_new(SAVE_PATH).slot_for_key("key-a").class_id, &"lamplighter", "and the save file has it")

	assert_eq(a.net.join("127.0.0.1", PORT + 3), OK)
	assert_true(await _until(func() -> bool:
		var me: LobbyState.Player = a.local_player()
		return me != null and me.class_id == &"lamplighter" and a.campaign != null, 3.0), "the return restores the class with no pick")
	assert_true(save.slot_for_key("key-a").present)
	assert_eq(save.slots.size(), 2, "no second seat was made")
	assert_eq(a.campaign.loadout(&"lamplighter"), loadout, "the loadout is intact on the client")
	assert_eq(a.local_player().display_name, "Bo")
	var hashes: Array[String] = await _fight(host, [a])
	assert_eq(hashes[0], hashes[1])
	assert_eq(host.net.battle.heroes()[1].hero.class_data.extra_bags[0].id, &"wet_pennies", "the restored player fights with the restored bags")


func test_another_player_cannot_take_the_class_of_a_seat_that_left() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT + 4, save)
	var a: LobbyRoom = _mount("key-a")
	await _join(a, PORT + 4, &"lamplighter")
	a.net.leave()
	assert_true(await _until(func() -> bool: return host.state.players.size() == 1, 3.0))
	var b: LobbyRoom = _mount("key-b")
	assert_eq(b.net.join("127.0.0.1", PORT + 4), OK)
	assert_true(await _until(func() -> bool: return b.state.find(b.local_peer_id()) != null and b.campaign != null, 3.0))
	b.set_local_class(&"lamplighter")
	await get_tree().create_timer(0.3).timeout
	assert_eq(host.state.find(b.local_peer_id()).class_id, &"", "the class is still reserved")
	assert_eq(save.slot_for_key("key-a").class_id, &"lamplighter")


func test_only_the_host_writes_the_save() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT + 5, save)
	var a: LobbyRoom = _mount("key-a")
	await _join(a, PORT + 5, &"lamplighter")
	a.save_path = CLIENT_PATH
	assert_ne(a.persist(), OK, "a client's save is refused")
	assert_eq(a.end_fight(true), 0, "a client cannot end a fight")
	a.campaign.fight_cleared()
	a.persist()
	assert_false(FileAccess.file_exists(CLIENT_PATH), "a client never writes a file")
	assert_eq(host.persist(), OK)
	assert_true(FileAccess.file_exists(SAVE_PATH))


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())


func test_a_fight_end_sends_every_client_the_new_progress() -> void:
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _host(PORT + 6, save)
	var a: LobbyRoom = _mount("key-a")
	await _join(a, PORT + 6, &"lamplighter")
	host.begin_fight()
	host.end_fight(true)
	assert_true(await _until(func() -> bool: return a.campaign.fights_cleared == 1 and a.campaign.node_index == 1, 3.0), "the client's copy moved with the host's")
	assert_eq(a.campaign.to_dict(), save.to_dict())
