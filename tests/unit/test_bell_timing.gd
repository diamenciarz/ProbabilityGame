extends GutTest
## The Bell is 5 s at 100% game speed; intent delays follow from it.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func test_bell_is_five_seconds() -> void:
	var r: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	assert_eq(r.bell_seconds, 5.0)
	assert_eq(r.half_bell_seconds, 2.5)
	assert_eq(RulesData.new().bell_seconds, 5.0, "the script default matches the data file")
	assert_eq(RulesData.new().half_bell_seconds, 2.5, "the script default matches the data file")


func test_intent_delays_are_snap_standard_slow() -> void:
	var r: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	var snap: float = r.half_bell_seconds
	var standard: float = r.bell_seconds * float(r.standard_delay_bells)
	var slow: float = r.bell_seconds * float(r.slow_delay_bells)
	assert_eq(snap, 2.5, "Snap")
	assert_eq(standard, 5.0, "Standard")
	assert_eq(slow, 10.0, "Slow")


func test_battle_ticks_follow_the_rules() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	assert_eq(b.bell_ticks, 150, "5 s at 30 ticks per second")
	assert_eq(b.half_ticks, 75, "2.5 s at 30 ticks per second")
