extends GutTest


func test_starts_at_zero() -> void:
	var clock: SimClock = SimClock.new(30)
	assert_eq(clock.tick, 0)
	assert_eq(clock.time_seconds(), 0.0)


func test_step_advances_one_tick() -> void:
	var clock: SimClock = SimClock.new(20)
	clock.step()
	clock.step()
	assert_eq(clock.tick, 2)
	assert_almost_eq(clock.time_seconds(), 0.1, 0.0001)


func test_advance_returns_whole_steps_and_carries_remainder() -> void:
	var clock: SimClock = SimClock.new(10)
	assert_eq(clock.advance(0.25), 2)
	assert_eq(clock.advance(0.04), 0)
	assert_eq(clock.advance(0.01), 1)
	assert_eq(clock.tick, 3)


func test_frame_deltas_do_not_drift() -> void:
	var clock: SimClock = SimClock.new(30)
	var total: int = 0
	for i: int in 600:
		total += clock.advance(1.0 / 60.0)
	assert_eq(total, 300)
	assert_eq(clock.tick, 300)


func test_same_deltas_give_same_ticks() -> void:
	var deltas: Array[float] = [0.016, 0.033, 0.2, 0.0, 0.051, 0.5]
	var a: SimClock = SimClock.new()
	var b: SimClock = SimClock.new()
	for d: float in deltas:
		assert_eq(a.advance(d), b.advance(d))
	assert_eq(a.tick, b.tick)


func test_seconds_to_ticks() -> void:
	var clock: SimClock = SimClock.new(30)
	assert_eq(clock.seconds_to_ticks(1.5), 45)


func test_reset() -> void:
	var clock: SimClock = SimClock.new()
	clock.advance(1.0)
	clock.reset()
	assert_eq(clock.tick, 0)
	assert_eq(clock.advance(0.0), 0)
