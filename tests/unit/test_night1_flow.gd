extends GutTest
## Solo Night 1 from the main menu: intro, tides, the Chandlery, outro.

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


func test_solo_night1_reaches_the_outro() -> void:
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
	assert_eq((app.top().find_child("PanelCount", true, false) as Label).text, "Panel 1 of 8")
	assert_not_null(app.top().find_child("StoryMusic", true, false), "the intro cue plays")
	app.top()._process(7.1)  # panel 1 is 7 s: it turns by itself
	assert_eq((app.top().find_child("PanelCount", true, false) as Label).text, "Panel 2 of 8")
	_press("Skip")
	assert_eq(app.top().name, "tallow_map")
	var losses := 0
	var steps := 0
	var saw_bloat := false
	var saw_toll := false
	var saw_gloam := false
	while String(app.top().name) != "night_summary" and steps < 48:
		steps += 1
		var screen := String(app.top().name)
		if screen == "tallow_map":
			_press("Begin")
		elif screen == "deck_view":
			_press("StartFight")
		elif screen == "fight":
			var marked := _note_fight()
			saw_bloat = saw_bloat or bool(marked[&"brinebloat"])
			saw_toll = saw_toll or bool(marked[&"toll_taker"])
			saw_gloam = saw_gloam or bool(marked[&"old_gloam"])
			var outcome := _play_fight()
			if outcome == "win":
				losses = 0
				_press("Continue")
			else:
				losses += 1
				if losses >= 3:
					fail_test("a tide did not end (%s)" % outcome)
					return
				_press("Retry")
		elif screen == "story_intro":
			_press("Skip")
		else:
			fail_test("unexpected screen %s" % screen)
	assert_eq(app.top().name, "night_summary")
	assert_true(saw_bloat, "Tide 2a fights Brinebloats")
	assert_true(saw_toll, "Tide 3a fights Toll-Takers")
	assert_true(saw_gloam, "the boss fight is Old Gloam's three phases")
	assert_eq(app.session.fights_won, 4)
	assert_eq(app.session.buildings_saved, 4)
	_press("Continue")
	assert_eq(app.top().name, "lobby")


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
