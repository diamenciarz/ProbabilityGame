extends GutTest
## The Long Night generator, run, elites, bags and score
## (docs/campaign/long-night.md).

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const ROLES: Array[String] = ["fodder", "line", "mover", "artillery", "heavy", "support", "raider"]


func after_each() -> void:
	Fixture.clean()


func test_budget_curve_matches_the_table() -> void:
	var expect_w1: PackedInt32Array = PackedInt32Array([16, 40, 64, 89, 113, 137])
	var expect_w10: PackedInt32Array = PackedInt32Array([32, 80, 129, 177, 225, 274])
	for n: int in range(1, 7):
		assert_eq(LongNightGenerator.budget_for(1, n, 0), expect_w1[n - 1], "wave 1 N=%d" % n)
		assert_eq(LongNightGenerator.budget_for(10, n, 0), expect_w10[n - 1], "wave 10 N=%d" % n)
	assert_eq(LongNightGenerator.budget_for(5, 4, 0), LongNightGenerator.budget_for(10, 4, 0), "a Bell wave uses the held curve for its listed budget")
	assert_almost_eq(LongNightData.load_default().g(1), 0.70, 0.0001)
	assert_almost_eq(LongNightData.load_default().g(11), 1.40, 0.0001)


func test_deepening_starts_at_wave_11_and_steps_every_5() -> void:
	var cfg: LongNightData = LongNightData.load_default()
	assert_eq(cfg.deepening_at(10), 0)
	assert_eq(cfg.deepening_at(11), 1)
	assert_eq(cfg.deepening_at(15), 1)
	assert_eq(cfg.deepening_at(16), 2)
	assert_eq(cfg.deepening_at(21), 3)
	var run: LongNightRun = LongNightRun.start(1, 0, 7, PackedInt32Array([1]))
	run.wave = 11
	run.phase = LongNightRun.Phase.PREVIEW
	run._prepare_wave()
	assert_eq(run.current.deepening, 1)
	assert_eq(run.current_encounter().deepening, 1)


func test_surfacing_bells_follow_the_curve() -> void:
	var cfg: LongNightData = LongNightData.load_default()
	assert_eq(cfg.surfacing_bells_for(1), 8)
	assert_eq(cfg.surfacing_bells_for(6), 12)
	assert_eq(cfg.surfacing_bells_for(5), 12)


func test_generated_wave_obeys_role_limits() -> void:
	var gen := LongNightGenerator.new()
	var wave: LongNightWave = gen.generate(1, 4, 0, PackedInt32Array([1, 2, 3, 4, 5]), {}, SimRng.new(11))
	assert_not_null(wave.encounter)
	assert_true(wave.encounter.skip_party_scale)
	assert_eq(wave.encounter.threat_budget_override, wave.budget)
	assert_eq(wave.encounter.surfacing_bells_override, 8)
	var types: PackedStringArray = PackedStringArray()
	var line: bool = false
	var mover_threat: int = 0
	var artillery_threat: int = 0
	var support: int = 0
	var threat: int = 0
	for i: int in wave.encounter.enemies.size():
		var e: EnemyData = wave.encounter.enemies[i]
		var c: int = wave.encounter.counts[i]
		if not types.has(String(e.id)):
			types.append(String(e.id))
		var role: String = LongNightGenerator.role_of(e)
		if role == "line":
			line = true
		if role == "mover":
			mover_threat += e.threat * c
		if role == "artillery":
			artillery_threat += e.threat * c
		if role == "support":
			support += c
		threat += e.threat * c
		if e.pairs:
			assert_eq(c % 2, 0, "Witnesses come as a pair")
	assert_true(line, "every wave has a Line type")
	assert_lte(types.size(), 5)
	assert_lte(mover_threat, (wave.budget * 30) / 100 + 4)
	assert_lte(artillery_threat, (wave.budget * 25) / 100 + 4)
	assert_lte(support, maxi(1, 4 / 2))
	assert_gt(threat, 0)


func test_same_seed_repeats_the_wave() -> void:
	var a: LongNightWave = LongNightGenerator.new().generate(2, 2, 1, PackedInt32Array([1]), {}, SimRng.new(99))
	var b: LongNightWave = LongNightGenerator.new().generate(2, 2, 1, PackedInt32Array([1]), {}, SimRng.new(99))
	assert_eq(a.arena_id, b.arena_id)
	assert_eq(a.threat, b.threat)
	assert_eq(LongNightEncounter.pack(a.encounter), LongNightEncounter.pack(b.encounter))


