extends GutTest
## Solo Night 1 from the main menu: intro, tides, the Chandlery, outro and the
## night summary (citizens, best moments, unlocks), and a forced loss followed
## by a retry with an Easing.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SLOT_PATH := "user://campaign_slot_1.json"

var app: MenuApp


func before_each() -> void:
	if FileAccess.file_exists(SLOT_PATH):
		DirAccess.remove_absolute(SLOT_PATH)
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_each() -> void:
	if FileAccess.file_exists(SLOT_PATH):
		DirAccess.remove_absolute(SLOT_PATH)
	Fixture.clean()


func _press(screen_node_name: String) -> void:
	var b: BaseButton = app.top().find_child(screen_node_name, true, false) as BaseButton
	assert_not_null(b, "button %s on %s" % [screen_node_name, app.top().name])
	if b != null:
		assert_false(b.disabled, "%s enabled" % screen_node_name)
		b.pressed.emit()


func _to_chart() -> void:
	_press("PlayButton")
	_press("Campaign")
	_press("Slot1")
	_press("PlayNight")
	assert_eq(app.top().name, "lobby")
	app.session.fight_seed = 11
	(app.top().get(&"ready_toggle") as CheckButton).button_pressed = true
	_press("Start")
	_press("kitchen_witch")
	_press("Confirm")
	assert_eq(app.top().name, "bag_pool")
	_press("Done")
	assert_eq(app.top().name, "story_intro")


func test_solo_night1_reaches_the_outro() -> void:
	_to_chart()
	assert_eq((app.top().find_child("PanelCount", true, false) as Label).text, "Panel 1 of 8")
	assert_not_null(app.top().find_child("StoryMusic", true, false), "the intro cue plays")
	app.top()._process(7.1)  # panel 1 is 7 s: it turns by itself
	assert_eq((app.top().find_child("PanelCount", true, false) as Label).text, "Panel 2 of 8")
	_press("Skip")
	assert_eq(app.top().name, "tallow_map")
	var seen: Dictionary = _play_night()
	assert_eq(app.top().name, "night_summary")
	assert_true(bool(seen[&"brinebloat"]), "Tide 2a fights Brinebloats")
	assert_true(bool(seen[&"toll_taker"]), "Tide 3a fights Toll-Takers")
	assert_true(bool(seen[&"old_gloam"]), "the boss fight is Old Gloam's three phases")
	assert_eq(app.session.fights_won, 4)
	assert_eq(app.session.buildings_saved, 4)
	_check_summary()
	_press("Continue")
	assert_eq(app.top().name, "lobby")


## The night summary of a won Night 1: citizens brought home, one best moment
## per fight, the Scrap Shepherd and the Half-Drowned's Seen entry.
func _check_summary() -> void:
	var summary: MenuScreen = app.top()
	var home: Label = summary.find_child("CitizensHome", true, false) as Label
	assert_not_null(home)
	assert_eq(home.text, "Citizens brought home: %d" % app.session.citizens_home)
	assert_gt(app.session.citizens_home, 0, "Night 1 has Drowned Citizens and Toll-Takers")
	var moments: Node = summary.find_child("Moments", true, false)
	assert_not_null(moments)
	assert_eq(moments.get_child_count(), 4, "one best moment per fight")
	for row: Dictionary in app.session.fight_moments:
		assert_ne(str(row["moment"]), "", str(row["fight"]))
	assert_true(app.session.unlocks_gained.has("class/scrap_shepherd"))
	assert_true(app.session.unlocks_gained.has("class/the_half_drowned"))
	var save: CampaignSave = CampaignSave.load_or_new(SLOT_PATH)
	assert_true(save.is_class_unlocked(&"scrap_shepherd"), "saved in the campaign")
	assert_true(save.codex_seen.has("class/the_half_drowned"))
	assert_true(app.codex.class_open(&"scrap_shepherd"))
	assert_eq(app.codex.state_of("class/the_half_drowned"), UnlockState.State.SEEN)


