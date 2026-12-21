class_name PartyRoad
extends RefCounted
## The party's Road at Dusk status (onboarding.md 3 and 4): who is walking,
## paused, arrived, watching or replaying, how far each walker is, and the
## host's waiting and Start without rules. The host owns it and changes it from
## what each peer reports; every peer gets a copy through the lobby snapshot.
## Each road fight stays on its walker's machine: only this status, the light
## spectate feed and emotes travel.

enum State { NONE, WALKING, PAUSED, ARRIVED, WATCHING, REPLAYING, DISCONNECTED, LEFT }

const STATE_NAMES: PackedStringArray = ["", "Walking", "Paused", "Arrived", "Watching", "Replaying", "Disconnected", "Left behind"]
## Start without (onboarding.md 3.3): disconnected this long, no input this
## long, or on the road this long.
const DISCONNECT_SECONDS: float = 60.0
const IDLE_SECONDS: float = 90.0
const ROAD_SECONDS: float = 14.0 * 60.0
## The party together at the meeting spot before the night begins.
const TOGETHER_SECONDS: float = 10.0
## Emotes (onboarding.md 4.2): 4 cheers, then 4 heckles.
const EMOTES: PackedStringArray = ["bravo", "lovely_answer", "bells_on_your_side", "clap", "butterfingers", "yawn", "rotten_tomato", "wrong_way"]
const EMOTE_NAMES: PackedStringArray = ["Bravo", "Lovely Answer", "Bell's on your side", "Clap", "Butterfingers", "Yawn", "Rotten Tomato", "Wrong Way"]
const CHEERS: int = 4
const EMOTE_GAP_SECONDS: float = 3.0
const EMOTE_SHOW_SECONDS: float = 3.0
## Enemy heckles (onboarding.md 4.3).
const HECKLE_GAP_SECONDS: float = 2.0
const HECKLE_SHOW_SECONDS: float = 4.0
const HECKLE_MAX_CHARS: int = 120


## One player's road status.
class Row extends RefCounted:
	var peer_id: int = 0
	var state: State = State.NONE
	## Beats on the road they walk (Out the Door and Across Town together),
	## how many are done, and the one they are on (from 1; 0 = none).
	var beats: int = 0
	var done: int = 0
	var current: int = 0
	## Peer they watch (WATCHING), else 0.
	var watching: int = 0
	## Host clock: when their road started, their last input, when they
	## disconnected (-1 = connected).
	var started: float = 0.0
	var last_input: float = 0.0
	var dropped_at: float = -1.0
	## The walker hides heckle bubbles and heckle emotes.
	var mute_heckles: bool = false
	## Watcher: the enemy (unit id) they voice, -1 = none; and their last
	## emote and heckle times.
	var voicing: int = -1
	var last_emote: float = -1000.0
	var last_heckle: float = -1000.0


var rows: Array[Row] = []
## Host clock when the last walker arrived (-1 = not yet). The night begins
## TOGETHER_SECONDS later.
var together_at: float = -1.0


func row(peer_id: int) -> Row:
	for r: Row in rows:
		if r.peer_id == peer_id:
			return r
	return null


## True while any player has a road (the roads phase).
func active() -> bool:
	for r: Row in rows:
		if r.state != State.NONE:
			return true
	return false


## Host: the roads begin (onboarding.md 3.1). `beats_by_peer` maps each peer
## to the beats they walk (0 = nothing to walk: straight to the meeting spot).
func begin(beats_by_peer: Dictionary, now: float) -> void:
	rows.clear()
	together_at = -1.0
	var any: bool = false
	for p: Variant in beats_by_peer:
		var r: Row = Row.new()
		r.peer_id = int(p)
		r.beats = int(beats_by_peer[p])
		r.state = State.WALKING if r.beats > 0 else State.ARRIVED
		r.current = 1 if r.beats > 0 else 0
		r.started = now
		r.last_input = now
		any = any or r.beats > 0
		rows.append(r)
	rows.sort_custom(func(a: Row, b: Row) -> bool: return a.peer_id < b.peer_id)
	if not any:
		rows.clear()


## Host: a player reaches the roads with `beats` to walk (0: nothing to walk,
## straight to the meeting spot). Returns whether anything changed.
func join(peer_id: int, beats: int, now: float) -> bool:
	if row(peer_id) != null:
		return false
	var r: Row = Row.new()
	r.peer_id = peer_id
	r.beats = maxi(0, beats)
	r.state = State.WALKING if r.beats > 0 else State.ARRIVED
	r.current = 1 if r.beats > 0 else 0
	r.started = now
	r.last_input = now
	rows.append(r)
	rows.sort_custom(func(a: Row, b: Row) -> bool: return a.peer_id < b.peer_id)
	if r.beats == 0:
		_check_all(now)
	else:
		together_at = -1.0
	return true


