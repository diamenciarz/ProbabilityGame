class_name NetSession
extends Node
## Host-authoritative ENet session for one fight.
##
## Clients send BattleCommands. The host submits them on its sim tick, in
## sender order, and broadcasts those commands plus a periodic state hash.
## Each peer runs a Battle from the same setup. Clients step only when the
## host's broadcast arrives. Once heroes are bound, a command for a hero the
## sender does not own is dropped and not broadcast. Pause and resume are
## not hero commands. The node path must match on every peer.

signal peer_joined(id: int)
signal peer_left(id: int)
signal connected
signal connect_failed
signal host_lost
signal desynced(tick_stamp: int, local_hash: String, host_hash: String)

## Host plus clients.
const MAX_PEERS: int = 6
const MAX_CLIENTS: int = 5
## Same value as the network setting default_port.
const DEFAULT_PORT: int = 24600


## LAN address shown on the host screen, or 127.0.0.1 when this machine has none.
static func lan_address() -> String:
	for a: String in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "127.0.0.1"
## One hash a second at the 30 Hz sim rate, and also when the fight ends.
const HASH_EVERY_TICKS: int = 30
## Matches FightSession: at most this many ticks from one frame.
const MAX_TICKS_PER_FRAME: int = 8

enum Role { OFFLINE, HOST, CLIENT }

var battle: Battle
var role: Role = Role.OFFLINE
var listen_port: int = 0
var running: bool = false
var joined: bool = false
var did_fail: bool = false
var last_hash: String = ""
var last_hash_tick: int = -1
var desync_count: int = 0
var hash_ok_count: int = 0
var ticks_stepped: int = 0
var dropped_wires: int = 0
var clients_connected: int = 0
## Peer id to the hero unit id that peer may command. Empty until a setup is bound.
var hero_by_peer: Dictionary[int, int] = {}
## True after bind_heroes. An empty map still rejects hero commands.
var heroes_bound: bool = false
## Hero commands dropped because the sender does not own that hero.
var rejected_foreign: int = 0

var _peer_ids: Array[int] = []
var _seqs: Array[int] = []
var _cmds: Array[Dictionary] = []
var _send_seq: int = 0
var _accum: float = 0.0
var _signals_ready: bool = false
## Open ENet peer, so leave() can release the port after the node exits the tree.
var _peer: ENetMultiplayerPeer


func set_battle(next: Battle) -> void:
	battle = next


## Starts the host's real-time sim loop. Tests call pump_tick() instead.
func start() -> void:
	running = true
	_accum = 0.0


func host(port: int = DEFAULT_PORT) -> Error:
	if not is_inside_tree():
		push_error("NetSession must be in the tree")
		return ERR_UNCONFIGURED
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		push_error("Cannot host: %s" % error_string(err))
		return err
	did_fail = false
	clients_connected = 0
	_peer = peer
	_bind_signals()
	multiplayer.multiplayer_peer = peer
	listen_port = port
	role = Role.HOST
	print("hosting ", port)
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	if not is_inside_tree():
		push_error("NetSession must be in the tree")
		return ERR_UNCONFIGURED
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err != OK:
		push_error("Cannot join: %s" % error_string(err))
		return err
	did_fail = false
	joined = false
	_peer = peer
	_bind_signals()
	multiplayer.multiplayer_peer = peer
	listen_port = port
	role = Role.CLIENT
	return OK


func leave() -> void:
	running = false
	role = Role.OFFLINE
	joined = false
	clear_hero_bindings()
	var peer: ENetMultiplayerPeer = _peer
	_peer = null
	if is_inside_tree() and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	elif peer != null:
		peer.close()


func _exit_tree() -> void:
	leave()


## Records which hero each peer may command. Call this when the setup arrives.
func bind_heroes(mapping: Dictionary[int, int]) -> void:
	var next: Dictionary[int, int] = {}
	for peer_id: int in mapping:
		next[peer_id] = mapping[peer_id]
	hero_by_peer = next
	heroes_bound = true


func clear_hero_bindings() -> void:
	hero_by_peer.clear()
	heroes_bound = false
	rejected_foreign = 0


## Hero unit id for that peer, or -1 when it has none.
func hero_for_peer(peer_id: int) -> int:
	if not hero_by_peer.has(peer_id):
		return -1
	return hero_by_peer[peer_id]


## Host queues locally. A client sends the command to the host.
## A hero command is dropped when this peer does not own that hero.
func submit(cmd: BattleCommand) -> void:
	var packed: Dictionary = BattleCommandWire.pack(cmd)
	if role == Role.HOST:
		if not _sender_owns(1, packed):
			return
		_enqueue(1, packed, -1)
		return
	if role != Role.CLIENT:
		return
	_send_seq += 1
	submit_command.rpc_id(1, _send_seq, packed)


