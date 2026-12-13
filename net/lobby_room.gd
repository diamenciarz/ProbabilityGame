class_name LobbyRoom
extends Node
## Host-owned lobby roster on the same ENet peer as NetSession.
##
## Clients send their name, class and ready flag. The host updates LobbyState
## and broadcasts the whole list. begin_fight sends the class list and seed
## and binds each peer to its hero. It does not start the sim. The node path
## must match on every peer.

signal roster_changed
## The host refused this peer, or the host went away. `reason` is for the player.
signal kicked(reason: String)

## Roster. The host mutates it. Clients replace it from apply_roster.
var state: LobbyState = LobbyState.new()
## Fight the host started. Null until begin_fight. Clients copy it from the host.
var fight: FightSetup
## Name this peer sends with introduce.
var local_name: String = "Player"
## Session this room syncs over. Set before the node enters the tree.
var net: NetSession

var _bound: bool = false


func _ready() -> void:
	_bind()


func _bind() -> void:
	if _bound or net == null:
		return
	_bound = true
	net.peer_joined.connect(_on_peer_joined)
	net.peer_left.connect(_on_peer_left)
	net.connected.connect(_on_connected)
	net.host_lost.connect(_on_host_lost)


## Host row. Call after NetSession.host succeeds.
func open_as_host() -> void:
	state.clear()
	state.add_player(1, local_name)
	_publish()


func reset() -> void:
	state.clear()
	fight = null
	if net != null:
		net.clear_hero_bindings()
	roster_changed.emit()


## Host only. Broadcasts the roster's classes and `rng_seed`, and binds each
## peer to its hero. Does not start the sim and does not open a fight screen.
func begin_fight(rng_seed: int) -> bool:
	if net == null or net.role != NetSession.Role.HOST:
		return false
	if not state.can_start():
		return false
	var setup: FightSetup = FightSetup.from_roster(state, rng_seed)
	_apply_setup(setup)
	_send_setup(setup)
	return true


func local_peer_id() -> int:
	if net == null:
		return 0
	if net.role == NetSession.Role.HOST:
		return 1
	if net.role == NetSession.Role.CLIENT and is_inside_tree():
		return multiplayer.get_unique_id()
	return 0


func local_player() -> LobbyState.Player:
	return state.find(local_peer_id())


func set_local_class(class_id: StringName) -> void:
	if net == null:
		return
	if net.role == NetSession.Role.HOST:
		if state.set_class(1, class_id):
			_publish()
	elif net.role == NetSession.Role.CLIENT:
		request_class.rpc_id(1, String(class_id))


func set_local_ready(ready: bool) -> void:
	if net == null:
		return
	if net.role == NetSession.Role.HOST:
		if state.set_ready(1, ready):
			_publish()
	elif net.role == NetSession.Role.CLIENT:
		submit_ready.rpc_id(1, ready)


func _on_connected() -> void:
	if net == null or net.role != NetSession.Role.CLIENT:
		return
	introduce.rpc_id(1, local_name)


func _on_host_lost() -> void:
	if net == null or net.role != NetSession.Role.CLIENT:
		return
	kicked.emit("The host closed the connection.")


func _on_peer_joined(id: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	if state.find(id) != null:
		return
	_admit(id, "Player")


func _on_peer_left(id: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	if state.find(id) == null:
		return
	state.remove_player(id)
	_publish()


func _admit(peer_id: int, display_name: String) -> void:
	var why: String = state.add_player(peer_id, display_name)
	if why != "":
		if peer_id != 1:
			refuse.rpc_id(peer_id, why)
			_drop(peer_id)
		return
	_publish()


func _publish() -> void:
	var rows: Array = state.snapshot()
	roster_changed.emit()
	if net == null or net.role != NetSession.Role.HOST or not is_inside_tree():
		return
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	if current == null or current is OfflineMultiplayerPeer:
		return
	if multiplayer.get_peers().is_empty():
		return
	apply_roster.rpc(rows)


func _apply_setup(setup: FightSetup) -> void:
	fight = setup
	if net != null:
		net.bind_heroes(setup.hero_bindings())


func _send_setup(setup: FightSetup) -> void:
	if net == null or net.role != NetSession.Role.HOST or not is_inside_tree():
		return
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	if current == null or current is OfflineMultiplayerPeer:
		return
	if multiplayer.get_peers().is_empty():
		return
	apply_fight_setup.rpc(setup.pack())


func _drop(peer_id: int) -> void:
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	if current is ENetMultiplayerPeer:
		(current as ENetMultiplayerPeer).disconnect_peer(peer_id)


@rpc("any_peer", "reliable")
func introduce(display_name: String) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	if state.find(sender) == null:
		_admit(sender, display_name)
		return
	if state.set_name(sender, display_name):
		_publish()


@rpc("any_peer", "reliable")
func request_class(class_id: String) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if state.set_class(sender, StringName(class_id)):
		_publish()


@rpc("any_peer", "reliable")
func submit_ready(ready: bool) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if state.set_ready(sender, ready):
		_publish()


@rpc("any_peer", "reliable")
func apply_roster(rows: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if net != null and net.role == NetSession.Role.HOST:
		return
	state.apply_snapshot(rows)
	roster_changed.emit()


@rpc("any_peer", "reliable")
func apply_fight_setup(packed: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if net != null and net.role == NetSession.Role.HOST:
		return
	var setup: FightSetup = FightSetup.unpack(packed)
	if setup == null:
		return
	_apply_setup(setup)


@rpc("any_peer", "reliable")
func refuse(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	kicked.emit(reason)
