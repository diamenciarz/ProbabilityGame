extends GutTest
## Two ENet peers on localhost play a short scripted fight and match hashes.

const PORT_BASE: int = 35120

var _port: int = PORT_BASE
var _sessions: Array[NetSession] = []


func after_each() -> void:
	for s: NetSession in _sessions:
		if is_instance_valid(s):
			s.leave()
	_sessions.clear()


func test_two_peers_scripted_fight_hashes_match() -> void:
	var port: int = _take_port()
	var host_battle: Battle = _battle()
	var client_battle: Battle = _battle()
	assert_eq(BattleStateHash.of(host_battle), BattleStateHash.of(client_battle), "same setup before play")
	var host: NetSession = _mount()
	var client: NetSession = _mount()
	host.set_battle(host_battle)
	client.set_battle(client_battle)
	assert_eq(host.host(port), OK)
	assert_eq(client.join("127.0.0.1", port), OK)
	assert_true(await _until_seconds(func() -> bool: return client.joined and host.clients_connected >= 1, 3.0), "connected")
	var hero_id: int = host_battle.heroes()[0].id
	var monster_id: int = host_battle.monsters()[0].id
	assert_eq(client_battle.monsters()[0].id, monster_id)
	host.submit(BattleCommand.roll(0, hero_id, &"class_dice"))
	client.submit(BattleCommand.play(0, hero_id, &"strike", monster_id))
	client.submit(BattleCommand.step_to(0, hero_id, Vector2i(-1, 0)))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 3, 3.0), "commands queued on the host")
	assert_eq(host_battle.tick, 0, "host has not stepped yet")
	for _n: int in NetSession.HASH_EVERY_TICKS:
		host.pump_tick()
	assert_eq(host.ticks_stepped, NetSession.HASH_EVERY_TICKS)
	assert_false(host.last_hash.is_empty())
	assert_true(await _until_seconds(func() -> bool: return client.ticks_stepped >= NetSession.HASH_EVERY_TICKS, 3.0), "client replayed every tick")
	assert_eq(client.desync_count, 0)
	assert_gt(client.hash_ok_count, 0)
	assert_eq(client.last_hash, host.last_hash)
	assert_eq(client.last_hash, BattleStateHash.of(host_battle))
	assert_eq(BattleStateHash.of(client_battle), BattleStateHash.of(host_battle))
	assert_eq(client_battle.tick, host_battle.tick)
	assert_lt(host_battle.monsters()[0].hp, 10)
	assert_eq(client_battle.monsters()[0].hp, host_battle.monsters()[0].hp)
	assert_eq(client_battle.heroes()[0].hex, host_battle.heroes()[0].hex)
	assert_eq(client_battle.heroes()[0].hex, Vector2i(-1, 0))


func test_sixth_client_is_refused() -> void:
	var port: int = _take_port()
	var host: NetSession = _mount()
	assert_eq(host.host(port), OK)
	var clients: Array[NetSession] = []
	for i: int in NetSession.MAX_CLIENTS:
		var client: NetSession = _mount()
		assert_eq(client.join("127.0.0.1", port), OK, "client %d" % i)
		clients.append(client)
	assert_true(await _until_seconds(func() -> bool: return host.clients_connected >= NetSession.MAX_CLIENTS, 3.0), "five clients")
	assert_eq(host.peer_count(), NetSession.MAX_PEERS)
	var extra: NetSession = _mount()
	assert_eq(extra.join("127.0.0.1", port), OK)
	# The five clients above were admitted within a few frames. ENet drops a
	# further connect when the host is full; the client timer is much longer
	# than this wait, so "not joined" is the refusal.
	await _until_seconds(func() -> bool: return extra.joined or extra.did_fail, 1.0)
	assert_false(extra.joined, "sixth client is not admitted")
	assert_eq(host.clients_connected, NetSession.MAX_CLIENTS)
	assert_eq(host.peer_count(), NetSession.MAX_PEERS)


