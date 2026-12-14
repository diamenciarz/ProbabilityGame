class_name MpE2eHarness
extends Node
## End-to-end multiplayer check over real ENet on 127.0.0.1. One host and N
## clients, each on its own SceneMultiplayer branch in this process, join through
## `LobbyRoom` (host address, then class pick), auto-play a whole Night with
## BotPolicy through `NetSession`, and compare state hashes at every fight end.
## Then everyone disconnects, the host loads the save, and the clients rejoin
## and take back their seats for one more fight. `docs/networking.md`
## (End-to-end check) describes the run.
##
## `run()` returns {ok, failures: Array[String], log: Array[String], fights: int}.

const CLASSES: Array[StringName] = [&"stoker", &"lamplighter", &"kitchen_witch", &"bellringer", &"lockkeeper"]
const NIGHT_PATH: String = "res://data/campaign/night1.tres"
## Ticks the host runs per frame, and frames a fight may take before it is called stuck.
const TICKS_PER_FRAME: int = 3
const MAX_FRAMES: int = 40000

var save_path: String = "user://mp_e2e_save.json"
var failures: Array[String] = []
var log_lines: Array[String] = []

var _roots: Array[Node] = []
var _rooms: Array[LobbyRoom] = []
var _bots: Array[BotPolicy] = []
var _rules: RulesData
var _fights: int = 0


func run(client_count: int, port: int = 36500) -> Dictionary:
	_rules = load(FightRunner.RULES_PATH) as RulesData
	_remove_save()
	var save: CampaignSave = CampaignSave.new()
	save.rng_seed = 4242
	var keys: Array[String] = []
	for i: int in client_count:
		keys.append("mp-e2e-key-%d" % i)

	# 1. Lobby: the host opens, each client joins by address and picks a class.
	if not await _open_party(save, keys, port):
		return _result()

	# 2. A whole Night, node by node. Client 0 drops in the middle of the second fight.
	var content: NightContent = NightContent.load_night(NIGHT_PATH)
	var nodes: int = content.night.map.nodes.size()
	var rejoin: int = -1
	var hp: RunHp = RunHp.new()
	var won_all: bool = true
	for node: int in nodes:
		var drop: int = 0 if node == 1 else -1
		var won: bool = await _play_fight(node, drop, hp)
		var admitted: int = _rooms[0].end_fight(won)
		if admitted != 0:
			_fail("a fight ended with %d held connections but nobody tried to join" % admitted)
		if drop >= 0:
			rejoin = drop
		if won:
			save.set_position(1, node + 1, node + 1)
		_rooms[0].publish_campaign()
		if rejoin >= 0:
			if not await _rejoin(rejoin, port, keys, save):
				return _result()
			rejoin = -1
		if not won:
			won_all = false
			break
	save.finish_night(1, won_all, 0)
	_rooms[0].persist()
	_rooms[0].publish_campaign()
	_log("night over: %s, %d fights" % ["won" if won_all else "lost", _fights])

	# 3. The host wrote the save. Everyone disconnects, the host loads it, the clients
	# rejoin and take their seats back, and the next fight starts with matching hashes.
	var written: CampaignSave = CampaignSave.load_or_new(save_path)
	if written.status != CampaignSave.Status.LOADED:
		_fail("the host's save file did not load back")
		return _result()
	if not written.same_as(save):
		_fail("the save on disk differs from the host's campaign")
	var classes_before: Dictionary = {}
	for slot: CampaignSave.PlayerSlot in written.slots:
		classes_before[slot.key] = slot.class_id
	_teardown()
	await get_tree().process_frame
	var reloaded: CampaignSave = CampaignSave.load_or_new(save_path)
	var host: LobbyRoom = _mount()
	host.local_name = "Host"
	host.save_path = save_path
	if host.net.host(port + 1) != OK:
		_fail("the host could not reopen its port")
		return _result()
	host.open_as_host()
	host.set_campaign(reloaded)
	_rooms.append(host)
	for i: int in client_count:
		var room: LobbyRoom = _mount(keys[i])
		room.local_name = "Client %d" % i
		_rooms.append(room)
		if room.net.join("127.0.0.1", port + 1) != OK:
			_fail("client %d could not rejoin" % i)
			return _result()
		var want: StringName = classes_before.get(keys[i], &"")
		var ok: bool = await _until(func() -> bool:
			var me: LobbyState.Player = room.local_player()
			return me != null and me.class_id == want and room.campaign != null, 5.0)
		if not ok:
			_fail("client %d did not get its class back after the host loaded the save" % i)
			return _result()
	if reloaded.present_count() != client_count + 1:
		_fail("%d seats present after the rejoin, wanted %d" % [reloaded.present_count(), client_count + 1])
	_bots.clear()
	for r: LobbyRoom in _rooms:
		_bots.append(BotPolicy.new(_rules, "batch"))
	var node_after: int = reloaded.node_index if reloaded.nights.entry(reloaded.night_number()) != null and reloaded.nights.entry(reloaded.night_number()).has_content() else -1
	var won_again: bool = await _play_fight(node_after, -1, RunHp.new())
	_rooms[0].end_fight(won_again)
	_log("fight after the reload: %s" % ("won" if won_again else "ended"))
	_teardown()
	_remove_save()
	return _result()