## Host: a walker reports progress (beat done, current beat, paused).
## Returns whether anything changed.
func report_progress(peer_id: int, done: int, current: int, paused: bool, now: float) -> bool:
	var r: Row = row(peer_id)
	if r == null or not _walking(r):
		return false
	r.done = clampi(done, 0, r.beats)
	r.current = clampi(current, 0, r.beats)
	r.state = State.PAUSED if paused else State.WALKING
	r.last_input = now
	if r.done >= r.beats:
		_arrive(r, now)
	return true


## Host: a walker made an input (keeps them off the idle rule).
func note_input(peer_id: int, now: float) -> void:
	var r: Row = row(peer_id)
	if r != null:
		r.last_input = now


## Host: an arrived player watches `walker` (0 stops watching), or replays
## one of their own beats (`replaying`). Returns whether it changed.
func set_watch(peer_id: int, walker: int) -> bool:
	var r: Row = row(peer_id)
	if r == null or not _waiting(r):
		return false
	var w: Row = row(walker)
	if walker != 0 and (w == null or walker == peer_id or not _watchable(w)):
		return false
	r.watching = walker
	r.state = State.WATCHING if walker != 0 else State.ARRIVED
	r.voicing = -1
	return true


func set_replaying(peer_id: int, replaying: bool) -> bool:
	var r: Row = row(peer_id)
	if r == null or not _waiting(r):
		return false
	r.watching = 0
	r.state = State.REPLAYING if replaying else State.ARRIVED
	return true


func set_mute(peer_id: int, mute: bool) -> void:
	var r: Row = row(peer_id)
	if r != null:
		r.mute_heckles = mute


## Host: a walker who dropped comes back under a new peer id. The chip keeps
## its beats and state; watchers of the old id follow the new one.
func rebind(old_id: int, new_id: int, now: float) -> bool:
	var r: Row = row(old_id)
	if r == null or new_id <= 0:
		return false
	if old_id != new_id and row(new_id) != null:
		remove(new_id, now)
		r = row(old_id)
		if r == null:
			return false
	r.peer_id = new_id
	for w: Row in rows:
		if w.watching == old_id:
			w.watching = new_id
	rows.sort_custom(func(a: Row, b: Row) -> bool: return a.peer_id < b.peer_id)
	set_connected(new_id, true, now)
	return true


## Host: a peer dropped (`connected` false) or came back.
func set_connected(peer_id: int, connected: bool, now: float) -> void:
	var r: Row = row(peer_id)
	if r == null or r.state == State.LEFT:
		return
	if not connected:
		r.dropped_at = now
		if _walking(r):
			r.state = State.DISCONNECTED
		_stop_watchers_of(peer_id)
	else:
		r.dropped_at = -1.0
		if r.state == State.DISCONNECTED:
			r.state = State.WALKING
	_check_all(now)


## Host: a player left the game; they stop counting (onboarding.md 3.3).
func remove(peer_id: int, now: float) -> void:
	_stop_watchers_of(peer_id)
	var kept: Array[Row] = []
	for r: Row in rows:
		if r.peer_id != peer_id:
			kept.append(r)
	rows = kept
	_check_all(now)


## Host: whether the host may Start without `peer_id` now (onboarding.md
## 3.3): disconnected 60 s, no input for 90 s, or on the road 14 minutes.
func can_start_without(peer_id: int, now: float) -> bool:
	var r: Row = row(peer_id)
	if r == null or not (_walking(r) or r.state == State.DISCONNECTED):
		return false
	if r.dropped_at >= 0.0 and now - r.dropped_at >= DISCONNECT_SECONDS:
		return true
	if r.state != State.DISCONNECTED and now - r.last_input >= IDLE_SECONDS:
		return true
	return now - r.started >= ROAD_SECONDS


## Host: Start without `peer_id` (after the one confirmation). They keep their
## road progress on their own profile and join between fights.
func start_without(peer_id: int, now: float) -> bool:
	if not can_start_without(peer_id, now):
		return false
	var r: Row = row(peer_id)
	r.state = State.LEFT
	_stop_watchers_of(peer_id)
	_check_all(now)
	return true


## Peers still on the road (walking, paused or disconnected), in order.
func waiting_for() -> Array[int]:
	var out: Array[int] = []
	for r: Row in rows:
		if _walking(r) or r.state == State.DISCONNECTED:
			out.append(r.peer_id)
	return out


## True once nobody is left on the road.
func all_arrived() -> bool:
	return not rows.is_empty() and waiting_for().is_empty()


