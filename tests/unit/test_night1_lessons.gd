extends GutTest
## Night 1 lessons layer (first-night.md 2.1 to 2.4, menus.md Lobby): each
## tide's standard mix as data, class lessons as data, the profile's record of
## a cleared Night 1, and Skip lessons (who sees it, what it changes, and the
## host's say in multiplayer).

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const LESSON_TIDES: PackedStringArray = ["1a", "1b", "2a", "2b", "3a", "3b"]
const PROFILE_PATH: String = "user://gut_night1_lessons.tres"

var app: MenuApp


func after_each() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		DirAccess.remove_absolute(PROFILE_PATH)
	Fixture.clean()


func _content() -> NightContent:
	return NightContent.load_night()


func _threat(content: NightContent, ids: PackedStringArray, counts: PackedInt32Array) -> int:
	var total: int = 0
	for i: int in ids.size():
		var e: EnemyData = content.resolve_enemy(StringName(ids[i]))
		total += e.threat * (counts[i] if i < counts.size() else 1)
	return total


func _ids(list: Array[EnemyData]) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: EnemyData in list:
		if not out.has(e.id):
			out.append(e.id)
	return out


func _fight_run(skip: bool) -> CampaignRun:
	var run: CampaignRun = CampaignRun.start(_content(), SimRng.new(7))
	run.skip_lessons = skip
	run.finish_intro()
	run.begin_from_map()
	return run


# --- Data: standard mixes and class lessons ---------------------------------------


func test_every_lesson_tide_has_a_standard_mix_of_the_same_threat() -> void:
	var content: NightContent = _content()
	for id: String in LESSON_TIDES:
		var tide: TideData = content.night.tides.tide(StringName(id))
		assert_false(tide.standard_enemy_ids.is_empty(), "%s has a standard mix" % id)
		assert_eq(tide.standard_counts.size(), tide.standard_enemy_ids.size(), "%s counts match ids" % id)
		for e: String in tide.standard_enemy_ids:
			assert_not_null(content.resolve_enemy(StringName(e)), "%s: %s resolves" % [id, e])
		assert_eq(_threat(content, tide.standard_enemy_ids, tide.standard_counts), tide.threat, "%s standard mix keeps the tide's threat" % id)
		assert_eq(_threat(content, tide.enemy_ids, tide.counts), tide.threat, "%s lesson mix matches its threat" % id)
	var boss: TideData = content.night.tides.tide(&"boss")
	assert_true(boss.standard_enemy_ids.is_empty(), "the boss is the boss either way")
	assert_eq(boss.mix_ids(true), boss.enemy_ids)


func test_class_lessons_are_hint_rows_for_tide_3b() -> void:
	var classes: Array[StringName] = []
	for c: ClassData in FightRunner.class_registry():
		classes.append(c.id)
	var lessons: Array[StringName] = []
	for h: HintData in HintDirector.load_all():
		if h.class_id == &"":
			continue
		assert_true(classes.has(h.class_id), "%s names a real class" % h.id)
		assert_eq(h.from_tide, &"3b", "%s is a tide 3b class lesson" % h.id)
		assert_eq(String(h.lesson), "class_" + String(h.class_id), "%s writes class_<id> to lessons_done" % h.id)
		lessons.append(h.class_id)
	assert_true(lessons.has(&"kitchen_witch"))
	assert_true(lessons.has(&"stoker"))


# --- CampaignRun: lesson or standard mix --------------------------------------------


func test_lessons_use_the_lesson_mix_and_skip_uses_the_standard_mix() -> void:
	var taught: EncounterData = _fight_run(false).current_encounter()
	assert_eq(_ids(taught.enemies), [&"spawnling"] as Array[StringName], "1a teaches with Spawnlings only")
	assert_eq(taught.counts, PackedInt32Array([4]))
	var run: CampaignRun = _fight_run(true)
	var skipped: EncounterData = run.current_encounter()
	var tide: TideData = run.current_tide()
	assert_eq(skipped.counts, tide.standard_counts)
	assert_true(_ids(skipped.enemies).has(&"drowned_citizen"), "1a standard mix")
	assert_eq(skipped.next_waves.size(), 1)
	var wave_1b: TideData = run.node_tides()[1]
	assert_eq(skipped.next_waves[0].counts, wave_1b.standard_counts, "later waves use their standard mix too")
	assert_true(run.lessons_on() == false)


