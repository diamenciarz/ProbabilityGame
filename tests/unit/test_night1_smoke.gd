extends GutTest
## Night 1 smoke in CI (docs/architecture.md, Night 1 smoke): the Kitchen Witch
## plays a solo Night 1 through the real menus with the batch bot. The full
## class and seed matrix is tools/night1_smoke.gd.

const BF := preload("res://tests/helpers/battle_fixture.gd")

var harness: Night1SmokeHarness


func before_each() -> void:
	harness = Night1SmokeHarness.new()
	add_child_autofree(harness)


func test_kitchen_witch_clears_night1_through_the_menus() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1)
	assert_eq(r["errors"], 0, "no script or engine errors: %s" % r["first_error"])
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["result"], "cleared")
	assert_eq(r["fights_won"], 4)
	assert_true((r["screens"] as Array).has("tallow_map"), "the map")
	assert_true((r["screens"] as Array).has("night_summary"), "the summary")
	assert_string_contains(String(r["citizens_shown"]), "Citizens brought home", "the summary shows citizens")
	var locked: Array = r["locked_before"]
	locked.sort()
	assert_eq(locked, ["notary_of_the_deep", "scrap_shepherd", "the_half_drowned", "underwriter"], "six classes open on a fresh save")
	assert_false((r["locked_after"] as Array).has("scrap_shepherd"), "a Night 1 win unlocks the Scrap Shepherd")
	var cards: Dictionary = r["cards"]
	assert_false(cards.is_empty(), "the deck was read")
	# A card counts as live when any seed saw it do something, the same rule
	# as the full matrix (Night1SmokeReport): a situational card such as
	# Boil-Over may get no chance in one seed's draws.
	var seen: Dictionary = {}
	for id: String in cards:
		seen[id] = bool(cards[id]["effect"])
	for extra_seed: int in [2, 3]:
		if seen.values().all(func(v: bool) -> bool: return v):
			break
		var more: Dictionary = harness.run_night(&"kitchen_witch", extra_seed)
		assert_eq(more["softlocks"], [], "no soft-lock, seed %d" % extra_seed)
		for id: String in more["cards"]:
			seen[id] = bool(seen.get(id, false)) or bool(more["cards"][id]["effect"])
	for id: String in seen:
		assert_true(bool(seen[id]), "%s did something" % id)


func test_a_lost_fight_can_be_retried_and_the_night_cleared() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1, true)
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["fights_lost"], 1)
	assert_eq(r["retries"], 1)
	assert_eq(r["result"], "cleared")
	assert_true((r["easings_offered"] as Array).has("steady_clock"), "the retry offers Steady Clock")
	var eased: Array = Night1SmokeReport.retry_easings(r)
	assert_false(eased.is_empty(), "the retried fights carry the Easings")
	for line: String in eased:
		assert_false(line.contains("did not"), line)


func test_a_lost_night_unlocks_nothing() -> void:
	var r: Dictionary = harness.run_night(&"kitchen_witch", 1, false, true)
	assert_eq(r["softlocks"], [], "no soft-lock")
	assert_eq(r["result"], "lost")
	assert_eq(r["unlocked_by_run"], [])
	assert_true((r["locked_after"] as Array).has("scrap_shepherd"), "a lost Night keeps the Scrap Shepherd locked")


func test_the_smoke_report_flags_dead_cards_and_stalls() -> void:
	var run: Dictionary = {
		"class": "stoker", "seed": 1, "result": "softlock", "fights_won": 1, "errors": 0, "first_error": "",
		"softlocks": ["1a: no fight progress for 30 s"], "unlocked_by_run": [], "citizens_shown": "", "locked_before": ["scrap_shepherd"], "locked_after": ["scrap_shepherd"],
		"cards": {"shovel": {"drawn": true, "playable": true, "played": 3, "effect": true}, "banked_coals": {"drawn": true, "playable": false, "played": 0, "effect": false}},
	}
	var ok_path: Dictionary = {"class": "stoker", "seed": 1, "result": "cleared", "retries": 1, "fights_lost": 1, "fights_won": 4, "softlocks": [], "errors": 0, "first_error": "", "unlocked_by_run": [], "summary_won": true, "easings_offered": [], "fight_modifiers": [], "locked_after": ["scrap_shepherd"], "citizens_shown": "Citizens brought home: 1"}
	var lost: Dictionary = ok_path.duplicate()
	lost["result"] = "lost"
	var report: Dictionary = Night1SmokeReport.build([run], ok_path, lost)
	var problems: String = "\n".join(PackedStringArray(report["problems"]))
	assert_string_contains(problems, "dead card: stoker banked_coals: never playable")
	assert_false(problems.contains("shovel"))
	assert_string_contains(problems, "soft-lock: stoker seed 1")
	assert_string_contains(problems, "exactly the 6 starter classes open on a fresh save fails")
	assert_string_contains(problems, "no Easing reached a fight after the retry")
	assert_string_contains(Night1SmokeReport.markdown(report), "| stoker |")


func test_the_harness_credits_riddle_the_grate_rerolls() -> void:
	# The smoke flagged Riddle as dead: its reroll is a DICE_ROLLED event, which
	# the harness only credited to LOAD_DIE cards. A forced roll carries its card.
	var dice: DiceGroupData = BF.dice_group([BF.die(["blank"])], 3.5)
	var c: ClassData = BF.hero_class([load("res://data/cards/riddle_the_grate.tres") as CardData], [], 0, dice, 30)
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	b._dice.roll_group(u, &"class_dice")
	harness._report = {"cards": {}}
	harness._scan_events(b)
	BF.act(b, BattleCommand.play(0, u.id, &"riddle_the_grate", u.id))
	harness._scan_events(b)
	var row: Dictionary = harness._report["cards"]["riddle_the_grate"]
	assert_eq(row["played"], 1)
	assert_true(bool(row["effect"]), "the reroll counts as Riddle's effect")
