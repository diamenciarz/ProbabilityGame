class_name LobbyRoom
extends Node
## Host-owned lobby roster on the same ENet peer as NetSession.
##
## Clients send their name, class and ready flag. The host updates LobbyState
## and broadcasts the whole list. The node path must match on every peer.

signal roster_changed
## The host refused this peer. `reason` is for the player.
signal kicked(reason: String)
## The campaign (pool, loadouts, cleared Nights) changed or arrived.
signal campaign_changed
## A connection arrived during a fight and waits for it to end (host), or this
## peer was told so (client). `reason` is for the player.
signal join_held(reason: String)
## Host: a peer entered the roster.
signal peer_admitted(peer_id: int)
## The party's road status changed (onboarding.md 3.2 party strip).
signal party_changed
## Walker: an emote from a watcher (onboarding.md 4.2).
signal emote_received(from_peer: int, emote: String)
## Walker: a heckle line for one of their enemies (onboarding.md 4.3).
signal heckle_received(from_peer: int, unit_id: int, text: String)
## Watcher: the light spectate feed of the walker they watch (onboarding.md 8).
signal feed_received(walker: int, feed: Dictionary)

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
## Where the host writes the campaign (`user://campaign_slot_N.json`). Empty
## means do not save. Clients never write it, whatever this holds.
var save_path: String = ""
## Key of the host's own seat in every campaign.
const HOST_KEY: String = "host"

## Machine key this peer sends with introduce, so a return finds its seat. The
## join screen sets the one stored in the player's settings; a room that is
## never given one has a random key of its own.
var local_key: String = "%08x%08x" % [randi(), randi()]
## Whether this peer's own profile has cleared Night 1. Sent with introduce;
## the host's own row takes it on `open_as_host`.
var local_cleared_night1: bool = false
## Host: true from `begin_fight()` to `end_fight()`. Nobody is admitted meanwhile.
var fight_active: bool = false
## The party's Road at Dusk status (host-authoritative; clients hold a copy).
var party: PartyRoad = PartyRoad.new()
## Host clock override for tests (seconds); below 0 the real clock.
var now_override: float = -1.0

var _bound: bool = false
## Host: peer id -> seat key, for peers in the roster.
var _keys: Dictionary[int, String] = {}
## Host: peer id -> what that peer reported about its profile clearing Night 1.
var _cleared: Dictionary[int, bool] = {}
## Host: connections held during a fight, in arrival order. Each is
## {"peer_id", "name", "key"}.
var _held: Array[Dictionary] = []
## Host: seat key -> the peer id a walker had when they dropped mid-road, so a
## return clears the old row.
var _road_keys: Dictionary[String, int] = {}
## The last progress this peer reported: beats done, current beat.
var _my_progress: Vector2i = Vector2i.ZERO


func _ready() -> void:
	_bind()


func _bind() -> void:
	if _bound or net == null:
		return
	_bound = true
	net.peer_joined.connect(_on_peer_joined)
	net.peer_left.connect(_on_peer_left)
	net.connected.connect(_on_connected)


## Host row. Call after NetSession.host succeeds.
func open_as_host() -> void:
	state.clear()
	_keys.clear()
	_held.clear()
	fight_active = false
	state.add_player(1, local_name)
	_keys[1] = HOST_KEY
	_cleared.clear()
	_cleared[1] = local_cleared_night1
	state.set_cleared_night1(1, local_cleared_night1)
	if campaign != null:
		campaign.claim_slot(HOST_KEY, local_name)
	_publish()


func reset() -> void:
	state.clear()
	_keys.clear()
	_cleared.clear()
	_held.clear()
	fight_active = false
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
		save.clear_presence()
		for row: LobbyState.Player in state.players:
			var key: String = _keys.get(row.peer_id, "")
			if key != "" and save.claim_slot(key, row.display_name) != null and row.class_id != &"":
				save.set_slot_class(key, row.class_id)
			elif row.class_id != &"":
				save.drop_in(row.class_id)
	_publish()


## Host: a fight starts. Connections that arrive now are held until `end_fight`,
## so the roster, and with it the simulation, cannot change mid-fight.
func begin_fight() -> void:
	if net != null and net.role == NetSession.Role.CLIENT:
		return
	fight_active = true