func test_skip_lessons_survives_a_restart() -> void:
	var run: CampaignRun = _fight_run(true)
	run.on_tide_lost()
	run.restart_night()
	assert_true(run.skip_lessons)


func test_skip_lessons_available_only_on_night_1_when_everyone_cleared_it() -> void:
	assert_true(CampaignRun.skip_lessons_available(1, [true] as Array[bool]))
	assert_true(CampaignRun.skip_lessons_available(1, [true, true, true] as Array[bool]))
	assert_false(CampaignRun.skip_lessons_available(1, [true, false] as Array[bool]), "one new player keeps the lessons")
	assert_false(CampaignRun.skip_lessons_available(1, [false] as Array[bool]))
	assert_false(CampaignRun.skip_lessons_available(2, [true] as Array[bool]), "only Night 1 has lessons")
	assert_false(CampaignRun.skip_lessons_available(1, [] as Array[bool]))


# --- Profile and save -------------------------------------------------------------


func test_profile_records_cleared_nights() -> void:
	var p: UnlockState = UnlockState.new()
	assert_false(p.has_cleared(1))
	p.mark_cleared(1)
	p.mark_cleared(1)
	assert_eq(p.nights_cleared, [1] as Array[int])
	assert_eq(p.save_to(PROFILE_PATH), OK)
	assert_true(UnlockState.load_or_new(PROFILE_PATH).has_cleared(1))


func test_night_summary_win_marks_the_profile() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.mode = MenuSession.Mode.CAMPAIGN
	app.session.night = 1
	app.push(&"night_summary", {"won": false})
	assert_false(app.unlocks.has_cleared(1), "a lost Night is not cleared")
	app.push(&"night_summary", {"won": true})
	assert_true(app.unlocks.has_cleared(1))


func test_campaign_save_keeps_skip_lessons() -> void:
	var save: CampaignSave = CampaignSave.new()
	assert_false(save.skip_lessons)
	save.skip_lessons = true
	assert_true(CampaignSave.from_dict(save.to_dict()).skip_lessons)
	var old: Dictionary = save.to_dict()
	(old["difficulty"] as Dictionary).erase("skip_lessons")
	assert_false(CampaignSave.from_dict(old).skip_lessons, "an older save loads with lessons on")


func test_net_setup_builds_standard_mixes_from_the_save() -> void:
	var save: CampaignSave = CampaignSave.new(BagCatalog.scan(), NightList.load_default())
	var lessons: Battle = NetFightSetup.build([&"stoker"] as Array[StringName], 11, save, 0)
	save.skip_lessons = true
	var standard: Battle = NetFightSetup.build([&"stoker"] as Array[StringName], 11, save, 0)
	assert_false(_fight_has(lessons, &"drowned_citizen"), "Lamp Quay 1a teaches with Spawnlings only")
	assert_true(_fight_has(standard, &"drowned_citizen"), "Skip lessons builds the standard mix on every peer")


func _fight_has(b: Battle, enemy_id: StringName) -> bool:
	for u: Unit in b.monsters():
		if u.enemy != null and u.enemy.id == enemy_id:
			return true
	for s: Battle.Spawn in b._spawn_queue:
		if s.enemy.id == enemy_id:
			return true
	return false


# --- Lobby: who sees Skip lessons ----------------------------------------------------


func _lobby(cleared: bool, night: int = 1) -> MenuScreen:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	if cleared:
		app.unlocks.mark_cleared(1)
	var s: MenuSession = app.session
	s.mode = MenuSession.Mode.CAMPAIGN
	s.night = night
	s.hosting = true
	s.save = CampaignSave.new()
	s.campaign = CampaignRun.start(_content(), SimRng.new(3))
	s.start_lobby("Ada")
	return app.push(&"lobby")


