class_name SimClock
extends RefCounted
## Fixed-step simulation clock.
##
## The simulation never reads wall time. Whoever owns the sim (a scene, the
## network host, the headless sim_runner, a test) injects time by calling
## advance() with a real delta, or step() to move exactly one tick. Time is
## tracked as an integer tick count so it never drifts.

const DEFAULT_TICK_RATE: int = 30

## Ticks per simulated second.
var tick_rate: int
## Ticks elapsed since the clock started.
var tick: int = 0

## While paused, step() and advance() do nothing, so every timer measured
## in ticks (cooldowns, Bells, telegraphs, Tray faces, durations) freezes.
var paused: bool = false

var _accumulator: float = 0.0


func _init(p_tick_rate: int = DEFAULT_TICK_RATE) -> void:
	assert(p_tick_rate > 0, "tick_rate must be positive")
	tick_rate = p_tick_rate


## Length of one tick in seconds.
func step_seconds() -> float:
	return 1.0 / float(tick_rate)


## Simulated seconds elapsed.
func time_seconds() -> float:
	return float(tick) / float(tick_rate)


## Advances exactly one tick. Returns false (and does nothing) while paused.
func step() -> bool:
	if paused:
		return false
	tick += 1
	return true


func pause() -> void:
	paused = true
	_accumulator = 0.0


func resume() -> void:
	paused = false


## Adds real elapsed time and returns how many whole ticks it produced.
## The caller runs the sim once per returned tick. Leftover time carries over.
func advance(delta_seconds: float) -> int:
	assert(delta_seconds >= 0.0, "delta must not be negative")
	if paused:
		return 0
	_accumulator += delta_seconds
	var step_len: float = step_seconds()
	var steps: int = 0
	# Small epsilon so 1/tick_rate deltas don't lose a tick to float rounding.
	while _accumulator + 1e-9 >= step_len:
		_accumulator -= step_len
		steps += 1
	tick += steps
	return steps


## Converts seconds to ticks (rounded to the nearest tick).
func seconds_to_ticks(seconds: float) -> int:
	return roundi(seconds * float(tick_rate))


func reset() -> void:
	tick = 0
	paused = false
	_accumulator = 0.0