## Host: the fight is over. A win moves the campaign to the next node. The
## campaign is saved, then every held connection is admitted in arrival order.
## Returns how many were admitted.
func end_fight(won: bool) -> int:
	if net != null and net.role == NetSession.Role.CLIENT:
		return 0
	fight_active = false
	if won and campaign != null:
		campaign.fight_cleared()
	persist()
	var waiting: Array[Dictionary] = _held.duplicate()
	_held.clear()
	var admitted: int = 0
	for item: Dictionary in waiting:
		var id: int = int(item["peer_id"])
		if not _is_connected(id):
			continue
		_admit(id, str(item["name"]), str(item["key"]))
		admitted += 1
	# The campaign moved on (a cleared fight node): every client gets the new snapshot.
	_publish()
	return admitted


## Peer ids waiting for the fight to end, in arrival order.
func held_peers() -> Array[int]:
	var out: Array[int] = []
	for item: Dictionary in _held:
		out.append(int(item["peer_id"]))
	return out


## Host: writes the campaign to `save_path`. Only the host writes: a client, a
## lobby with no campaign and an empty path do nothing.
func persist() -> Error:
	if net == null or net.role != NetSession.Role.HOST or campaign == null or save_path == "":
		return ERR_UNAUTHORIZED
	return campaign.save_to(save_path)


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
	persist()
	return ""


## Host: `peer_id` asks to put a bag back.
func apply_unbag_request(peer_id: int, slot: int) -> String:
	var row: LobbyState.Player = state.find(peer_id)
	if campaign == null or row == null or not campaign.unequip(row.class_id, slot):
		return "Nothing in that slot."
	_publish()
	persist()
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


## This peer's player starts (true) or finishes (false) their Road at Dusk.
func set_local_on_road(walking: bool) -> void:
	if net == null:
		return
	if net.role == NetSession.Role.HOST:
		if state.set_on_road(1, walking):
			_publish()
	elif net.role == NetSession.Role.CLIENT:
		report_road.rpc_id(1, walking)


func _on_connected() -> void:
	if net == null or net.role != NetSession.Role.CLIENT:
		return
	introduce.rpc_id(1, local_name, local_key)
	report_profile.rpc_id(1, local_cleared_night1)