func test_elite_wave_adds_an_elite_with_an_affix() -> void:
	var wave: LongNightWave = LongNightGenerator.new().generate(4, 1, 0, PackedInt32Array([1]), {}, SimRng.new(3))
	assert_true(wave.elite_wave)
	assert_gte(wave.elite_count, 1)
	var found: bool = false
	for e: EnemyData in wave.encounter.enemies:
		if e.elite:
			found = true
			assert_ne(e.elite_affix, &"")
	assert_true(found)


func test_affixes_change_a_copy_only() -> void:
	var base: EnemyData = load("res://data/enemies/drowned_citizen.tres") as EnemyData
	var before_hp: int = base.max_hp
	for affix: EliteAffixData in EliteAffixData.load_all():
		var copy: EnemyData = affix.apply(base)
		assert_eq(copy.elite_affix, affix.id)
		assert_eq(base.max_hp, before_hp)
		assert_eq(base.elite_affix, &"")
	assert_eq(EliteAffixData.load_all().size(), 5)


func test_bell_wave_rotates_bosses_and_deepens_on_the_loop() -> void:
	var unlocked := PackedInt32Array([1, 2, 3, 4, 5])
	var gen := LongNightGenerator.new()
	var w5: LongNightWave = gen.generate(5, 2, 0, unlocked, {}, SimRng.new(1))
	var w10: LongNightWave = gen.generate(10, 2, 0, unlocked, {}, SimRng.new(1))
	var w30: LongNightWave = gen.generate(30, 2, 0, unlocked, {}, SimRng.new(1))
	assert_true(w5.bell)
	assert_eq(w5.boss_id, &"old_gloam")
	assert_eq(w10.boss_id, &"vat_mother")
	assert_eq(w5.deeper_loop, 0)
	assert_eq(w30.boss_id, &"old_gloam")
	assert_eq(w30.deeper_loop, 1)
	assert_eq(w30.encounter.boss_hp_percent, 115)
	assert_false(w5.elite_wave)
	var finale: LongNightWave = gen.generate(25, 1, 0, unlocked, {}, SimRng.new(2))
	assert_eq(finale.boss_id, &"precentor")
	assert_not_null(finale.encounter.rhythm_goal)
	assert_not_null(finale.encounter.off_board)


func test_watch_pacing_and_rest() -> void:
	var run: LongNightRun = LongNightRun.start(1, 0, 5, PackedInt32Array([1]))
	assert_eq(run.phase, LongNightRun.Phase.INTRO)
	run.finish_intro()
	assert_eq(run.phase, LongNightRun.Phase.PREVIEW)
	assert_eq(run.wave, 1)
	for i: int in 4:
		run.begin_fight()
		run.on_wave_won({"monsters": {"killed": 3}, "heroes": [{"answers": 1, "times_downed": 0, "end_hp": 10}]}, [], {})
		assert_eq(run.phase, LongNightRun.Phase.PREVIEW)
	run.begin_fight()
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	run.on_wave_won({"monsters": {"killed": 4}, "heroes": [{"answers": 0, "times_downed": 0, "end_hp": 10}]}, [], {}, save)
	assert_eq(run.phase, LongNightRun.Phase.REST)
	assert_eq(run.waves_cleared, 5)
	assert_eq(run.bags_awarded.size(), 1)
	run.finish_rest()
	assert_eq(run.wave, 6)
	assert_eq(run.watch, 2)
	assert_eq(run.phase, LongNightRun.Phase.PREVIEW)


func test_score_and_best_wave_banking() -> void:
	var feats: Dictionary = LongNightScore.feats_from(
		{"heroes": [{"answers": 2, "times_downed": 0, "end_hp": 8}], "buildings": {"saved": 1}},
		[],
		{"citizens": 1}
	)
	var wave := LongNightWave.new()
	wave.threat = 16
	wave.bell = false
	var scored: int = LongNightScore.wave_score(LongNightScore.threat_cleared(wave, {}, null), feats)
	assert_gt(scored, 160)
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	save.bank_long_night(1, scored, 7)
	save.bank_long_night(1, scored - 10, 4)
	assert_eq(int(save.long_night_best["1"]["score"]), scored)
	assert_eq(int(save.long_night_best["1"]["wave"]), 7)
	var back: CampaignSave = CampaignSave.from_dict(save.to_dict())
	assert_eq(int(back.long_night_best["1"]["wave"]), 7)


