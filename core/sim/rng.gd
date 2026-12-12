class_name SimRng
extends RefCounted
## Seeded random number source for the simulation.
##
## All randomness in core/ goes through one of these so a fight replays
## identically from the same seed. Never call the global randi()/randf() in core.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _seed: int


func _init(p_seed: int = 0) -> void:
	reseed(p_seed)


func reseed(p_seed: int) -> void:
	_seed = p_seed
	_rng.seed = p_seed


func get_seed() -> int:
	return _seed


## Opaque state, for snapshots. Restoring it continues the same sequence.
func get_state() -> int:
	return _rng.state


func set_state(state: int) -> void:
	_rng.state = state


func next_int() -> int:
	return _rng.randi()


## Inclusive range.
func range_int(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## Float in [0, 1].
func next_float() -> float:
	return _rng.randf()


## Rolls one die with the given number of sides, 1..sides.
func roll(sides: int) -> int:
	assert(sides > 0, "a die needs at least one side")
	return _rng.randi_range(1, sides)


## Picks a uniformly random index into an array of the given size.
func pick_index(size: int) -> int:
	assert(size > 0, "cannot pick from an empty collection")
	return _rng.randi_range(0, size - 1)


## Derives an independent child stream, e.g. one per fight in a batch.
func fork() -> SimRng:
	return SimRng.new(next_int())
