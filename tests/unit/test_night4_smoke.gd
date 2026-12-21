extends GutTest
## Night 4 smoke in CI (docs/architecture.md, Night smoke): the Kitchen Witch
## plays a solo Night 4, the Foundry Locks, through the real menus with the
## batch bot, from a campaign save with Nights 1 to 3 cleared. The full class
## and seed matrix is tools/night4_smoke.gd.

var harness: Night1SmokeHarness


func before_each() -> void:
	harness = Night1SmokeHarness.new()
	harness.night = 4
	add_child_autofree(harness)


func test_kitchen_witch_clears_night4_through_the_menus() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1)
	assert_eq(r["errors"], 0, "no script or engine errors: %s" % r["first_error"])
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["result"], "cleared")
	assert_eq(r["fights_won"], 4, "the Pouring Yard, the Lock Gates, the Kiln Floor and the Unrung")
	for screen: String in ["story_intro", "tallow_map", "fight", "night_summary"]:
		assert_true((r["screens"] as Array).has(screen), screen)
	var locked: Array = r["locked_before"]
	locked.sort()
	assert_eq(locked, ["the_half_drowned"], "Nights 1 to 3 cleared: only the Half-Drowned is still locked")
	assert_false((r["locked_after"] as Array).has("the_half_drowned"), "a Night 4 win unlocks the Half-Drowned")
	assert_eq(r["unlocked_by_run"], ["the_half_drowned"])


func test_a_lost_night4_unlocks_nothing() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1, false, true)
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["errors"], 0, "no script or engine errors: %s" % r["first_error"])
	assert_eq(r["result"], "lost")
	assert_eq(r["unlocked_by_run"], [])
	assert_true((r["locked_after"] as Array).has("the_half_drowned"))


func test_the_report_checks_the_night4_unlock() -> void:
	var run: Dictionary = {
		"class": "stoker", "seed": 1, "result": "cleared", "fights_won": 4, "errors": 0, "first_error": "",
		"softlocks": [], "unlocked_by_run": ["the_half_drowned"], "citizens_shown": "Citizens brought home: 2",
		"locked_before": ["the_half_drowned"], "locked_after": [],
		"cards": {}, "retries": 1, "fights_lost": 1, "easings_offered": [], "fight_modifiers": [], "summary_won": true,
	}
	var lost: Dictionary = {"class": "stoker", "seed": 1, "result": "lost", "retries": 0, "fights_lost": 1, "fights_won": 0, "softlocks": [], "errors": 0, "first_error": "", "unlocked_by_run": [], "summary_won": false, "easings_offered": [], "fight_modifiers": [], "locked_after": ["the_half_drowned"], "citizens_shown": ""}
	var report: Dictionary = Night1SmokeReport.build([run], run, lost, 4)
	var checks: PackedStringArray = PackedStringArray()
	for u: Dictionary in report["unlocks"]:
		checks.append("%s=%s" % [u["check"], u["ok"]])
	var text: String = "\n".join(checks)
	assert_string_contains(text, "exactly the 9 classes open on a save with Nights 1 to 3 cleared=true")
	assert_string_contains(text, "a Night 4 win unlocks the_half_drowned (stoker seed 1)=true")
	assert_string_contains(text, "the_half_drowned still locked after a lost Night (stoker seed 1)=true")
