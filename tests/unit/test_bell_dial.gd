extends GutTest
## The Bell bar is remaining time over the Bell period: empty when the next
## ring is due, half way through, and full just after a ring. The period
## comes from RulesData through the simulation clock.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func test_fill_fraction_is_empty_midway_and_full_after_the_ring() -> void:
	for seconds: float in [4.0, 5.0]:
		var rules: RulesData = BF.rules()
		rules.bell_seconds = seconds
		rules.half_bell_seconds = seconds * 0.5
		var b: Battle = BF.make([BF.hero_class()], 1, null, rules)
		var period: int = BellDial.period_ticks(b.rules, b.clock)
		assert_eq(period, b.clock.seconds_to_ticks(rules.bell_seconds), "period follows %s s" % str(seconds))
		assert_eq(period, b.bell_ticks, "the fight uses that period")
		b.bell_index = 0
		b.last_bell_tick = 0
		b.next_bell_tick = period
		b.clock.tick = period
		assert_almost_eq(BellDial.fraction_for(b), 0.0, 0.000001, "empty when the ring is due")
		b.clock.tick = period / 2
		assert_almost_eq(BellDial.fraction_for(b), 0.5, 0.000001, "half at mid swing of the period")
		b.clock.tick = 0
		assert_almost_eq(BellDial.fraction_for(b), 1.0, 0.000001, "full just after the ring")


func test_the_bar_keeps_no_count_and_no_time() -> void:
	var dial: BellDial = BellDial.new()
	dial.show_state(1.0)
	assert_almost_eq(dial.fraction, 1.0, 0.000001)
	assert_eq(dial.get_child_count(), 0, "no caption under the bar")
	dial.free()