func _result() -> Dictionary:
	if _roots.size() > 0:
		_teardown()
	return {"ok": failures.is_empty(), "failures": failures, "log": log_lines, "fights": _fights}


func _fail(why: String) -> void:
	failures.append(why)
	printerr("mp_e2e FAIL: " + why)


func _log(line: String) -> void:
	log_lines.append(line)
	print("mp_e2e: " + line)


func _remove_save() -> void:
	for p: String in [save_path, save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _mount(key: String = "") -> LobbyRoom:
	var root: Node = Node.new()
	root.name = "NetRoot"
	add_child(root)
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


func _teardown() -> void:
	for room: LobbyRoom in _rooms:
		if is_instance_valid(room) and room.net != null:
			room.net.leave()
	for root: Node in _roots:
		if is_instance_valid(root):
			root.queue_free()
	_roots.clear()
	_rooms.clear()


func _open_party(save: CampaignSave, keys: Array[String], port: int) -> bool:
	var host: LobbyRoom = _mount()
	host.local_name = "Host"
	host.save_path = save_path
	if host.net.host(port) != OK:
		_fail("the host could not open port %d" % port)
		return false
	host.open_as_host()
	host.set_campaign(save)
	host.set_local_class(CLASSES[0])
	_rooms.append(host)
	for i: int in keys.size():
		var room: LobbyRoom = _mount(keys[i])
		room.local_name = "Client %d" % i
		_rooms.append(room)
		if room.net.join("127.0.0.1", port) != OK:
			_fail("client %d could not start joining" % i)
			return false
		var in_roster: bool = await _until(func() -> bool:
			return room.campaign != null and room.state.find(room.local_peer_id()) != null, 5.0)
		if not in_roster:
			_fail("client %d never got the roster and the campaign" % i)
			return false
		room.set_local_class(CLASSES[(i + 1) % CLASSES.size()])
		var picked: bool = await _until(func() -> bool:
			var me: LobbyState.Player = room.local_player()
			return me != null and me.class_id == CLASSES[(i + 1) % CLASSES.size()], 5.0)
		if not picked:
			_fail("client %d's class pick never came back" % i)
			return false
	for r: LobbyRoom in _rooms:
		_bots.append(BotPolicy.new(_rules, "batch"))
	_log("%d peers in the lobby" % _rooms.size())
	return true


## Plays one fight on every peer. `drop` is the index (into the clients) of a client
## that disconnects part-way through, or -1. Returns true on a win.
func _play_fight(node: int, drop: int, hp: RunHp) -> bool:
	var host: LobbyRoom = _rooms[0]
	var campaign: CampaignSave = host.campaign
	var want: Dictionary = campaign.to_dict()
	for i: int in range(1, _rooms.size()):
		var room: LobbyRoom = _rooms[i]
		var synced: bool = await _until(func() -> bool: return room.campaign != null and room.campaign.to_dict() == want, 5.0)
		if not synced:
			_fail("fight %d: client %d does not hold the host's campaign" % [_fights + 1, i - 1])
	var ids: Array[int] = []
	var classes: Array[StringName] = []
	for row: LobbyState.Player in host.state.players:
		ids.append(row.peer_id)
		classes.append(row.class_id)
	var starts: Array[int] = []
	for p: int in ids.size():
		starts.append(hp.start_hp(p))
	host.begin_fight()
	host.net.send_setup(ids, classes, campaign.fight_seed(), node, starts)
	var live: Array[LobbyRoom] = [host]
	for i: int in range(1, _rooms.size()):
		var room: LobbyRoom = _rooms[i]
		var built: bool = await _until(func() -> bool: return room.net.battle != null and room.net.battle.tick == 0 and room.net.battle.heroes().size() == ids.size(), 5.0)
		if not built:
			_fail("fight %d: client %d never built the fight" % [_fights + 1, i - 1])
		else:
			live.append(room)
	var order: Dictionary[LobbyRoom, int] = {}
	for room: LobbyRoom in _rooms:
		_bots[_rooms.find(room)] = BotPolicy.new(_rules, "batch")
		order[room] = _rooms.find(room)
	var dropped: LobbyRoom = null
	var frames: int = 0
	var battle: Battle = host.net.battle
	while not battle.ended and frames < MAX_FRAMES:
		frames += 1
		for room: LobbyRoom in live:
			_drive(room, _bots[order[room]])
		for k: int in TICKS_PER_FRAME:
			host.net.pump_tick()
		if drop >= 0 and dropped == null and battle.tick > 240:
			dropped = _rooms[drop + 1]
			dropped.net.leave()
			live.erase(dropped)
			_log("client %d dropped at tick %d" % [drop, battle.tick])
		await get_tree().process_frame
	if not battle.ended:
		_fail("fight %d stuck at tick %d" % [_fights + 1, battle.tick])
		return false
	_fights += 1
	var host_hash: String = BattleStateHash.of(battle)
	for room: LobbyRoom in live:
		if room == host:
			continue
		var caught: bool = await _until(func() -> bool: return room.net.battle.ended and room.net.battle.tick == battle.tick, 5.0)
		if not caught:
			_fail("fight %d: a client stopped at tick %d of %d" % [_fights, room.net.battle.tick, battle.tick])
			continue
		if BattleStateHash.of(room.net.battle) != host_hash:
			_fail("fight %d: a client's final state hash differs from the host's" % _fights)
		if room.net.desync_count > 0:
			_fail("fight %d: a client reported %d desyncs" % [_fights, room.net.desync_count])
	var result: Dictionary = battle.result()
	var won: bool = bool(result["win"])
	if won:
		hp.after_fight(result["heroes"], _rules)
	_log("fight %d (node %d, %d heroes): %s at tick %d" % [_fights, node, battle.heroes().size(), String(result["outcome"]), battle.tick])
	return won


## This peer's bot plays this peer's own hero only.
func _drive(room: LobbyRoom, bot: BotPolicy) -> void:
	var net: NetSession = room.net
	if net.battle == null or net.battle.ended or net.my_player_id < 0:
		return
	for cmd: BattleCommand in bot.decide(net.battle):
		var hero: Unit = net.battle.unit(cmd.actor_id)
		if hero != null and hero.hero != null and hero.hero.player_id == net.my_player_id:
			net.submit(cmd)


## A client that dropped comes back between fights and must get its own seat.
func _rejoin(index: int, port: int, keys: Array[String], save: CampaignSave) -> bool:
	var room: LobbyRoom = _rooms[index + 1]
	var seat: CampaignSave.PlayerSlot = save.slot_for_key(keys[index])
	if seat == null or seat.present or seat.class_id == &"":
		_fail("the dropped client's seat is not kept (present=%s)" % [seat.present if seat != null else "none"])
		return false
	var class_id: StringName = seat.class_id
	var seats: int = save.slots.size()
	if room.net.join("127.0.0.1", port) != OK:
		_fail("the dropped client could not rejoin")
		return false
	var back: bool = await _until(func() -> bool:
		var me: LobbyState.Player = room.local_player()
		return me != null and me.class_id == class_id and room.campaign != null and save.slot_for_key(keys[index]).present, 5.0)
	if not back:
		_fail("the dropped client did not get its seat and class back")
		return false
	if save.slots.size() != seats:
		_fail("the rejoin made a second seat")
	_log("client %d took its seat back as %s" % [index, class_id])
	return true


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