func _on_peer_joined(id: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	if state.find(id) != null:
		return
	if fight_active:
		_hold(id, "Player", "")
		return
	_admit(id, "Player", "")


func _on_peer_left(id: int) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	_drop_held(id)
	_cleared.erase(id)
	if state.find(id) == null:
		return
	var key: String = _keys.get(id, "")
	if party.row(id) != null:
		party.set_connected(id, false, now())
		if key != "":
			_road_keys[key] = id
	_keys.erase(id)
	if campaign != null and key != "":
		campaign.leave_slot(key)
	elif campaign != null:
		# No seat (the peer never introduced itself): its bags go back to the pool.
		campaign.release(state.find(id).class_id)
	state.remove_player(id)
	_publish()
	persist()


## Host: puts a peer in the roster. With a campaign and a `key` the peer takes the
## seat that key already has (class and loadout come back) or a new one. A peer
## that connects before its introduce has no key yet and takes its seat then.
func _admit(peer_id: int, display_name: String, key: String = "") -> void:
	var why: String = state.add_player(peer_id, display_name)
	if why == "":
		state.set_cleared_night1(peer_id, bool(_cleared.get(peer_id, false)))
	if why == "" and campaign != null and key != "":
		var slot: CampaignSave.PlayerSlot = campaign.claim_slot(key, display_name)
		if slot == null:
			state.remove_player(peer_id)
			why = "The party's %d seats belong to players who may return." % CampaignSave.PLAYER_SLOTS
		else:
			_keys[peer_id] = key
			_restore_road(key, peer_id)
			if slot.class_id != &"":
				state.set_class(peer_id, slot.class_id)
	if why != "":
		if peer_id != 1:
			refuse.rpc_id(peer_id, why)
			_drop(peer_id)
		return
	_publish()
	persist()
	peer_admitted.emit(peer_id)


## Host: keeps a connection out of the roster until the fight ends.
func _hold(peer_id: int, display_name: String, key: String) -> void:
	for item: Dictionary in _held:
		if int(item["peer_id"]) == peer_id:
			item["name"] = display_name
			item["key"] = key
			return
	_held.append({"peer_id": peer_id, "name": display_name, "key": key})
	var reason: String = "A fight is in progress. You join when it ends."
	join_held.emit(reason)
	if is_inside_tree() and _is_connected(peer_id):
		hold_notice.rpc_id(peer_id, reason)


func _drop_held(peer_id: int) -> void:
	for i: int in range(_held.size() - 1, -1, -1):
		if int(_held[i]["peer_id"]) == peer_id:
			_held.remove_at(i)


func _is_connected(peer_id: int) -> bool:
	if peer_id == 1:
		return true
	if not is_inside_tree():
		return false
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	return current != null and not (current is OfflineMultiplayerPeer) and multiplayer.get_peers().has(peer_id)


## Host: sets a player's class. A campaign gives the hero a valid loadout (the
## one they already have, or the starter bag) and frees the bags of the class
## they leave. Returns false when that peer is not in the roster.
func _apply_class(peer_id: int, class_id: StringName) -> bool:
	var row: LobbyState.Player = state.find(peer_id)
	if row == null:
		return false
	var key: String = _keys.get(peer_id, "")
	if campaign != null and key != "":
		if not campaign.set_slot_class(key, class_id):
			if is_inside_tree() and peer_id != 1 and _is_connected(peer_id):
				hold_notice.rpc_id(peer_id, "That class belongs to another player of this campaign.")
			return false
		return state.set_class(peer_id, class_id)
	var before: StringName = row.class_id
	if not state.set_class(peer_id, class_id):
		return false
	if campaign != null:
		if before != class_id:
			campaign.release(before)
		campaign.drop_in(class_id)
	return true


## Host: Skip lessons for this lobby's campaign. It turns on only while every
## player's profile has cleared Night 1; the lobby screen also checks the Night.
## Returns whether it is on.
func set_skip_lessons(on: bool) -> bool:
	if campaign == null or (net != null and net.role == NetSession.Role.CLIENT):
		return false
	campaign.skip_lessons = on and CampaignRun.skip_lessons_available(1, state.cleared_night1_flags())
	_publish()
	return campaign.skip_lessons


func _publish() -> void:
	# A player who has not cleared Night 1 turns Skip lessons off for everyone.
	if campaign != null and campaign.skip_lessons and not CampaignRun.skip_lessons_available(1, state.cleared_night1_flags()):
		if net == null or net.role != NetSession.Role.CLIENT:
			campaign.skip_lessons = false
	var rows: Array = state.snapshot()
	roster_changed.emit()
	party_changed.emit()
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
	apply_party.rpc(party.snapshot())
	if campaign != null:
		apply_campaign.rpc(campaign.to_dict())


# --- The party on the road (onboarding.md 3 and 4) ---------------------------

## Host clock in seconds.
func now() -> float:
	return now_override if now_override >= 0.0 else float(Time.get_ticks_msec()) / 1000.0


## This peer's road plan for the lobby line (road, across or known).
func set_local_road_plan(plan: String) -> void:
	_local(func(id: int) -> bool: return state.set_road_plan(id, plan), func() -> void: report_road_plan.rpc_id(1, plan))


## This peer's road starts with `beats` beats to walk (0: nothing to walk,
## straight to the meeting spot).
func local_road_start(beats: int) -> void:
	_local(func(id: int) -> bool: return party.join(id, beats, now()), func() -> void: report_road_start.rpc_id(1, beats))


## This peer's road progress: beats done, the beat it is on, paused.
func local_road_progress(done: int, current: int, paused: bool) -> void:
	_my_progress = Vector2i(done, current)
	_local(func(id: int) -> bool: return party.report_progress(id, done, current, paused, now()), func() -> void: report_road_progress.rpc_id(1, done, current, paused))


## This peer's road paused or resumed (the walker's own pause menu).
func local_road_paused(paused: bool) -> void:
	local_road_progress(_my_progress.x, _my_progress.y, paused)


## This peer made an input on its road (sent at most every few seconds).
func local_road_input() -> void:
	_local(func(id: int) -> bool:
		party.note_input(id, now())
		return false, func() -> void: report_road_input.rpc_id(1))


## This arrived peer watches `walker` (0 stops), or replays a beat.
func local_watch(walker: int) -> void:
	_local(func(id: int) -> bool: return party.set_watch(id, walker), func() -> void: request_watch.rpc_id(1, walker))


func local_replaying(replaying: bool) -> void:
	_local(func(id: int) -> bool: return party.set_replaying(id, replaying), func() -> void: request_replaying.rpc_id(1, replaying))


func local_mute_heckles(mute: bool) -> void:
	_local(func(id: int) -> bool:
		party.set_mute(id, mute)
		return true, func() -> void: request_mute.rpc_id(1, mute))


## Watcher: an emote to the walker they watch.
func local_emote(emote: String) -> void:
	if _is_host():
		_route_emote(1, emote)
	elif _is_client():
		send_emote.rpc_id(1, emote)


## Watcher: voice an enemy, then send lines as it.
func local_voice(unit_id: int) -> void:
	if _is_host():
		party.voice(1, unit_id)
	elif _is_client():
		request_voice.rpc_id(1, unit_id)


func local_heckle(text: String) -> void:
	if _is_host():
		_route_heckle(1, text)
	elif _is_client():
		send_heckle.rpc_id(1, text)


## Walker: the light spectate feed, for whoever watches this peer.
func local_feed(feed: Dictionary) -> void:
	if _is_host():
		_route_feed(1, feed)
	elif _is_client():
		push_feed.rpc_id(1, feed)


## Host: Start without `peer_id` (onboarding.md 3.3), after the confirmation.
func start_without(peer_id: int) -> bool:
	if not _is_host() and net != null:
		return false
	if party.start_without(peer_id, now()):
		_publish()
		return true
	return false


## Host: clears the roads phase (the night began).
func end_roads() -> void:
	party.rows.clear()
	party.together_at = -1.0
	_road_keys.clear()
	_publish()


## Host or client: the player names of `peers`, in order.
func names_of(peers: Array[int]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for p: int in peers:
		var row: LobbyState.Player = state.find(p)
		out.append(row.display_name if row != null else "Player %d" % p)
	return out


func _is_host() -> bool:
	return net == null or net.role == NetSession.Role.HOST


func _is_client() -> bool:
	return net != null and net.role == NetSession.Role.CLIENT


## Runs `host_change` for the host's own row (publishing when it changed), or
## `send` on a client.
func _local(host_change: Callable, send: Callable) -> void:
	if _is_host():
		if bool(host_change.call(local_peer_id() if net != null else 1)):
			_publish()
	elif _is_client():
		send.call()


func _route_emote(from_peer: int, emote: String) -> void:
	if not party.try_emote(from_peer, emote, now()):
		return
	var walker: int = party.row(from_peer).watching
	_deliver(walker, func() -> void: emote_received.emit(from_peer, emote), func() -> void: deliver_emote.rpc_id(walker, from_peer, emote))


func _route_heckle(from_peer: int, text: String) -> void:
	var line: String = text.strip_edges().left(PartyRoad.HECKLE_MAX_CHARS)
	if not party.try_heckle(from_peer, line, now()):
		return
	var r: PartyRoad.Row = party.row(from_peer)
	var walker: int = r.watching
	var unit_id: int = r.voicing
	_deliver(walker, func() -> void: heckle_received.emit(from_peer, unit_id, line), func() -> void: deliver_heckle.rpc_id(walker, from_peer, unit_id, line))


func _route_feed(walker: int, feed: Dictionary) -> void:
	for r: PartyRoad.Row in party.rows:
		if r.state == PartyRoad.State.WATCHING and r.watching == walker:
			var to: int = r.peer_id
			_deliver(to, func() -> void: feed_received.emit(walker, feed), func() -> void: deliver_feed.rpc_id(to, walker, feed))


## Runs `here` when `peer` is this host, else `send` when that peer is connected.
func _deliver(peer: int, here: Callable, send: Callable) -> void:
	if peer == 1 or net == null:
		here.call()
	elif _is_connected(peer):
		send.call()


func _sender() -> int:
	if net == null or net.role != NetSession.Role.HOST:
		return 0
	return multiplayer.get_remote_sender_id()


@rpc("any_peer", "reliable")
func report_road_plan(plan: String) -> void:
	var s: int = _sender()
	if s > 0 and state.set_road_plan(s, plan):
		_publish()


@rpc("any_peer", "reliable")
func report_road_start(beats: int) -> void:
	var s: int = _sender()
	if s > 0 and party.join(s, beats, now()):
		_publish()


@rpc("any_peer", "reliable")
func report_road_progress(done: int, current: int, paused: bool) -> void:
	var s: int = _sender()
	if s > 0 and party.report_progress(s, done, current, paused, now()):
		_publish()


@rpc("any_peer", "unreliable")
func report_road_input() -> void:
	var s: int = _sender()
	if s > 0:
		party.note_input(s, now())


@rpc("any_peer", "reliable")
func request_watch(walker: int) -> void:
	var s: int = _sender()
	if s > 0 and party.set_watch(s, walker):
		_publish()


@rpc("any_peer", "reliable")
func request_replaying(replaying: bool) -> void:
	var s: int = _sender()
	if s > 0 and party.set_replaying(s, replaying):
		_publish()


@rpc("any_peer", "reliable")
func request_mute(mute: bool) -> void:
	var s: int = _sender()
	if s > 0:
		party.set_mute(s, mute)
		_publish()


@rpc("any_peer", "reliable")
func send_emote(emote: String) -> void:
	var s: int = _sender()
	if s > 0:
		_route_emote(s, emote)


@rpc("any_peer", "reliable")
func request_voice(unit_id: int) -> void:
	var s: int = _sender()
	if s > 0:
		party.voice(s, unit_id)


@rpc("any_peer", "reliable")
func send_heckle(text: String) -> void:
	var s: int = _sender()
	if s > 0:
		_route_heckle(s, text)


@rpc("any_peer", "unreliable_ordered")
func push_feed(feed: Dictionary) -> void:
	var s: int = _sender()
	if s > 0:
		_route_feed(s, feed)


@rpc("any_peer", "reliable")
func apply_party(data: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1 or _is_host():
		return
	party.apply_snapshot(data)
	party_changed.emit()


@rpc("any_peer", "reliable")
func deliver_emote(from_peer: int, emote: String) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		emote_received.emit(from_peer, emote)


@rpc("any_peer", "reliable")
func deliver_heckle(from_peer: int, unit_id: int, text: String) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		heckle_received.emit(from_peer, unit_id, text)


@rpc("any_peer", "unreliable_ordered")
func deliver_feed(walker: int, feed: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		feed_received.emit(walker, feed)


func _drop(peer_id: int) -> void:
	var current: MultiplayerPeer = multiplayer.multiplayer_peer
	if current is ENetMultiplayerPeer:
		(current as ENetMultiplayerPeer).disconnect_peer(peer_id)


@rpc("any_peer", "reliable")
func introduce(display_name: String, key: String) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	if fight_active and state.find(sender) == null:
		_hold(sender, display_name, key)
		return
	if state.find(sender) == null:
		_admit(sender, display_name, key)
		return
	if campaign != null and key != "" and _keys.get(sender, "") != key:
		_rebind(sender, display_name, key)
		return
	if state.set_name(sender, display_name):
		var seat: CampaignSave.PlayerSlot = campaign.slot_for_key(_keys.get(sender, "")) if campaign != null else null
		if seat != null:
			seat.display_name = display_name
		_publish()


## Host: the peer was admitted before its key arrived (the connect comes first).
## Move it from the throwaway seat to the seat that key owns.
func _rebind(peer_id: int, display_name: String, key: String) -> void:
	var old_key: String = _keys.get(peer_id, "")
	if old_key != "" and campaign != null:
		campaign.leave_slot(old_key)
	var slot: CampaignSave.PlayerSlot = campaign.claim_slot(key, display_name)
	if slot == null:
		refuse.rpc_id(peer_id, "The party's %d seats belong to players who may return." % CampaignSave.PLAYER_SLOTS)
		_drop(peer_id)
		return
	_keys[peer_id] = key
	state.set_name(peer_id, display_name)
	state.set_class(peer_id, slot.class_id)
	_restore_road(key, peer_id)
	_publish()
	persist()
	peer_admitted.emit(peer_id)


## Host: a walker who dropped mid-road and came back under `key` takes their
## chip again (onboarding.md 3.3). A player the host started without stays
## left behind and joins between fights.
func _restore_road(key: String, peer_id: int) -> void:
	if key == "" or not _road_keys.has(key):
		return
	var old_id: int = int(_road_keys[key])
	_road_keys.erase(key)
	var old: PartyRoad.Row = party.row(old_id)
	if old == null:
		return
	if old.state == PartyRoad.State.LEFT:
		party.remove(old_id, now())
		return
	party.rebind(old_id, peer_id, now())
	var r: PartyRoad.Row = party.row(peer_id)
	if r != null:
		var walking: bool = r.state == PartyRoad.State.WALKING or r.state == PartyRoad.State.PAUSED or r.state == PartyRoad.State.DISCONNECTED
		state.set_on_road(peer_id, walking)


## Client to host: whether this player's profile has cleared Night 1.
@rpc("any_peer", "reliable")
func report_profile(cleared_night1: bool) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	_cleared[sender] = cleared_night1
	if state.set_cleared_night1(sender, cleared_night1):
		_publish()


## Client to host: this player started or finished their road.
@rpc("any_peer", "reliable")
func report_road(walking: bool) -> void:
	if net == null or net.role != NetSession.Role.HOST:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender > 0 and state.set_on_road(sender, walking):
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


## Host to one client: its connection is held, or a request was refused. Only
## shown to the player; nothing changes.
@rpc("any_peer", "reliable")
func hold_notice(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	join_held.emit(reason)


@rpc("any_peer", "reliable")
func refuse(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	kicked.emit(reason)