func test_bound_peer_cannot_command_another_hero() -> void:
	var port: int = _take_port()
	var host_battle: Battle = _two_hero_battle()
	var client_battle: Battle = _two_hero_battle()
	var solo: Battle = _two_hero_battle()
	assert_eq(host_battle.heroes()[0].id, 1)
	assert_eq(host_battle.heroes()[1].id, 2)
	var monster_id: int = host_battle.monsters()[0].id
	assert_eq(client_battle.monsters()[0].id, monster_id)
	var host: NetSession = _mount()
	var client: NetSession = _mount()
	host.set_battle(host_battle)
	client.set_battle(client_battle)
	assert_eq(host.host(port), OK)
	assert_eq(client.join("127.0.0.1", port), OK)
	assert_true(await _until_seconds(func() -> bool: return client.joined and host.clients_connected >= 1, 3.0), "connected")
	var client_id: int = client.multiplayer.get_unique_id()
	var binding: Dictionary[int, int] = {}
	binding[1] = 1
	binding[client_id] = 2
	host.bind_heroes(binding)
	client.bind_heroes(binding)
	client.submit(BattleCommand.play(0, 1, &"strike", monster_id))
	assert_true(await _until_seconds(func() -> bool: return host.rejected_foreign >= 1, 3.0), "foreign play is dropped")
	assert_eq(host.queued_count(), 0, "a foreign command is not queued")
	client.submit(BattleCommand.play(0, 2, &"strike", monster_id))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 1, 3.0), "own hero is queued")
	host.submit(BattleCommand.step_to(0, 2, Vector2i(-1, 0)))
	assert_eq(host.rejected_foreign, 2, "the host cannot command the other hero")
	assert_eq(host.queued_count(), 1)
	host.submit(BattleCommand.roll(0, 1, &"class_dice"))
	assert_eq(host.queued_count(), 2)
	host.pump_tick()
	assert_true(await _until_seconds(func() -> bool: return client.ticks_stepped >= 1, 3.0), "client applied the tick")
	var roll: BattleCommand = BattleCommand.roll(0, 1, &"class_dice")
	var play: BattleCommand = BattleCommand.play(0, 2, &"strike", monster_id)
	solo.submit(roll)
	solo.submit(play)
	solo.step()
	assert_eq(BattleStateHash.of(client_battle), BattleStateHash.of(host_battle))
	assert_eq(BattleStateHash.of(host_battle), BattleStateHash.of(solo), "rejected commands never reached the sim")
	assert_eq(client.desync_count, 0)


func test_pause_is_not_an_owned_hero_command() -> void:
	var port: int = _take_port()
	var host: NetSession = _mount()
	var client: NetSession = _mount()
	host.set_battle(_battle())
	client.set_battle(_battle())
	assert_eq(host.host(port), OK)
	assert_eq(client.join("127.0.0.1", port), OK)
	assert_true(await _until_seconds(func() -> bool: return client.joined and host.clients_connected >= 1, 3.0), "connected")
	var binding: Dictionary[int, int] = {}
	binding[1] = 1
	binding[client.multiplayer.get_unique_id()] = 2
	host.bind_heroes(binding)
	client.submit(BattleCommand.pause_by(9))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 1, 3.0), "pause is still queued")
	assert_eq(host.rejected_foreign, 0)


func _two_hero_battle() -> Battle:
	var hero_a: ClassData = BattleFixture.hero_class([BattleFixture.strike(&"strike", 3, 1.0, 3)], [], 1)
	var hero_b: ClassData = BattleFixture.hero_class([BattleFixture.strike(&"strike", 3, 1.0, 3)], [], 1)
	var battle: Battle = BattleFixture.make([hero_a, hero_b], 42)
	battle.spawn_monster(BattleFixture.enemy(10, BattleFixture.intent([Vector2i(-1, 0)], 1)), Vector2i(2, 0))
	return battle


func _battle() -> Battle:
	var hero: ClassData = BattleFixture.hero_class([BattleFixture.strike(&"strike", 3, 1.0, 3)], [], 1)
	var battle: Battle = BattleFixture.make([hero], 42)
	battle.spawn_monster(BattleFixture.enemy(10, BattleFixture.intent([Vector2i(-1, 0)], 1)), Vector2i(2, 0))
	return battle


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


func _take_port() -> int:
	_port += 1
	return _port


func _until_seconds(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return false
