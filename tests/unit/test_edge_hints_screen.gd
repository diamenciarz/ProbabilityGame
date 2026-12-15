extends GutTest
## The fight screen runs one HintDirector for its own player: Night 1 lessons
## only in a campaign Night 1 fight, the Hints setting from Settings, and the
## hint drawn by HintView without touching the Battle.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_all() -> void:
	Fixture.clean()


func _class(id: String) -> ClassData:
	return load(FightRunner.CLASS_DIR.path_join(id + ".tres")) as ClassData


func _night1_fight() -> FightScreen:
	var run: CampaignRun = CampaignRun.start(NightContent.load_night(), SimRng.new(7))
	run.finish_intro()
	run.begin_from_map()
	app.session.campaign = run
	app.session.night = 1
	app.session.quick_fight = false
	return app.push(&"fight", {"class_data": _class("kitchen_witch"), "seed": 7}) as FightScreen


func test_night_one_fight_runs_lessons_from_its_first_tide() -> void:
	var screen: FightScreen = _night1_fight()
	assert_not_null(screen.hints)
	assert_true(screen.hints.lessons)
	assert_eq(screen.hints.tide, &"1a")
	assert_eq(screen.hints.tide_order[0], "1a")
	assert_eq(screen.hints.mode, HintDirector.MODE_NEW, "New only by default")
	assert_eq(screen.hints.profile, app.unlocks, "the local player's own profile")
	var before: String = BattleStateHash.of(screen.session.battle)
	var e: BattleEvent = BattleEvent.new()
	e.type = BattleEvent.Type.PARRIED
	e.target = screen.session.hero_id
	e.tick = screen.session.battle.tick
	screen.hints.on_event(e, screen.session.battle)
	screen.hints.update(screen.session.battle)
	screen._update_hint_view()
	assert_eq(BattleStateHash.of(screen.session.battle), before, "hints never touch the Battle")
	assert_true(screen.hint_view.box.visible)
	assert_eq(screen.hint_view.label.text, screen.hints.find(&"riposte").text)
	screen.hint_view.dismissed.emit()
	screen._update_hint_view()
	assert_false(screen.hint_view.box.visible, "a tap dismisses it")
	screen.run_ticks(300)
	assert_eq(screen.session.battle.events.filter(func(x: BattleEvent) -> bool: return x.type == BattleEvent.Type.COMMAND_REJECTED).size(), 0)


func test_quick_fight_has_no_lessons() -> void:
	app.session.quick_fight = true
	var screen: FightScreen = app.push(&"fight", {"class_data": _class("stoker"), "seed": 7}) as FightScreen
	assert_false(screen.hints.lessons)


func test_hints_off_in_settings() -> void:
	app.settings.set_value("gameplay", "hints", "Off")
	var screen: FightScreen = _night1_fight()
	screen.run_ticks(400)
	assert_eq(screen.hints.mode, HintDirector.MODE_OFF)
	assert_eq(screen.hints.shown_log.size(), 0)
	assert_false(screen.hint_view.box.visible)
