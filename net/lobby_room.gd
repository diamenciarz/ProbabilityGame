class_name LobbyRoom
extends Node
## Host-owned lobby roster on the same ENet peer as NetSession.
##
## Clients send their name, class and ready flag. The host updates LobbyState
## and broadcasts the whole list. The node path must match on every peer.

signal roster_changed
## The host refused this peer, or the host went away. `reason` is for the player.
signal kicked(reason: String)
## The campaign (pool, loadouts, cleared Nights) changed or arrived.
signal campaign_changed

## Roster. The host mutates it. Clients replace it from apply_roster.
var state: LobbyState = LobbyState.new()
## The campaign this lobby plays. The host owns it and changes it only through
## the methods below; every client holds a read-only copy replaced by each
## `apply_campaign`. Null for a lobby with no campaign.
var campaign: CampaignSave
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
	campaign = null
	if net != null:
		net.campaign = null
	roster_changed.emit()


## Host: the campaign this lobby plays. Every peer already here gets a copy, and
## so does every player who joins later (drop-in). Null leaves the campaign.
func set_campaign(save: CampaignSave) -> void:
	if net != null and net.role == NetSession.Role.CLIENT:
		return
	campaign = save
	if net != null:
		net.campaign = save
	if save != null:
		for row: LobbyState.Player in state.players:
			if row.class_id != &"":
				save.drop_in(row.class_id)
	_publish()


## Host: call after changing `campaign` so every peer gets the new state.
func publish_campaign() -> void:
	_publish()


## This peer's hero takes `bag_id` into belt slot `slot` (-1 adds to the end).
## A client asks the host, which checks the pool and answers with the new
## campaign. Returns "" when the request was sent or applied, else why not.
func request_bag(bag_id: StringName, slot: int = -1) -> String:
	if net == null or campaign == null:
		return "No campaign."
	if net.role == NetSession.Role.HOST:
		return apply_bag_request(1, bag_id, slot)
	if net.role == NetSession.Role.CLIENT:
		request_equip.rpc_id(1, String(bag_id), slot)
		return ""
	return "Not in a lobby."


## This peer's hero puts the bag in `slot` back into the pool.
func request_unbag(slot: int) -> String:
	if net == null or campaign == null:
		return "No campaign."
	if net.role == NetSession.Role.HOST:
		return apply_unbag_request(1, slot)
	if net.role == NetSession.Role.CLIENT:
		request_unequip.rpc_id(1, slot)
		return ""
	return "Not in a lobby."


## Host: `peer_id` asks to take a bag. Returns "" when done, else why not.
func apply_bag_request(peer_id: int, bag_id: StringName, slot: int) -> String:
	var row: LobbyState.Player = state.find(peer_id)
	if campaign == null or row == null or row.class_id == &"":
		return "Pick a class first."
	var why: String = campaign.equip_problem(row.class_id, bag_id, slot)
	if why != "":
		return why
	campaign.equip(row.class_id, bag_id, slot)
	_publish()
	return ""


## Host: `peer_id` asks to put a bag back.
func apply_unbag_request(peer_id: int, slot: int) -> String:
	var row: LobbyState.Player = state.find(peer_id)
	if campaign == null or row == null or not campaign.unequip(row.class_id, slot):
		return "Nothing in that slot."
	_publish()
	return ""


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
		if _apply_class(1, class_id):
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
	var leaving: LobbyState.Player = state.find(id)
	if campaign != null and leaving != null:
		campaign.release(leaving.class_id)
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


## Host: sets a player's class. A campaign gives the hero a valid loadout (the
## one they already have, or the starter bag) and frees the bags of the class
## they leave. Returns false when that peer is not in the roster.
func _apply_class(peer_id: int, class_id: StringName) -> bool:
	var row: LobbyState.Player = state.find(peer_id)
	if row == null:
		return false
	var before: StringName = row.class_id
	if not state.set_class(peer_id, class_id):
		return false
	if campaign != null:
		if before != class_id:
			campaign.release(before)
		campaign.drop_in(class_id)
	return true


func _publish() -> void:
	var rows: Array = state.snapshot()
	roster_changed.emit()
	if campaign != null:
		campaign_changed.emit()
	if net == null or net.role != NetSession.Role.HOST or not is_inside_tree():
		return
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	if current == null or current is OfflineMultiplayerPeer:
		return
	if multiplayer.get_peers().is_empty():
		return
	apply_roster.rpc(rows)
	if campaign != null:
		apply_campaign.rpc(campaign.to_dict())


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
	if _apply_class(sender, StringName(class_id)):
		_publish()


@rpc("any_peer", "reliable")
func submit_ready(ready: bool) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if state.set_ready(sender, ready):
		_publish()


@rpc("any_peer", "reliable")
func request_equip(bag_id: String, slot: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	apply_bag_request(multiplayer.get_remote_sender_id(), StringName(bag_id), slot)


@rpc("any_peer", "reliable")
func request_unequip(slot: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	apply_unbag_request(multiplayer.get_remote_sender_id(), slot)


## Host to clients: the whole campaign. A dictionary that is not a campaign is
## ignored and the client keeps the copy it has.
@rpc("any_peer", "reliable")
func apply_campaign(data: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if net != null and net.role == NetSession.Role.HOST:
		return
	var next: CampaignSave = CampaignSave.from_dict(data, campaign.catalog if campaign != null else null, campaign.nights if campaign != null else null)
	if next == null:
		return
	campaign = next
	if net != null:
		net.campaign = next
	campaign_changed.emit()


@rpc("any_peer", "reliable")
func apply_roster(rows: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if net != null and net.role == NetSession.Role.HOST:
		return
	state.apply_snapshot(rows)
	roster_changed.emit()


@rpc("any_peer", "reliable")
func refuse(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	kicked.emit(reason)
