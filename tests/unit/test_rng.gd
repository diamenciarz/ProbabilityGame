extends GutTest


func _sequence(rng: SimRng, n: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in n:
		out.append(rng.next_int())
	return out


func test_same_seed_same_sequence() -> void:
	assert_eq(_sequence(SimRng.new(12345), 100), _sequence(SimRng.new(12345), 100))


func test_different_seed_different_sequence() -> void:
	assert_ne(_sequence(SimRng.new(1), 20), _sequence(SimRng.new(2), 20))


func test_reseed_restarts_sequence() -> void:
	var rng: SimRng = SimRng.new(99)
	var first: Array[int] = _sequence(rng, 10)
	rng.reseed(99)
	assert_eq(_sequence(rng, 10), first)


func test_state_round_trip() -> void:
	var rng: SimRng = SimRng.new(7)
	_sequence(rng, 5)
	var state: int = rng.get_state()
	var expected: Array[int] = _sequence(rng, 10)
	rng.set_state(state)
	assert_eq(_sequence(rng, 10), expected)


func test_roll_in_range_and_deterministic() -> void:
	var a: SimRng = SimRng.new(42)
	var b: SimRng = SimRng.new(42)
	for i: int in 500:
		var v: int = a.roll(6)
		assert_between(v, 1, 6)
		assert_eq(v, b.roll(6))


func test_fork_is_deterministic() -> void:
	var a: SimRng = SimRng.new(5).fork()
	var b: SimRng = SimRng.new(5).fork()
	assert_eq(_sequence(a, 20), _sequence(b, 20))


func test_fight_batch_is_deterministic() -> void:
	var first: Dictionary = FightRunner.run_batch(5, 2024)
	var second: Dictionary = FightRunner.run_batch(5, 2024)
	assert_eq(JSON.stringify(first), JSON.stringify(second))
	assert_ne(JSON.stringify(first), JSON.stringify(FightRunner.run_batch(5, 2025)))
	var results: Array = first["results"]
	assert_eq(results.size(), 5)