func test_a_built_wave_fight_starts() -> void:
	var run: LongNightRun = LongNightRun.start(1, 0, 21, PackedInt32Array([1]))
	run.finish_intro()
	var enc: EncounterData = run.current_encounter()
	var setup := BattleSetup.new()
	setup.rules = load("res://data/rules/core_rules.tres") as RulesData
	setup.encounter = enc
	setup.rng_seed = run.fight_seed()
	setup.add_hero(load("res://data/classes/stoker.tres") as ClassData, 0)
	var battle := Battle.new(setup)
	assert_gt(battle.threat_budget, 0)
	assert_eq(battle.intent_damage_bonus, 0)
	for i: int in 30:
		battle.step()
	assert_false(battle.ended)


func test_fathom_raises_the_budget() -> void:
	assert_eq(LongNightGenerator.budget_for(1, 1, 1), 18)
	assert_eq(LongNightGenerator.budget_for(1, 4, 2), 106)


func test_districts_rotate_by_watch() -> void:
	var gen := LongNightGenerator.new()
	var unlocked := PackedInt32Array([1, 2, 3, 4, 5])
	assert_eq(gen.district_for(1, unlocked).night, 1)
	assert_eq(gen.district_for(2, unlocked).night, 2)
	assert_eq(gen.district_for(6, unlocked).night, 1)
	assert_eq(gen.district_for(2, PackedInt32Array([1])).night, 1)


func test_deepening_reaches_the_fight() -> void:
	var run: LongNightRun = LongNightRun.start(1, 0, 21, PackedInt32Array([1]))
	run.wave = 11
	run.phase = LongNightRun.Phase.PREVIEW
	run._prepare_wave()
	var setup := BattleSetup.new()
	setup.rules = load("res://data/rules/core_rules.tres") as RulesData
	setup.encounter = run.current_encounter()
	setup.rng_seed = 3
	setup.add_hero(load("res://data/classes/stoker.tres") as ClassData, 0)
	var battle := Battle.new(setup)
	assert_eq(battle.intent_damage_bonus, 1)


func test_every_roster_monster_has_a_role() -> void:
	for night: int in LongNightGenerator.HOME:
		for id: String in LongNightGenerator.HOME[night]:
			var e: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
			assert_ne(e, null, id)
			assert_true(ROLES.has(LongNightGenerator.role_of(e)), "%s has a role" % id)


func test_long_night_summary_shows_score_after_the_run_is_cleared() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	var s: MenuSession = app.session
	s.mode = MenuSession.Mode.ENDLESS
	s.fathom = 2
	s.fights_won = 3
	s.players = [{"name": "Ada", "class_id": &"stoker", "ready": true, "ping": 0, "local": true}]
	var run: LongNightRun = LongNightRun.start(2, 2, 7, PackedInt32Array([1]))
	run.score = 184
	run.waves_cleared = 5
	s.long_night = run
	var screen: MenuScreen = app.push(&"night_summary", {"won": false})
	assert_null(s.long_night, "the summary clears the run after banking")
	assert_eq((screen.find_child("Title", true, false) as Label).text, "The Long Night: wave 5")
	var score: Label = screen.find_child("LongNightScore", true, false) as Label
	assert_not_null(score, "LongNightScore renders on the Long Night summary")
	assert_eq(score.text, "Score: 184")
	var party: Label = screen.find_child("LongNightParty", true, false) as Label
	assert_not_null(party, "the Fathom and party line renders")
	assert_eq(party.text, "Fathom 2 · party 2")


func test_rest_screen_paints_the_long_night_art() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.mode = MenuSession.Mode.ENDLESS
	app.session.long_night = LongNightRun.start(1, 0, 7, PackedInt32Array([1]))
	var screen: MenuScreen = app.push(&"rest")
	assert_not_null(screen.find_child("PaintedBackdrop", true, false), "Rest paints the Long Night backdrop")
	assert_not_null(screen.find_child("PaintedBanner", true, false), "Rest paints the Long Night banner")
