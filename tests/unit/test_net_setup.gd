extends GutTest
## Step 2 of multiplayer: the host sends the setup and seed, each peer owns
## its hero, and the host refuses commands for a hero the sender does not own.

const PORT: int = 36260
const CLASSES: Array[StringName] = [&"stoker", &"lamplighter"]

var _sessions: Array[NetSession] = []


func after_each() -> void:
	for s: NetSession in _sessions:
		if is_instance_valid(s):
			s.leave()
	_sessions.clear()


func test_client_builds_the_same_initial_state_as_the_host() -> void:
	var pair: Array[NetSession] = await _connected(PORT)
	var host: NetSession = pair[0]
	var client: NetSession = pair[1]
	var got: Array[int] = []
	client.setup_received.connect(func(player_id: int, rng_seed: int) -> void:
		got.append(player_id)
		got.append(rng_seed))
	host.send_setup(_ids(host, client), CLASSES, 777)
	assert_true(await _until(func() -> bool: return client.battle != null, 3.0), "client got the setup")
	assert_eq(got, [1, 777], "client owns hero 1 and got the seed")
	assert_eq(host.my_player_id, 0)
	assert_eq(client.battle.setup.rng_seed, 777)
	assert_eq(client.battle.heroes().size(), 2)
	assert_eq(BattleStateHash.of(client.battle), BattleStateHash.of(host.battle))
	assert_ne(BattleStateHash.of(NetFightSetup.build(CLASSES, 778)), BattleStateHash.of(host.battle), "another seed hashes differently")


func test_command_for_a_hero_the_sender_does_not_own_is_rejected() -> void:
	var pair: Array[NetSession] = await _connected(PORT + 1)
	var host: NetSession = pair[0]
	var client: NetSession = pair[1]
	host.send_setup(_ids(host, client), CLASSES, 5)
	assert_true(await _until(func() -> bool: return client.battle != null, 3.0))
	var host_hero: int = host.battle.heroes()[0].id
	var client_hero: int = host.battle.heroes()[1].id
	var before: String = BattleStateHash.of(host.battle)
	client.submit(BattleCommand.step_to(0, host_hero, Vector2i.ZERO))
	assert_true(await _until(func() -> bool: return host.rejected_commands == 1, 3.0), "host counts the refusal")
	assert_eq(host.queued_count(), 0, "nothing was queued")
	assert_eq(BattleStateHash.of(host.battle), before, "no state changed")
	host.pump_tick()
	assert_eq(host.battle.events.filter(func(e: BattleEvent) -> bool: return e.type == BattleEvent.Type.COMMAND_REJECTED).size(), 0)
	client.submit(BattleCommand.step_to(0, client_hero, Vector2i.ZERO))
	assert_true(await _until(func() -> bool: return host.queued_count() == 1, 3.0), "the owner's own hero is accepted")
	assert_eq(host.rejected_commands, 1)
	var pause: BattleCommand = BattleCommand.new()
	pause.type = BattleCommand.Type.PAUSE
	pause.player_id = 0
	client.submit(pause)
	assert_true(await _until(func() -> bool: return host.rejected_commands == 2, 3.0), "a pause in another player's name is refused")


func test_without_a_setup_the_host_checks_nothing() -> void:
	var host: NetSession = _mount()
	host.set_battle(NetFightSetup.build(CLASSES, 1))
	assert_eq(host.host(PORT + 2), OK)
	host.submit(BattleCommand.step_to(0, host.battle.heroes()[1].id, Vector2i.ZERO))
	assert_eq(host.queued_count(), 1)
	assert_eq(host.rejected_commands, 0)


func _ids(host: NetSession, client: NetSession) -> Array[int]:
	var ids: Array[int] = [1]
	ids.append(client.multiplayer.get_unique_id())
	return ids


func _connected(port: int) -> Array[NetSession]:
	var host: NetSession = _mount()
	var client: NetSession = _mount()
	assert_eq(host.host(port), OK)
	assert_eq(client.join("127.0.0.1", port), OK)
	assert_true(await _until(func() -> bool: return client.joined and host.clients_connected >= 1, 3.0), "connected")
	var pair: Array[NetSession] = [host, client]
	return pair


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


func test_a_night_node_and_carried_hp_reach_every_peer() -> void:
	var pair: Array[NetSession] = await _connected(PORT + 10)
	var host: NetSession = pair[0]
	var client: NetSession = pair[1]
	var save: CampaignSave = CampaignSave.new()
	host.campaign = save
	client.campaign = CampaignSave.from_dict(save.to_dict())
	host.send_setup(_ids(host, client), CLASSES, 31, 1, [-1, 7])
	assert_true(await _until(func() -> bool: return client.battle != null, 3.0))
	assert_ne(host.battle.setup.encounter.id, &"standard", "the node's own encounter, not the standard one")
	assert_eq(client.battle.setup.encounter.id, host.battle.setup.encounter.id)
	assert_eq(host.battle.heroes()[1].hp, 7, "carried HP starts the hero")
	assert_eq(BattleStateHash.of(client.battle), BattleStateHash.of(host.battle), "both peers built the same node fight")
	assert_ne(BattleStateHash.of(NetFightSetup.build(CLASSES, 31, save, 0, [-1, 7])), BattleStateHash.of(host.battle), "another node is another fight")


func test_commands_left_over_from_one_fight_do_not_start_the_next() -> void:
	var pair: Array[NetSession] = await _connected(PORT + 11)
	var host: NetSession = pair[0]
	var client: NetSession = pair[1]
	host.send_setup(_ids(host, client), CLASSES, 5)
	assert_true(await _until(func() -> bool: return client.battle != null, 3.0))
	host.submit(BattleCommand.step_to(0, host.battle.heroes()[0].id, Vector2i.ZERO))
	assert_eq(host.queued_count(), 1)
	host.send_setup(_ids(host, client), CLASSES, 6)
	assert_eq(host.queued_count(), 0, "a new setup drops the queue of the fight before")
