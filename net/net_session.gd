class_name NetSession
extends Node
## Host-authoritative ENet session for one fight.
##
## Only the host simulates. Clients send BattleCommands; the host submits them
## on its sim tick, in sender order, steps its Battle and broadcasts what the
## tick changed (`StateReplica`) plus a periodic state hash. A client applies
## that to its copy of the Battle and never steps it. The node path must match
## on every peer.

signal peer_joined(id: int)
signal peer_left(id: int)
signal connected
signal connect_failed
signal host_lost
signal desynced(tick_stamp: int, local_hash: String, host_hash: String)
## A client got the host's fight setup and built its Battle. `player_id` is
## the hero this peer owns.
signal setup_received(player_id: int, rng_seed: int)
## A client applied one tick of the host's state.
signal state_applied(tick_stamp: int)

## Host plus clients.
const MAX_PEERS: int = 6
const MAX_CLIENTS: int = 5
## Same value as the network setting default_port.
const DEFAULT_PORT: int = 24600


## Empty when `address` can be passed to ENet, else a reason for the join screen.
## Accepts IPv4, IPv6 and a hostname. A dotted string that is not a valid IPv4
## address is refused so a typo does not sit until the join timeout.
static func address_problem(address: String) -> String:
	var host: String = address.strip_edges()
	if host == "":
		return "Enter an IP address and a port from 1 to 65535."
	if host.is_valid_ip_address():
		return ""
	if host.count(".") == 3 and host.replace(".", "").is_valid_int():
		return "That is not a valid IP address."
	for i: int in host.length():
		var c: String = host[i]
		var ok: bool = (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "." or c == "-"
		if not ok:
			return "That is not a valid IP address or host name."
	if host.begins_with("-") or host.ends_with("-") or host.begins_with(".") or host.ends_with("."):
		return "That is not a valid IP address or host name."
	return ""


## LAN address shown on the host screen, or 127.0.0.1 when this machine has none.
static func lan_address() -> String:
	for a: String in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			return a
	return "127.0.0.1"
## One hash a second at the 30 Hz sim rate, and also when the fight ends.
const HASH_EVERY_TICKS: int = 30
enum Role { OFFLINE, HOST, CLIENT }

var battle: Battle
var role: Role = Role.OFFLINE
var listen_port: int = 0
var joined: bool = false
var did_fail: bool = false
var last_hash: String = ""
var last_hash_tick: int = -1
var desync_count: int = 0
var hash_ok_count: int = 0
## Host: ticks stepped. Client: ticks of host state applied.
var ticks_stepped: int = 0
var dropped_wires: int = 0
var clients_connected: int = 0
## Commands the host refused because the sender does not own the hero.
var rejected_commands: int = 0
## Hero (player id) each peer owns. Empty until a setup is sent or received,
## and then the host does not check ownership (solo, and tests that skip it).
var owners: Dictionary[int, int] = {}
## The hero this peer owns, or -1 before a setup.
var my_player_id: int = -1
## The campaign the heroes' bags come from, or null for a plain fight. The
## host's is authoritative; a client's is the copy `LobbyRoom` synced.
var campaign: CampaignSave
## Peers that owned a hero in this fight and have disconnected. Their heroes
## stay in the fight and take no actions.
var dropped_peers: Array[int] = []

var _peer_ids: Array[int] = []
var _seqs: Array[int] = []
var _cmds: Array[Dictionary] = []
var _send_seq: int = 0
var _replica: StateReplica
var _signals_ready: bool = false
## Open ENet peer, so leave() can release the port after the node exits the tree.
var _peer: ENetMultiplayerPeer


## Gives this peer its Battle without a setup (tests). The host replicates
## it, a client takes the host's state into it.
func set_battle(next: Battle) -> void:
	battle = next
	_replica = null


## Host: builds the Battle from the roster and sends the setup to every
## client. Peer i in `peer_ids` owns hero i. The host's peer id is 1.
## `node` and `start_hp` pick a Night's fight node and carry HP into it
## (`NetFightSetup.build`); every client reads them from this same call.
## `night` picks the Night the node is on (0 or less: the campaign's current
## one), `fathom` the difficulty and `modifier_ids` the fight's modifiers.
func send_setup(peer_ids: Array[int], class_ids: Array[StringName], rng_seed: int, node: int = -1, start_hp: Array = [], night: int = -1, fathom: int = 0, modifier_ids: Array = [], encounter_pack: Dictionary = {}) -> void:
	if role != Role.HOST or peer_ids.size() != class_ids.size():
		return
	var next: Battle = NetFightSetup.build(class_ids, rng_seed, campaign, node, start_hp, night, fathom, modifier_ids, encounter_pack)
	if next == null:
		return
	_bind_owners(peer_ids)
	_clear_queue()
	my_player_id = owners.get(1, -1)
	battle = next
	_replica = StateReplica.host(battle)
	ticks_stepped = 0
	dropped_peers.clear()
	if not is_inside_tree() or multiplayer.get_peers().is_empty():
		return
	var ids: Array = []
	for id: int in peer_ids:
		ids.append(id)
	var classes: Array = []
	for class_id: StringName in class_ids:
		classes.append(String(class_id))
	var mods: Array = []
	for id: Variant in modifier_ids:
		mods.append(str(id))
	apply_setup.rpc(ids, classes, rng_seed, node, start_hp, night, fathom, mods, encounter_pack)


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
	role = Role.OFFLINE
	joined = false
	owners.clear()
	my_player_id = -1
	var peer: ENetMultiplayerPeer = _peer
	_peer = null
	if is_inside_tree() and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	elif peer != null:
		peer.close()


func _exit_tree() -> void:
	leave()


## Host queues locally. A client sends the command to the host.
func submit(cmd: BattleCommand) -> void:
	var packed: Dictionary = BattleCommandWire.pack(cmd)
	if role == Role.HOST:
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


## One host sim tick: submit the queue, step, broadcast what changed.
## `FightSession.advance` calls this on the host; tests call it directly.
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
	for i: int in order:
		var cmd: BattleCommand = BattleCommandWire.unpack(_cmds[i])
		if cmd == null:
			dropped_wires += 1
			continue
		cmd.tick = stamp
		battle.submit(cmd)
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
	_broadcast(stamp, state_hash)


@rpc("any_peer", "reliable")
func submit_command(seq: int, packed: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	_enqueue(sender, packed, seq)


@rpc("any_peer", "call_remote", "reliable")
func apply_setup(peer_ids: Array, class_ids: Array, rng_seed: int, node: int = -1, start_hp: Array = [], night: int = -1, fathom: int = 0, modifier_ids: Array = [], encounter_pack: Dictionary = {}) -> void:
	if multiplayer.get_remote_sender_id() != 1 or role != Role.CLIENT:
		return
	if peer_ids.size() != class_ids.size():
		return
	var ids: Array[int] = []
	for id: Variant in peer_ids:
		ids.append(int(id))
	var classes: Array[StringName] = []
	for class_id: Variant in class_ids:
		classes.append(StringName(str(class_id)))
	var mine: int = ids.find(multiplayer.get_unique_id())
	if mine < 0:
		return
	var next: Battle = NetFightSetup.build(classes, rng_seed, campaign, node, start_hp, night, fathom, modifier_ids, encounter_pack)
	if next == null:
		return
	_bind_owners(ids)
	my_player_id = mine
	battle = next
	_replica = StateReplica.client(battle)
	ticks_stepped = 0
	dropped_peers.clear()
	setup_received.emit(mine, rng_seed)


## Client: one host tick. `entries` is `StateReplica.delta()`; the client's
## Battle takes the host's state and is not stepped.
@rpc("any_peer", "call_remote", "reliable")
func apply_state(stamp: int, entries: Array, state_hash: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if role != Role.CLIENT or battle == null:
		return
	if _replica == null or _replica.root() != battle:
		_replica = StateReplica.client(battle)
	_replica.apply(entries)
	ticks_stepped += 1
	state_applied.emit(stamp)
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


## Commands still queued belong to the fight that just ended; the new fight
## must not start with them.
func _clear_queue() -> void:
	_peer_ids.clear()
	_seqs.clear()
	_cmds.clear()


func _bind_owners(peer_ids: Array[int]) -> void:
	owners.clear()
	for i: int in peer_ids.size():
		owners[peer_ids[i]] = i


## True when `peer_id` may send `packed`: it owns the hero the command acts
## for, or it is the player the pause or resume names. Always true while no
## setup has bound the peers. A wire the host cannot read passes here and is
## dropped when the tick runs.
func _owns(peer_id: int, packed: Dictionary) -> bool:
	if owners.is_empty():
		return true
	if not owners.has(peer_id):
		return false
	var cmd: BattleCommand = BattleCommandWire.unpack(packed)
	if cmd == null:
		return true
	var player: int = owners[peer_id]
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		return cmd.player_id == player
	if battle == null:
		return false
	var hero: Unit = battle.unit(cmd.actor_id)
	return hero != null and hero.hero != null and hero.hero.player_id == player


func _enqueue(peer_id: int, packed: Dictionary, seq: int) -> void:
	if not _owns(peer_id, packed):
		rejected_commands += 1
		return
	var n: int = seq
	if n < 0:
		_send_seq += 1
		n = _send_seq
	_peer_ids.append(peer_id)
	_seqs.append(n)
	_cmds.append(packed)


## Sends the tick's changes to every client. With no client connected nothing
## is encoded; nobody can join a fight that is running.
func _broadcast(stamp: int, state_hash: String) -> void:
	if role != Role.HOST or battle == null or not is_inside_tree() or multiplayer.multiplayer_peer == null:
		return
	if multiplayer.get_peers().is_empty():
		return
	if _replica == null or _replica.root() != battle:
		_replica = StateReplica.host(battle)
	apply_state.rpc(stamp, _replica.delta(), state_hash)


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
	if owners.has(id) and not dropped_peers.has(id):
		dropped_peers.append(id)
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