func test_lobby_shows_skip_lessons_when_every_profile_cleared_night_1() -> void:
	var lobby: MenuScreen = _lobby(true)
	var toggle: CheckButton = lobby.get(&"skip_toggle") as CheckButton
	assert_true(toggle.visible)
	assert_false(toggle.button_pressed, "lessons stay on until the host picks Skip")
	toggle.button_pressed = true
	assert_true(app.session.campaign.skip_lessons)
	assert_true(app.session.save.skip_lessons)


func test_lobby_hides_skip_lessons_for_a_profile_that_has_not_cleared_night_1() -> void:
	var lobby: MenuScreen = _lobby(false)
	assert_false((lobby.get(&"skip_toggle") as CheckButton).visible)


func test_lobby_hides_skip_lessons_when_another_player_has_not_cleared() -> void:
	var lobby: MenuScreen = _lobby(true)
	var toggle: CheckButton = lobby.get(&"skip_toggle") as CheckButton
	toggle.button_pressed = true
	app.session.players.append({"name": "Bo", "class_id": &"", "ready": false, "ping": 0, "local": false})
	lobby.call(&"_refresh")
	assert_false(toggle.visible)
	assert_false(app.session.campaign.skip_lessons, "a new player turns the lessons back on")
	app.session.players[1]["cleared_night1"] = true
	lobby.call(&"_refresh")
	assert_true(toggle.visible)


func test_lobby_hides_skip_lessons_on_later_nights() -> void:
	var lobby: MenuScreen = _lobby(true, 2)
	assert_false((lobby.get(&"skip_toggle") as CheckButton).visible)


# --- Multiplayer: the host decides, a new player turns it off --------------------------


func test_lobby_room_skip_lessons_needs_every_player_cleared() -> void:
	var room: LobbyRoom = LobbyRoom.new()
	autofree(room)
	room.local_cleared_night1 = true
	room.campaign = CampaignSave.new()
	room.open_as_host()
	assert_true(room.set_skip_lessons(true))
	assert_true(room.campaign.skip_lessons)
	room.state.add_player(2, "Bo")
	room._publish()
	assert_false(room.campaign.skip_lessons, "a player who has not cleared Night 1 turns it off")
	assert_false(room.set_skip_lessons(true))
	room.state.set_cleared_night1(2, true)
	assert_true(room.set_skip_lessons(true))


func test_roster_snapshot_carries_cleared_night1() -> void:
	var a: LobbyState = LobbyState.new()
	a.add_player(1, "Ada")
	a.add_player(2, "Bo")
	a.set_cleared_night1(2, true)
	var b: LobbyState = LobbyState.new()
	b.apply_snapshot(a.snapshot())
	assert_eq(b.cleared_night1_flags(), [false, true] as Array[bool])


func test_clients_take_skip_lessons_from_the_host_run() -> void:
	var host: MenuSession = MenuSession.new()
	host.night = 1
	host.campaign = _fight_run(true)
	host.campaign.set_meta(&"night", 1)
	var client: MenuSession = MenuSession.new()
	NetFlow.apply_run_state(client, NetFlow.run_state(host))
	assert_not_null(client.campaign)
	assert_true(client.campaign.skip_lessons)


# --- Fight screen: no lesson hints, standard mixes ---------------------------------------


func _night1_fight(skip: bool) -> FightScreen:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.campaign = _fight_run(skip)
	app.session.night = 1
	app.session.quick_fight = false
	var cls: ClassData = load(FightRunner.CLASS_DIR.path_join("kitchen_witch.tres")) as ClassData
	return app.push(&"fight", {"class_data": cls, "seed": 7}) as FightScreen


func test_skip_lessons_fight_has_no_lesson_hints_and_the_standard_mix() -> void:
	var screen: FightScreen = _night1_fight(true)
	assert_false(screen.hints.lessons, "no lesson hints")
	assert_true(_fight_has(screen.session.battle, &"drowned_citizen"), "1a's standard mix")
	screen.run_ticks(300)
	for id: StringName in screen.hints.shown_log:
		assert_true(screen.hints.find(id).reactive, "only reactive hints can show: %s" % id)


func test_lessons_fight_keeps_lesson_hints_and_the_lesson_mix() -> void:
	var screen: FightScreen = _night1_fight(false)
	assert_true(screen.hints.lessons)
	assert_false(_fight_has(screen.session.battle, &"drowned_citizen"))