func queued_count() -> int:
	return _cmds.size()


## Connected peers including this one when hosting or joined.
func peer_count() -> int:
	if not is_inside_tree() or multiplayer.multiplayer_peer == null:
		return 0
	var others: int = multiplayer.get_peers().size()
	if role == Role.OFFLINE:
		return 0
	return others + 1


## One host sim tick: submit the queue, step, broadcast.
func pump_tick() -> void:
	if role != Role.HOST or battle == null or battle.ended:
		return
	var order: Array[int] = []
	for i: int in _cmds.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		if _peer_ids[a] == _peer_ids[b]:
			return _seqs[a] < _seqs[b]
		return _peer_ids[a] < _peer_ids[b])
	var stamp: int = battle.tick
	var wires: Array = []
	for i: int in order:
		var cmd: BattleCommand = BattleCommandWire.unpack(_cmds[i])
		if cmd == null:
			dropped_wires += 1
			continue
		cmd.tick = stamp
		battle.submit(cmd)
		wires.append(BattleCommandWire.pack(cmd))
	_peer_ids.clear()
	_seqs.clear()
	_cmds.clear()
	battle.step()
	ticks_stepped += 1
	var state_hash: String = ""
	if ticks_stepped % HASH_EVERY_TICKS == 0 or battle.ended:
		state_hash = BattleStateHash.of(battle)
		last_hash = state_hash
		last_hash_tick = battle.tick
	_broadcast(stamp, wires, state_hash)


func _process(delta: float) -> void:
	if not running or role != Role.HOST or battle == null or battle.ended:
		return
	var rate: int = battle.clock.tick_rate
	if rate <= 0:
		return
	_accum += delta
	var step_s: float = 1.0 / float(rate)
	var guard: int = 0
	while _accum >= step_s and guard < MAX_TICKS_PER_FRAME and not battle.ended:
		_accum -= step_s
		pump_tick()
		guard += 1


@rpc("any_peer", "reliable")
func submit_command(seq: int, packed: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	if not _sender_owns(sender, packed):
		return
	_enqueue(sender, packed, seq)


@rpc("any_peer", "call_remote", "reliable")
func apply_tick(stamp: int, wires: Array, state_hash: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if role != Role.CLIENT or battle == null or battle.ended:
		return
	for item: Variant in wires:
		var cmd: BattleCommand = BattleCommandWire.unpack(item as Dictionary)
		if cmd == null:
			dropped_wires += 1
			continue
		cmd.tick = stamp
		battle.submit(cmd)
	battle.step()
	ticks_stepped += 1
	if state_hash == "":
		return
	var local_hash: String = BattleStateHash.of(battle)
	last_hash = local_hash
	last_hash_tick = battle.tick
	if local_hash == state_hash:
		hash_ok_count += 1
	else:
		desync_count += 1
		desynced.emit(stamp, local_hash, state_hash)


## Pause and resume are not hero commands. Until a setup is bound, every
## hero command is still accepted, so a fight with no lobby keeps working.
func _sender_owns(sender: int, packed: Dictionary) -> bool:
	if not heroes_bound:
		return true
	var cmd: BattleCommand = BattleCommandWire.unpack(packed)
	if cmd == null:
		return true
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		return true
	if hero_by_peer.has(sender) and hero_by_peer[sender] == cmd.actor_id:
		return true
	rejected_foreign += 1
	return false


func _enqueue(peer_id: int, packed: Dictionary, seq: int) -> void:
	var n: int = seq
	if n < 0:
		_send_seq += 1
		n = _send_seq
	_peer_ids.append(peer_id)
	_seqs.append(n)
	_cmds.append(packed)


func _broadcast(stamp: int, wires: Array, state_hash: String) -> void:
	if role != Role.HOST or multiplayer.multiplayer_peer == null:
		return
	if multiplayer.get_peers().is_empty():
		return
	apply_tick.rpc(stamp, wires, state_hash)


func _bind_signals() -> void:
	if _signals_ready:
		return
	_signals_ready = true
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _on_peer_connected(id: int) -> void:
	print("peer_connected ", id)
	clients_connected += 1
	peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	print("peer_disconnected ", id)
	clients_connected = maxi(clients_connected - 1, 0)
	peer_left.emit(id)


func _on_connected() -> void:
	print("connected_to_server")
	joined = true
	connected.emit()


func _on_connection_failed() -> void:
	print("connection_failed")
	did_fail = true
	connect_failed.emit()


func _on_server_disconnected() -> void:
	print("server_disconnected")
	joined = false
	host_lost.emit()
