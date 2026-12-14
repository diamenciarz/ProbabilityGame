extends GutTest
## Night 1 campaign gaps (docs/campaign/first-night.md 3.2 and 3.7, class
## overview Campaign roster, core rules 12.3): class unlocks and Codex Seen
## entries in the campaign save, the night summary's citizens and best
## moments, and the retry screen's Easings.

const BF: GDScript = preload("res://tests/helpers/battle_fixture.gd")
const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SAVE_PATH: String = "user://gut_night1_gaps.json"

const OPEN_FROM_START: Array[StringName] = [&"kitchen_witch", &"stoker", &"lockkeeper", &"affineur", &"lamplighter", &"bellringer"]
## Night that opens each campaign-locked class.
const JOINS: Dictionary = {&"scrap_shepherd": 1, &"underwriter": 2, &"notary_of_the_deep": 3, &"the_half_drowned": 4}

var _nights: NightList
var _catalog: BagCatalog


func before_all() -> void:
	_nights = NightList.load_default()
	_catalog = BagCatalog.scan()


func after_each() -> void:
	for p: String in [SAVE_PATH, SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Fixture.clean()


func _save() -> CampaignSave:
	return CampaignSave.new(_catalog, _nights)


func _codex(save: CampaignSave) -> CodexIndex:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	if save != null:
		index.campaigns = [save] as Array[CampaignSave]
	return index


# --- Item 2: the Scrap Shepherd unlocks when Night 1 is won -----------------------

func test_winning_night_1_opens_the_scrap_shepherd() -> void:
	var save: CampaignSave = _save()
	var codex: CodexIndex = _codex(save)
	assert_false(codex.class_open(&"scrap_shepherd"), "locked before Night 1 is won")
	assert_eq(codex.state_of("class/scrap_shepherd"), UnlockState.State.LOCKED)
	assert_eq(codex.get_entry("class/scrap_shepherd").unlock_hint, "Joins when Night 1, The Tallow Reach, is won")
	save.finish_night(1, false)
	assert_false(save.is_class_unlocked(&"scrap_shepherd"), "a lost Night opens nothing")
	assert_true(save.record_clear(1))
	assert_true(save.is_class_unlocked(&"scrap_shepherd"))
	assert_true(codex.class_open(&"scrap_shepherd"))
	assert_eq(codex.state_of("class/scrap_shepherd"), UnlockState.State.KNOWN)
	var card: CardData = (codex.find_class(&"scrap_shepherd") as ClassData).deck[0]
	assert_eq(codex.state_of("card/" + card.id), UnlockState.State.KNOWN, "its cards come with it")
	assert_true(save.record_clear(1), "a replay")
	assert_eq(Array(save.classes_unlocked).count("scrap_shepherd"), 1, "a replay adds nothing twice")


func test_the_unlock_survives_a_save_and_load() -> void:
	var save: CampaignSave = _save()
	save.record_clear(1)
	assert_eq(save.save_to(SAVE_PATH), OK)
	var back: CampaignSave = CampaignSave.load_or_new(SAVE_PATH, _catalog, _nights)
	assert_eq(back.status, CampaignSave.Status.LOADED)
	assert_true(back.is_class_unlocked(&"scrap_shepherd"))
	assert_true(back.codex_seen.has("class/the_half_drowned"))
	assert_true(back.same_as(save))


# --- Item 3: the Codex gets a Seen entry for the Half-Drowned ---------------------

func test_night_1_makes_the_half_drowned_seen_but_not_playable() -> void:
	var save: CampaignSave = _save()
	var codex: CodexIndex = _codex(save)
	assert_eq(codex.state_of("class/the_half_drowned"), UnlockState.State.LOCKED)
	assert_eq(codex.title_of("class/the_half_drowned"), "???")
	save.record_clear(1)
	assert_eq(codex.state_of("class/the_half_drowned"), UnlockState.State.SEEN)
	assert_eq(codex.title_of("class/the_half_drowned"), "The Half-Drowned")
	assert_false(codex.class_open(&"the_half_drowned"), "Seen is not playable")
	for n: int in [2, 3, 4]:
		save.record_clear(n)
	assert_eq(codex.state_of("class/the_half_drowned"), UnlockState.State.KNOWN, "Night 4 opens them")


func test_class_select_shows_the_seen_class_but_refuses_it() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.save = _save()
	app.session.save.record_clear(1)
	var screen: MenuScreen = app.push(&"class_select")
	var tile: Button = screen.find_child("the_half_drowned", true, false) as Button
	assert_eq(tile.text, "The Half-Drowned", "named, not ???")
	tile.pressed.emit()
	assert_true((screen.get(&"confirm_button") as Button).disabled, "cannot be confirmed")
	var shepherd: Button = screen.find_child("scrap_shepherd", true, false) as Button
	shepherd.pressed.emit()
	assert_false((screen.get(&"confirm_button") as Button).disabled, "the Shepherd can be picked")


func test_codex_page_of_the_seen_class() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.save = _save()
	app.session.save.record_clear(1)
	var screen: Node = app.push(&"codex", {"key": "class/the_half_drowned"})
	assert_eq((screen.get(&"entry_title") as Label).text, "The Half-Drowned")
	var hint: Label = screen.find_child("UnlockHint", true, false) as Label
	assert_not_null(hint)
	assert_eq(hint.text, "Joins when Night 4, The Foundry Locks, is won")


# --- Item 6: six classes open from the start, four open with Nights ------------------

func test_six_classes_are_open_from_the_start() -> void:
	var codex: CodexIndex = _codex(_save())
	var open: Array[StringName] = []
	for c: ClassData in codex.classes:
		if codex.class_open(c.id):
			open.append(c.id)
	open.sort()
	var want: Array[StringName] = OPEN_FROM_START.duplicate()
	want.sort()
	assert_eq(open, want)
	for id: StringName in JOINS:
		assert_eq(codex.state_of("class/" + id), UnlockState.State.LOCKED, String(id))


func test_each_locked_class_opens_with_its_night() -> void:
	var save: CampaignSave = _save()
	var codex: CodexIndex = _codex(save)
	for n: int in [1, 2, 3, 4]:
		assert_true(save.record_clear(n), "Night %d" % n)
		for id: StringName in JOINS:
			assert_eq(codex.class_open(id), int(JOINS[id]) <= n, "%s after Night %d" % [id, n])
	assert_true(save.record_clear(5))
	assert_eq(save.classes_unlocked.size(), 4, "Night 5 opens no class")


func test_title_codex_reads_every_saved_slot() -> void:
	var app: MenuApp = Fixture.make_app()
	app.campaign_slots_root = "user://gut_night1_slots"
	DirAccess.make_dir_recursive_absolute(app.campaign_slots_root)
	var save: CampaignSave = _save()
	save.record_clear(1)
	var path: String = app.campaign_slots_root.path_join("campaign_slot_2.json")
	save.save_to(path)
	add_child_autofree(app)
	assert_true(app.codex.class_open(&"scrap_shepherd"), "a slot that won Night 1")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(app.campaign_slots_root)
	app.refresh_codex_campaigns()
	assert_false(app.codex.class_open(&"scrap_shepherd"))


# --- Old v2 saves ---------------------------------------------------------------

func test_an_old_v2_save_without_the_new_fields_loads() -> void:
	var old: Dictionary = {
		"format_version": 2,
		"progress": {"night_index": 1, "node_index": 0, "fights_cleared": 0, "rng_seed": 77},
		"difficulty": {"fathom": 0, "omens": [], "easings": []},
		"slots": [],
		"clears": {"1": 1},
		"best_fathom": {"1": 0},
		"bags": {},
		"pool": {},
		"loadouts": {},
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var s: CampaignSave = CampaignSave.load_or_new(SAVE_PATH, _catalog, _nights)
	assert_eq(s.status, CampaignSave.Status.LOADED, "not treated as unreadable")
	assert_eq(s.rng_seed, 77)
	assert_true(s.is_cleared(1))
	assert_true(s.is_class_unlocked(&"scrap_shepherd"), "a cleared Night 1 still opens the Shepherd")
	assert_true(s.codex_seen.has("class/the_half_drowned"))
	assert_false(s.easings_unlocked, "no failure recorded")
	assert_eq(s.nights_failed, 0)
	var fresh: Dictionary = s.to_dict()
	assert_eq(int(fresh["format_version"]), 2, "still format 2")
	assert_true((fresh["unlocks"] as Dictionary).has("classes"), "the next save writes the new fields")


func test_bad_unlock_fields_are_ignored() -> void:
	var s: CampaignSave = CampaignSave.from_dict({
		"format_version": 2,
		"unlocks": {"classes": ["underwriter", 3, null], "codex_seen": "class/x", "easings": "yes", "nights_failed": -4},
	}, _catalog, _nights)
	assert_not_null(s)
	assert_eq(Array(s.classes_unlocked), ["underwriter"])
	assert_eq(s.codex_seen.size(), 0)
	assert_false(s.easings_unlocked)
	assert_eq(s.nights_failed, 0)


# --- Item 5: Easings unlock after the first failure --------------------------------

func test_a_failure_unlocks_the_easings_and_is_saved() -> void:
	var s: CampaignSave = _save()
	assert_false(s.easings_unlocked)
	s.record_failure()
	assert_true(s.easings_unlocked)
	assert_eq(s.nights_failed, 1)
	s.save_to(SAVE_PATH)
	var back: CampaignSave = CampaignSave.load_or_new(SAVE_PATH, _catalog, _nights)
	assert_true(back.easings_unlocked)
	assert_eq(back.nights_failed, 1)


func test_lobby_hides_the_easings_until_a_failure() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.save = _save()
	app.session.start_lobby("Stan")
	var lobby: MenuScreen = app.push(&"lobby")
	assert_not_null(lobby.find_child("EasingsLocked", true, false))
	app.pop()
	app.session.save.record_failure()
	lobby = app.push(&"lobby")
	assert_null(lobby.find_child("EasingsLocked", true, false))


func test_restart_night_goes_back_to_the_first_fight() -> void:
	var run: CampaignRun = CampaignRun.new()
	run.phase = CampaignRun.Phase.TIDE
	run.node_index = 2
	run.fights_cleared = 2
	run.buildings_saved = 2
	run.approach_done = true
	assert_eq(run.restart_night(), CampaignRun.Phase.TIDE, "only a defeat restarts")
	run.on_tide_lost()
	assert_eq(run.restart_night(), CampaignRun.Phase.MAP)
	assert_eq(run.node_index, 0)
	assert_eq(run.fights_cleared, 0)
	assert_eq(run.buildings_saved, 0)
	assert_false(run.approach_done)


func test_easing_lines_come_from_the_data() -> void:
	var sc: GDScript = load("res://ui/screens/fight_result_screen.gd") as GDScript
	var steady: ModifierData = load("res://data/modifiers/steady_clock.tres") as ModifierData
	var gentle: ModifierData = load("res://data/modifiers/gentle_fire.tres") as ModifierData
	assert_eq(sc.call(&"easing_text", steady), "the whole game runs at 80% speed")
	assert_eq(sc.call(&"easing_text", gentle), "hero cards deal half damage to allies and apply no harmful status to them")


# --- Item 4: citizens brought home and the best moment ---------------------------

func _event(b: Battle, type: BattleEvent.Type, tick: int, actor: int = -1, target: int = -1, amount: int = 0, key: StringName = &"") -> void:
	var e: BattleEvent = BattleEvent.new()
	e.type = type
	e.tick = tick
	e.actor = actor
	e.target = target
	e.amount = amount
	e.key = key
	b.events.append(e)


## A battle with a hero, a Drowned Citizen, a Toll-Taker and a Lamprey, and
## no events of its own.
func _battle() -> Dictionary:
	var cards: Array[CardData] = [BF.call(&"strike") as CardData]
	var classes: Array[ClassData] = [BF.call(&"hero_class", cards) as ClassData]
	var b: Battle = BF.make(classes)
	var hero: Unit = b.heroes()[0]
	var citizen: Unit = b.spawn_monster(load("res://data/enemies/drowned_citizen.tres") as EnemyData, Vector2i(2, 0))
	var toll: Unit = b.spawn_monster(load("res://data/enemies/toll_taker.tres") as EnemyData, Vector2i(-2, 0))
	var lamprey: Unit = b.spawn_monster(load("res://data/enemies/lamprey.tres") as EnemyData, Vector2i(0, 2))
	b.events.clear()
	return {"b": b, "hero": hero.id, "citizen": citizen.id, "toll": toll.id, "lamprey": lamprey.id}


func test_citizens_brought_home_count_beaten_citizens_only() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	_event(b, BattleEvent.Type.UNIT_DIED, 10, w["hero"], w["citizen"])
	_event(b, BattleEvent.Type.UNIT_DIED, 20, w["hero"], w["lamprey"])
	_event(b, BattleEvent.Type.FLED, 30, -1, w["toll"])
	assert_eq(FightMoments.of(b, w["hero"], 1500).citizens, 1, "a Lamprey is not a citizen, a fled Toll-Taker is not home")
	_event(b, BattleEvent.Type.UNIT_DIED, 40, w["hero"], w["toll"])
	assert_eq(FightMoments.of(b, w["hero"], 1500).citizens, 2)


func test_best_moment_prefers_the_longest_chain() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	_event(b, BattleEvent.Type.ANSWER, 100, w["hero"], -1, 30, &"strike")
	_event(b, BattleEvent.Type.TURNABOUT, 120, -1, w["hero"], 1)
	_event(b, BattleEvent.Type.DOUBLES, 140, w["hero"])
	_event(b, BattleEvent.Type.ANSWER, 400, w["hero"], -1, 30, &"strike")
	# A big Turnabout too: the chain still wins.
	_event(b, BattleEvent.Type.TELEGRAPH_RESOLVED, 500, w["toll"], -1, 9, &"toll_thrust")
	_event(b, BattleEvent.Type.DAMAGE, 500, w["toll"], w["lamprey"], 4)
	var m: FightMoments = FightMoments.of(b, w["hero"], 1500)
	assert_eq(m.kind, &"chain")
	assert_eq(m.moment, "A chain of 3: Answer, Turnabout, Doubles")


func test_a_pop_after_the_window_starts_a_new_chain() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	_event(b, BattleEvent.Type.ANSWER, 100, w["hero"])
	_event(b, BattleEvent.Type.DOUBLES, 146, w["hero"])  # 1.53 s later at 30 Hz
	assert_ne(FightMoments.of(b, w["hero"], 1500).kind, &"chain", "two lone pops are no chain")


func test_then_the_biggest_turnabout() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	_event(b, BattleEvent.Type.TELEGRAPH_RESOLVED, 200, w["lamprey"], -1, 4, &"bite")
	_event(b, BattleEvent.Type.DAMAGE, 200, w["lamprey"], w["citizen"], 2)
	_event(b, BattleEvent.Type.TELEGRAPH_RESOLVED, 300, w["toll"], -1, 5, &"toll_thrust")
	_event(b, BattleEvent.Type.DAMAGE, 300, w["toll"], w["lamprey"], 4)
	_event(b, BattleEvent.Type.DAMAGE, 300, w["toll"], w["citizen"], 4)
	_event(b, BattleEvent.Type.DAMAGE, 300, w["toll"], w["hero"], 4)
	var m: FightMoments = FightMoments.of(b, w["hero"], 1500)
	assert_eq(m.kind, &"turnabout")
	assert_eq(m.moment, "Turned the Toll-Taker onto 2 monsters for 8 damage")


func test_then_the_most_statuses_on_one_monster() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	var ids: Array[StringName] = []
	for el: ElementData in b.rules.elements:
		var st: StatusData = el.status
		if st != null and not st.instant and st.delays_intents_bells == 0 and st.rotates_aimed_steps == 0:
			ids.append(st.id)
	assert_gt(ids.size(), 2)
	_event(b, BattleEvent.Type.STATUS_APPLIED, 10, w["hero"], w["lamprey"], 1, ids[0])
	_event(b, BattleEvent.Type.STATUS_APPLIED, 400, w["hero"], w["lamprey"], 1, ids[1])
	var m: FightMoments = FightMoments.of(b, w["hero"], 1500)
	assert_eq(m.kind, &"layered")
	assert_eq(m.moment, "Layered 2 statuses on the Lamprey")
	_event(b, BattleEvent.Type.STATUS_REMOVED, 500, -1, w["lamprey"], 0, ids[0])
	_event(b, BattleEvent.Type.STATUS_APPLIED, 900, w["hero"], w["lamprey"], 1, ids[2])
	assert_eq(FightMoments.of(b, w["hero"], 1500).moment, "Layered 2 statuses on the Lamprey", "a status that wore off no longer counts")


func test_then_the_answer_that_saved_the_most_hp() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	_event(b, BattleEvent.Type.TELEGRAPH_STARTED, 10, w["lamprey"], -1, 3, &"bite")
	_event(b, BattleEvent.Type.TELEGRAPH_ANSWERED, 20, w["hero"], -1, 7, &"bite")
	_event(b, BattleEvent.Type.TELEGRAPH_RESOLVED, 50, w["lamprey"], -1, 7, &"bite")
	_event(b, BattleEvent.Type.TELEGRAPH_STARTED, 100, w["citizen"], -1, 6, &"swing")
	_event(b, BattleEvent.Type.TELEGRAPH_ANSWERED, 120, w["hero"], -1, 8, &"swing")
	_event(b, BattleEvent.Type.TELEGRAPH_RESOLVED, 180, w["citizen"], -1, 8, &"swing")
	var m: FightMoments = FightMoments.of(b, w["hero"], 1500)
	assert_eq(m.kind, &"answer")
	assert_eq(m.moment, "Answered the Drowned Citizen with 2 s to spare")


func test_a_quiet_fight_names_its_time() -> void:
	var w: Dictionary = _battle()
	var b: Battle = w["b"]
	BF.advance_to(b, 15 * b.rules.tick_rate)
	b.events.clear()
	var m: FightMoments = FightMoments.of(b, w["hero"], 1500)
	assert_eq(m.kind, &"time")
	assert_eq(m.moment, "Held for 0:15")


func test_night_summary_lists_citizens_and_moments() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	var s: MenuSession = app.session
	s.mode = MenuSession.Mode.CAMPAIGN
	s.citizens_home = 5
	s.fight_moments.append({"fight": "Lamp Quay", "moment": "A chain of 2: Answer, Turnabout"})
	s.fight_moments.append({"fight": "Brewer's Steps", "moment": "Held for 0:52"})
	var screen: MenuScreen = app.push(&"night_summary", {"won": true})
	assert_eq((screen.find_child("CitizensHome", true, false) as Label).text, "Citizens brought home: 5")
	var rows: Node = screen.find_child("Moments", true, false)
	assert_eq(rows.get_child_count(), 2)
	assert_eq((rows.get_child(0) as Label).text, "Lamp Quay: A chain of 2: Answer, Turnabout")
