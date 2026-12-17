class_name GroupState
extends RefCounted
## One hero clock: Step, a dice group or a card group (core rules 3).
##
## Remaining cooldown is kept in hundredths of a tick so speed changes
## (Change-Ringing) stay exact integers.

const SCALE: int = 100

var id: StringName = &""
var remaining: int = 0
## Tick the group last became ready, or -1 while on cooldown.
var ready_since: int = 0
var idle_ticks: int = 0
var uses: int = 0
## Card-modifies-dice hooks for the next roll only.
var extra_dice: Array[DiceData] = []
var load_next: bool = false
## Faces the next roll shows instead of rolling, one label per die in order
## ("force_2", "ward_1"; scripted fights). Used once, then cleared.
var scripted_faces: PackedStringArray = PackedStringArray()
## The group has rolled and some of its faces are still unused (in the Tray or
## socketed). It is not ready, and its clock has not started.
var holding: bool = false
## Faces from this group's latest roll still in the Tray.
var pending_faces: int = 0
## Dice of the latest roll that show a Blank (dice rules 4.1). They count as
## used and never reroll by themselves; Riddle the Grate rerolls them.
var waiting: Array[DiceData] = []
## Bell index of the last Jackpot that skipped this bag's reload. -2 so the opening bell (-1) can skip once.
var jackpot_bell: int = -2
## The next cooldown is skipped (a Jackpot this group has not spent yet).
var skip_reload: bool = false


func _init(p_id: StringName) -> void:
	id = p_id


func is_ready() -> bool:
	return remaining <= 0 and not holding


## The roll is in the Tray. The clock stays at zero until every die is used or Blank.
func begin_hold(now: int) -> void:
	if ready_since >= 0:
		idle_ticks += now - ready_since
	ready_since = -1
	holding = true


## Starts a cooldown of `ticks` (whole ticks, already scaled by modifiers).
func start(ticks: int, now: int) -> void:
	holding = false
	pending_faces = 0
	skip_reload = false
	if ready_since >= 0:
		idle_ticks += now - ready_since
	ready_since = -1
	remaining = maxi(ticks, 0) * SCALE
	uses += 1
	if remaining <= 0:
		ready_since = now


## Removes up to `ticks` from the cooldown (Hasten, Resonance). Returns true if now ready.
func cut_ticks(ticks: int, now: int) -> bool:
	if remaining <= 0 or holding:
		return false
	remaining = maxi(remaining - ticks * SCALE, 0)
	if remaining == 0:
		ready_since = now
		return true
	return false


## Advances one tick at `speed_percent`. Returns true on the tick it becomes ready.
func advance(speed_percent: int, now: int) -> bool:
	if remaining <= 0 or holding:
		return false
	remaining = maxi(remaining - speed_percent, 0)
	if remaining == 0:
		ready_since = now
		return true
	return false


func reset(now: int) -> void:
	holding = false
	pending_faces = 0
	skip_reload = false
	remaining = 0
	if ready_since < 0:
		ready_since = now


## Idle time including the current ready spell, up to `now`.
func total_idle(now: int) -> int:
	return idle_ticks + (now - ready_since if ready_since >= 0 else 0)