func test_a_forced_loss_offers_easings_and_retries_from_the_first_fight() -> void:
	_to_chart()
	_press("Skip")
	assert_eq(app.top().name, "tallow_map")
	# Win Lamp Quay, then lose Brewer's Steps on purpose.
	_press("Begin")
	_press("StartFight")
	assert_eq(_play_fight(), "win")
	_press("Continue")
	assert_eq(app.top().name, "tallow_map")
	_press("Begin")
	_press("StartFight")
	var fight := app.top() as FightScreen
	fight.session.battle._finish("loss")
	fight.finish()
	assert_eq(app.top().name, "fight_result")
	var result: MenuScreen = app.top()
	assert_not_null(result.find_child("EasingsUnlocked", true, false), "the first failure unlocks the Easings")
	var steady: CheckButton = result.find_child("Easing_steady_clock", true, false) as CheckButton
	var gentle: CheckButton = result.find_child("Easing_gentle_fire", true, false) as CheckButton
	assert_not_null(steady, "Steady Clock is offered")
	assert_not_null(gentle, "Gentle Fire is offered")
	assert_true(CampaignSave.load_or_new(SLOT_PATH).easings_unlocked, "saved before the retry")
	steady.button_pressed = true
	assert_eq(app.session.easings, [&"steady_clock"] as Array[StringName])
	_press("Retry")
	assert_eq(app.top().name, "tallow_map")
	assert_eq(app.session.campaign.node_index, 0, "the Night restarts from Lamp Quay")
	assert_eq(app.session.fights_won, 0)
	assert_eq(app.session.run_hp.start_hp(0), -1, "at full HP")
	var save: CampaignSave = CampaignSave.load_or_new(SLOT_PATH)
	assert_eq(save.node_index, 0)
	assert_eq(Array(save.easings), ["steady_clock"])
	_press("Begin")
	_press("StartFight")
	var again := app.top() as FightScreen
	assert_almost_eq(again.session.battle.effective_speed_percent(), 80.0, 0.01, "Steady Clock runs the retry at 80%")
	assert_eq(_play_fight(), "win")
	_press("Continue")
	_play_night()
	assert_eq(app.top().name, "night_summary")
	assert_eq(app.session.fights_won, 4, "the lost attempt does not count")
	_check_summary()
	_press("Continue")
	var lobby: MenuScreen = app.top()
	assert_eq(lobby.name, "lobby")
	assert_null(lobby.find_child("EasingsLocked", true, false), "the lobby offers the Easings from now on")


## Plays the Night from the chart to the night summary. A lost fight retries
## (from the first fight). Returns which Night 1 monsters were fought.
func _play_night() -> Dictionary:
	var losses := 0
	var steps := 0
	var seen: Dictionary = {&"brinebloat": false, &"toll_taker": false, &"old_gloam": false}
	while String(app.top().name) != "night_summary" and steps < 64:
		steps += 1
		var screen := String(app.top().name)
		if screen == "tallow_map":
			_press("Begin")
		elif screen == "deck_view":
			_press("StartFight")
		elif screen == "fight":
			var marked := _note_fight()
			for k: StringName in seen:
				seen[k] = bool(seen[k]) or bool(marked[k])
			var outcome := _play_fight()
			if outcome == "win":
				_press("Continue")
			else:
				losses += 1
				if losses >= 3:
					fail_test("Night 1 was lost 3 times (%s)" % outcome)
					return seen
				_press("Retry")
		elif screen == "story_intro":
			_press("Skip")
		else:
			fail_test("unexpected screen %s" % screen)
			return seen
	return seen


func _note_fight() -> Dictionary:
	var fight := app.top() as FightScreen
	var battle: Battle = fight.session.battle
	var marked: Dictionary = {}
	marked[&"brinebloat"] = false
	marked[&"toll_taker"] = false
	marked[&"old_gloam"] = false
	var ids: Array[StringName] = []
	for u: Unit in battle.monsters():
		if u.enemy != null:
			ids.append(u.enemy.id)
	for e: EnemyData in battle.pending_spawns():
		ids.append(e.id)
	marked[&"brinebloat"] = ids.has(&"brinebloat")
	marked[&"toll_taker"] = ids.has(&"toll_taker")
	if ids.has(&"old_gloam"):
		var enc: EncounterData = battle.setup.encounter
		assert_not_null(enc.boss)
		assert_eq(enc.boss.id, &"old_gloam")
		assert_eq(enc.boss.phases.size(), 3)
		assert_eq(battle.monsters()[0].enemy.phases.size(), 3)
		marked[&"old_gloam"] = true
	return marked


func _play_fight() -> String:
	var fight := app.top() as FightScreen
	assert_not_null(fight, "fight screen")
	fight.autoplay = FightAutoplay.new(fight, BotPolicy.new(fight.session.battle.rules, "batch"))
	var guard := 0
	while not fight.session.battle.ended and guard < 80:
		fight.run_ticks(300)
		guard += 1
	var outcome := fight.session.battle.outcome
	fight.finish()
	return outcome
