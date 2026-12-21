extends GutTest
## Night 5 smoke in CI (docs/architecture.md, Night smoke): the Kitchen Witch
## plays a solo Night 5, the Constant, through the real menus with the batch
## bot, from a campaign save with Nights 1 to 4 cleared.

var harness: Night1SmokeHarness


func before_each() -> void:
	harness = Night1SmokeHarness.new()
	harness.night = 5
	add_child_autofree(harness)


func test_kitchen_witch_clears_night5_through_the_menus() -> void:
	# Seed 10 is a Kitchen Witch clear of the Constant through the menus.
	var r: Dictionary = harness.run_night(&"kitchen_witch", 10)
	assert_eq(r["errors"], 0, "no script or engine errors: %s" % r["first_error"])
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["result"], "cleared")
	assert_eq(r["fights_won"], 5, "four fights and the Precentor")
	for screen: String in ["story_intro", "tallow_map", "fight", "night_summary"]:
		assert_true((r["screens"] as Array).has(screen), screen)
	assert_eq(r["locked_before"], [], "Nights 1 to 4 cleared: every class is open")
	assert_eq(r["unlocked_by_run"], [], "Night 5 unlocks no class")


func test_a_lost_night5_unlocks_nothing() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1, false, true)
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["errors"], 0, "no script or engine errors: %s" % r["first_error"])
	assert_eq(r["result"], "lost")
	assert_eq(r["unlocked_by_run"], [])


func test_the_report_checks_the_night5_unlock() -> void:
	var run: Dictionary = {
		"class": "kitchen_witch", "seed": 1, "result": "cleared", "fights_won": 5, "errors": 0, "first_error": "",
		"softlocks": [], "unlocked_by_run": [], "citizens_shown": "Citizens brought home: 2",
		"locked_before": [], "locked_after": [],
		"cards": {}, "retries": 1, "fights_lost": 1, "easings_offered": [], "fight_modifiers": [], "summary_won": true,
	}
	var lost: Dictionary = {"class": "kitchen_witch", "seed": 1, "result": "lost", "retries": 0, "fights_lost": 1, "fights_won": 0, "softlocks": [], "errors": 0, "first_error": "", "unlocked_by_run": [], "summary_won": false, "easings_offered": [], "fight_modifiers": [], "locked_after": [], "citizens_shown": ""}
	var report: Dictionary = Night1SmokeReport.build([run], run, lost, 5)
	var checks: PackedStringArray = PackedStringArray()
	for u: Dictionary in report["unlocks"]:
		checks.append("%s=%s" % [u["check"], u["ok"]])
	var text: String = "\n".join(checks)
	assert_string_contains(text, "Night 5 opens no class=true")
	assert_string_contains(text, "a Night 5 win unlocks no class=true")
