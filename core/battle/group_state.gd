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
var extra_elements: Array[StringName] = []
var load_next: bool = false
## Exhaust: dice attuned to these elements sit out the next roll.
var exhausted: Array[StringName] = []
## A bag has rolled and still has faces in the Tray. It is not ready, and its clock has not started.
var holding: bool = false
## Faces from this bag still in the Tray.
var pending_faces: int = 0
## Bell index of the last Jackpot that skipped this bag's reload. -2 so the opening bell (-1) can skip once.
var jackpot_bell: int = -2
## The next reload is skipped (a Jackpot this bag has not spent yet).
var skip_reload: bool = false


func _init(p_id: StringName) -> void:
	id = p_id


func is_ready() -> bool:
	return remaining <= 0 and not holding


## The roll is in the Tray. The clock stays at zero until the last face leaves.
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


## Adds whole ticks to the current cooldown (Backlash).
func add_ticks(ticks: int, now: int) -> void:
	if remaining <= 0:
		if ready_since >= 0:
			idle_ticks += now - ready_since
		ready_since = -1
	remaining += ticks * SCALE


## Keeps the clock locked for at least `ticks` (Jam). Returns true if it
## changed anything.
func lock_at_least(ticks: int, now: int) -> bool:
	if remaining >= ticks * SCALE:
		return false
	if remaining <= 0 and ready_since >= 0:
		idle_ticks += now - ready_since
	ready_since = -1
	remaining = ticks * SCALE
	return true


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