## True once the party-together shot has played: the night may begin.
func night_may_begin(now: float) -> bool:
	return rows.is_empty() or (together_at >= 0.0 and now - together_at >= TOGETHER_SECONDS)


## The host's bridge panel line: "Waiting for A and B on the road".
static func waiting_text(names: PackedStringArray) -> String:
	if names.is_empty():
		return ""
	var who: String = names[0]
	if names.size() > 1:
		who = ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1]
	return "Waiting for %s on the road" % who


## Watchers of `walker`: the eye count on their chip.
func watchers_of(walker: int) -> int:
	var n: int = 0
	for r: Row in rows:
		if r.state == State.WATCHING and r.watching == walker:
			n += 1
	return n


## Host: may `watcher` send an emote to the walker they watch now? Records it.
func try_emote(watcher: int, emote: String, now: float) -> bool:
	var r: Row = row(watcher)
	if r == null or r.state != State.WATCHING or not EMOTES.has(emote) or now - r.last_emote < EMOTE_GAP_SECONDS:
		return false
	var w: Row = row(r.watching)
	if w == null or (w.mute_heckles and EMOTES.find(emote) >= CHEERS):
		return false
	r.last_emote = now
	return true


## Host: `watcher` voices enemy `unit_id` on the road they watch.
func voice(watcher: int, unit_id: int) -> bool:
	var r: Row = row(watcher)
	if r == null or r.state != State.WATCHING:
		return false
	r.voicing = unit_id
	return true


## Host: may `watcher` send a heckle line now? Records it.
func try_heckle(watcher: int, text: String, now: float) -> bool:
	var r: Row = row(watcher)
	if r == null or r.state != State.WATCHING or r.voicing < 0 or text.strip_edges().is_empty() or now - r.last_heckle < HECKLE_GAP_SECONDS:
		return false
	var w: Row = row(r.watching)
	if w == null or w.mute_heckles:
		return false
	r.last_heckle = now
	return true


## Plain rows for the lobby snapshot.
func snapshot() -> Dictionary:
	var out: Array = []
	for r: Row in rows:
		out.append({"peer_id": r.peer_id, "state": int(r.state), "beats": r.beats, "done": r.done, "current": r.current, "watching": r.watching, "mute": r.mute_heckles})
	return {"rows": out, "together": together_at >= 0.0}


func apply_snapshot(d: Dictionary) -> void:
	rows.clear()
	for item: Variant in d.get("rows", []):
		if not (item is Dictionary):
			continue
		var p: Dictionary = item
		var r: Row = Row.new()
		r.peer_id = int(p.get("peer_id", 0))
		r.state = clampi(int(p.get("state", 0)), 0, State.LEFT) as State
		r.beats = int(p.get("beats", 0))
		r.done = int(p.get("done", 0))
		r.current = int(p.get("current", 0))
		r.watching = int(p.get("watching", 0))
		r.mute_heckles = bool(p.get("mute", false))
		rows.append(r)
	together_at = 0.0 if bool(d.get("together", false)) else -1.0


## The players `watcher` can watch, in table order.
func watchable_for(watcher: int) -> Array[int]:
	var out: Array[int] = []
	for r: Row in rows:
		if r.peer_id != watcher and _watchable(r):
			out.append(r.peer_id)
	return out


## The shoulder buttons: the player after (`step` 1) or before (-1) `current`
## among those `watcher` can watch, wrapping round. With `current` not among
## them, the first (or last). 0 when there is nobody to watch.
func next_walker(watcher: int, current: int, step: int) -> int:
	var peers: Array[int] = watchable_for(watcher)
	if peers.is_empty():
		return 0
	var i: int = peers.find(current)
	if i < 0:
		return peers[0] if step >= 0 else peers[-1]
	return peers[posmod(i + step, peers.size())]


func _walking(r: Row) -> bool:
	return r.state == State.WALKING or r.state == State.PAUSED


func _waiting(r: Row) -> bool:
	return r.state in [State.ARRIVED, State.WATCHING, State.REPLAYING]


## Anyone on a road can be watched: a walker, or an arrived player replaying.
func _watchable(r: Row) -> bool:
	return _walking(r) or r.state == State.REPLAYING


func _arrive(r: Row, now: float) -> void:
	r.state = State.ARRIVED
	r.current = 0
	_stop_watchers_of(r.peer_id)
	_check_all(now)


func _stop_watchers_of(peer_id: int) -> void:
	for w: Row in rows:
		if w.state == State.WATCHING and w.watching == peer_id:
			w.watching = 0
			w.voicing = -1
			w.state = State.ARRIVED


func _check_all(now: float) -> void:
	if together_at < 0.0 and all_arrived():
		together_at = now
