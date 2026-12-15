class_name LobbyState
extends RefCounted
## Roster for the network lobby. The host mutates it. Every other peer
## replaces its copy from the snapshot the host broadcasts.

## Host plus clients. Same cap as NetSession.MAX_PEERS.
const MAX_PLAYERS: int = 6
## Returned by add_player when the roster is already full.
const FULL_MESSAGE: String = "The lobby is full (6 players)."
const ROAD_PLANS: PackedStringArray = ["", "road", "across", "known"]

## One connected player.
class Player extends RefCounted:
	## Multiplayer peer id. The host is 1.
	var peer_id: int = 0
	## Name shown on this row.
	var display_name: String = ""
	## Class id from data/classes. Empty until a pick.
	var class_id: StringName = &""
	## Ready toggle.
	var ready: bool = false
	## This player's own profile has cleared Night 1 (reported by their peer).
	## Skip lessons needs it for every player.
	var cleared_night1: bool = false
	## Walking their Road at Dusk right now (onboarding.md 3.3). The host's
	## story intro waits at the meeting spot while any player is.
	var on_road: bool = false
	## What picking this hero plays on this player's own profile (onboarding.md
	## 3.2): road (Out the Door and Across Town), across (Across Town only),
	## known (nothing to walk), or empty before they report it.
	var road_plan: String = ""

## Rows in peer-id order.
var players: Array[Player] = []


func clear() -> void:
	players.clear()


## Adds a row. Returns "" on success, or a reason to show the player.
## An id that is already present is left unchanged.
func add_player(peer_id: int, display_name: String) -> String:
	if peer_id <= 0:
		return "That player cannot join."
	if find(peer_id) != null:
		return ""
	if players.size() >= MAX_PLAYERS:
		return FULL_MESSAGE
	var row: Player = Player.new()
	row.peer_id = peer_id
	row.display_name = _clean_name(display_name)
	players.append(row)
	_sort()
	return ""


func remove_player(peer_id: int) -> void:
	var kept: Array[Player] = []
	for row: Player in players:
		if row.peer_id != peer_id:
			kept.append(row)
	players = kept


## Returns false when that peer is not in the roster.
func set_name(peer_id: int, display_name: String) -> bool:
	var row: Player = find(peer_id)
	if row == null:
		return false
	row.display_name = _clean_name(display_name)
	return true


## Returns false when that peer is not in the roster.
func set_class(peer_id: int, class_id: StringName) -> bool:
	var row: Player = find(peer_id)
	if row == null:
		return false
	row.class_id = class_id
	return true


## Returns false when that peer is not in the roster.
func set_ready(peer_id: int, ready: bool) -> bool:
	var row: Player = find(peer_id)
	if row == null:
		return false
	row.ready = ready
	return true


## Returns false when that peer is not in the roster.
func set_cleared_night1(peer_id: int, cleared: bool) -> bool:
	var row: Player = find(peer_id)
	if row == null:
		return false
	row.cleared_night1 = cleared
	return true


## Returns whether the flag changed.
func set_on_road(peer_id: int, walking: bool) -> bool:
	var row: Player = find(peer_id)
	if row == null or row.on_road == walking:
		return false
	row.on_road = walking
	return true


## Names of the players still walking their road, in roster order.
func walking_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for row: Player in players:
		if row.on_road:
			out.append(row.display_name)
	return out


## One flag per player: whether their profile has cleared Night 1.
func cleared_night1_flags() -> Array[bool]:
	var out: Array[bool] = []
	for row: Player in players:
		out.append(row.cleared_night1)
	return out


## True when at least one player is here and every player is ready.
func can_start() -> bool:
	if players.is_empty():
		return false
	for row: Player in players:
		if not row.ready:
			return false
	return true


func find(peer_id: int) -> Player:
	for row: Player in players:
		if row.peer_id == peer_id:
			return row
	return null


## Returns whether it changed.
func set_road_plan(peer_id: int, plan: String) -> bool:
	var row: Player = find(peer_id)
	if row == null or row.road_plan == plan or not ROAD_PLANS.has(plan):
		return false
	row.road_plan = plan
	return true


## Each player row's road line (onboarding.md 3.2), or "" before the player
## reported it.
static func road_plan_text(plan: String) -> String:
	match plan:
		"road":
			return "Road, about 9 min"
		"across":
			return "Across town, about 5 min"
		"known":
			return "Known road"
	return ""


## Plain rows for an RPC: peer_id, name, class_id, ready, cleared_night1, on_road, road_plan.
func snapshot() -> Array:
	_sort()
	var rows: Array = []
	for row: Player in players:
		var packed: Dictionary = {
			"peer_id": row.peer_id,
			"name": row.display_name,
			"class_id": String(row.class_id),
			"ready": row.ready,
			"cleared_night1": row.cleared_night1,
			"on_road": row.on_road,
			"road_plan": row.road_plan,
		}
		rows.append(packed)
	return rows


## Replaces the roster. Rows that are not dictionaries are skipped.
func apply_snapshot(rows: Array) -> void:
	var next: Array[Player] = []
	for item: Variant in rows:
		if not (item is Dictionary):
			continue
		var packed: Dictionary = item
		var peer_id: int = int(packed.get("peer_id", 0))
		if peer_id <= 0:
			continue
		var row: Player = Player.new()
		row.peer_id = peer_id
		row.display_name = str(packed.get("name", ""))
		row.class_id = StringName(str(packed.get("class_id", "")))
		row.ready = bool(packed.get("ready", false))
		row.cleared_night1 = bool(packed.get("cleared_night1", false))
		row.on_road = bool(packed.get("on_road", false))
		row.road_plan = str(packed.get("road_plan", ""))
		next.append(row)
	players = next
	_sort()


func _clean_name(display_name: String) -> String:
	var trimmed: String = display_name.strip_edges()
	if trimmed == "":
		return "Player"
	return trimmed


func _sort() -> void:
	var ordered: Array[Player] = []
	for row: Player in players:
		var at: int = ordered.size()
		for i: int in ordered.size():
			if row.peer_id < ordered[i].peer_id:
				at = i
				break
		ordered.insert(at, row)
	players = ordered
