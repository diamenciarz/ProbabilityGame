extends GutTest
## HP carried between the fights of a night.

const RULES_PATH := "res://data/rules/core_rules.tres"


func _rules() -> RulesData:
	return load(RULES_PATH) as RulesData


func _row(player: int, end_hp: int, max_hp: int) -> Dictionary:
	return {"player": player, "end_hp": end_hp, "max_hp": max_hp}


func test_fresh_hero_starts_at_full_hp() -> void:
	assert_eq(RunHp.new().start_hp(0), -1)


func test_hp_carries_and_heals_thirty_percent_capped() -> void:
	var hp := RunHp.new()
	hp.after_fight([_row(0, 40, 100), _row(1, 90, 100)], _rules())
	assert_eq(hp.start_hp(0), 70)
	assert_eq(hp.start_hp(1), 100)


func test_heal_rounds_up() -> void:
	var hp := RunHp.new()
	hp.after_fight([_row(0, 10, 25)], _rules())
	assert_eq(hp.start_hp(0), 18, "ceil(30% of 25) is 8")


func test_ghost_returns_at_thirty_percent() -> void:
	var hp := RunHp.new()
	hp.after_fight([_row(0, 0, 100)], _rules())
	assert_eq(hp.start_hp(0), 30)


func test_patch_up_heals_forty_percent_capped() -> void:
	var hp := RunHp.new()
	hp.after_fight([_row(0, 0, 100)], _rules())
	hp.patch_up(_rules())
	assert_eq(hp.start_hp(0), 70)
	hp.patch_up(_rules())
	hp.patch_up(_rules())
	assert_eq(hp.start_hp(0), 100)


func test_patch_up_gives_no_card() -> void:
	var run := CampaignRun.start(NightContent.load_night(), SimRng.new(7))
	var hp := RunHp.new()
	hp.after_fight([_row(0, 50, 100)], _rules())
	hp.patch_up(_rules())
	assert_true(run.pending_cards.is_empty())
	assert_false(run.reward_resolved)


func test_reset_gives_full_hp() -> void:
	var hp := RunHp.new()
	hp.after_fight([_row(0, 10, 100)], _rules())
	hp.reset()
	assert_eq(hp.start_hp(0), -1)


func test_new_lobby_resets_night_hp() -> void:
	var s := MenuSession.new()
	s.run_hp.after_fight([_row(0, 10, 100)], _rules())
	s.start_lobby("P")
	assert_eq(s.run_hp.start_hp(0), -1)


func _fight(start_hp: int) -> Battle:
	var setup := BattleSetup.new()
	setup.rules = _rules()
	setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
	setup.rng_seed = 5
	var hero := setup.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	hero.start_hp = start_hp
	return Battle.new(setup)


func test_setup_without_start_hp_is_full() -> void:
	var u: Unit = _fight(-1).heroes()[0]
	assert_eq(u.hp, u.max_hp)


func test_setup_start_hp_is_used_and_capped() -> void:
	assert_eq(_fight(10).heroes()[0].hp, 10)
	var u: Unit = _fight(9999).heroes()[0]
	assert_eq(u.hp, u.max_hp)
