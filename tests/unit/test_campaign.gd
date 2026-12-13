extends GutTest
## Night 1 campaign state machine. Headless: no scene tree. Content comes
## from data/campaign/.

const RULES_PATH := "res://data/rules/core_rules.tres"
const STOKER_PATH := "res://data/classes/stoker.tres"


func _content() -> NightContent:
	return NightContent.load_night()


func _run() -> CampaignRun:
	return CampaignRun.start(_content(), SimRng.new(7))


func _deck() -> RunDeck:
	var rules := load(RULES_PATH) as RulesData
	var hero := load(STOKER_PATH) as ClassData
	return RunDeck.from_class(hero, rules)


func _step(run: CampaignRun) -> void:
	match run.phase:
		CampaignRun.Phase.INTRO:
			run.finish_intro()
		CampaignRun.Phase.MAP:
			run.begin_from_map()
		CampaignRun.Phase.TIDE:
			run.on_tide_cleared()
		CampaignRun.Phase.REWARD:
			run.skip_reward()
			run.finish_reward()
		CampaignRun.Phase.WORKSHOP:
			run.leave_workshop()
		CampaignRun.Phase.APPROACH:
			run.finish_approach()
		CampaignRun.Phase.OUTRO:
			run.finish_outro()
		_:
			pass


func _until(run: CampaignRun, phase: CampaignRun.Phase, fights: int = -1) -> void:
	var guard := 0
	while guard < 40:
		if run.phase == phase and (fights < 0 or run.fights_cleared == fights):
			return
		_step(run)
		guard += 1
	fail_test("stopped in %s after %d steps" % [run.phase, guard])


func test_night1_data_is_resources() -> void:
	var night := load(NightContent.NIGHT1_PATH) as NightData
	assert_not_null(night)
	assert_eq(night.id, &"night1")
	assert_eq(night.map.id, &"tallow_reach")
	assert_eq(night.map.nodes.size(), 5)
	assert_eq(night.map.nodes[0].id, &"lamp_quay")
	assert_eq(night.map.nodes[0].tide_ids, PackedStringArray(["1a", "1b"]))
	assert_eq(night.map.nodes[1].id, &"brewers_steps")
	assert_eq(night.map.nodes[2].id, &"chandlery")
	assert_eq(night.map.nodes[2].kind, MapNodeData.Kind.WORKSHOP)
	assert_eq(night.map.nodes[3].id, &"tallow_lock")
	assert_eq(night.map.nodes[4].id, &"sunken_steps")
	assert_eq(night.map.nodes[4].kind, MapNodeData.Kind.BOSS)
	assert_eq(night.map.nodes[0].arena.id, &"tallow_quay")
	assert_eq(night.map.nodes[4].arena.id, &"sunken_steps")
	assert_eq(night.tides.id, &"night1_tides")
	assert_eq(night.tides.tides.size(), 7)
	assert_eq(night.tides.tide(&"2a").enemy_ids[0], "brinebloat")
	assert_eq(night.tides.fallback(&"brinebloat"), &"spawnling")
	assert_eq(night.tides.fallback(&"toll_taker"), &"drowned_citizen")
	assert_eq(night.tides.fallback(&"old_gloam"), &"bell_jar_abbess")
	assert_eq(night.rewards.bands.size(), 3)
	assert_false(night.rewards.band_after(1).dice)
	assert_true(night.rewards.band_after(2).dice)
	assert_true(night.rewards.band_after(2).etchings)
	assert_false(night.rewards.band_after(2).relics)
	assert_true(night.rewards.band_after(3).relics)
	assert_eq(night.rewards.relics.size(), 6)
	assert_eq(night.rewards.etchings.size(), 4)
	assert_eq(night.intro.panels.size(), 5)
	assert_eq(night.outro.panels.size(), 3)
	assert_eq(night.approach.panels.size(), 1)


func test_a_node_is_one_fight_of_waves() -> void:
	var run := _run()
	run.finish_intro()
	assert_eq(run.phase, CampaignRun.Phase.MAP)
	run.begin_from_map()
	assert_eq(run.phase, CampaignRun.Phase.TIDE)
	assert_eq(run.current_tide().id, &"1a")
	var enc := run.current_encounter()
	assert_eq(enc.max_bells, 6)
	assert_eq(enc.next_waves.size(), 1)
	assert_eq(enc.next_waves[0].id, &"1b")
	assert_eq(enc.next_waves[0].max_bells, 8)
	assert_eq(enc.next_waves[0].enemies[0].id, &"drowned_citizen")
	assert_eq(enc.enemies[0].id, &"spawnling")
	run.on_tide_cleared()
	assert_eq(run.phase, CampaignRun.Phase.REWARD, "both tides are one fight")
	assert_eq(run.fights_cleared, 1)
	assert_eq(run.buildings_saved, 1)


func test_reward_pick_is_applied() -> void:
	var run := _run()
	var deck := _deck()
	_until(run, CampaignRun.Phase.REWARD, 1)
	var before := deck.deck.size()
	run.prepare_offers(deck, deck.deck.duplicate(), [])
	assert_eq(run.pending_dice.size(), 0)
	assert_eq(run.pending_relics.size(), 0)
	assert_gt(run.pending_cards.size(), 0)
	var picked: CardData = run.pending_cards[0]
	assert_true(run.apply_card(picked, deck))
	assert_eq(deck.deck.size(), before + 1)
	assert_eq(run.last_reward_id, picked.id)
	assert_false(run.apply_card(picked, deck), "a second pick is refused")
	run.finish_reward()
	assert_eq(run.phase, CampaignRun.Phase.MAP)
	assert_eq(run.current_node().id, &"brewers_steps")


func test_etching_changes_a_satchel_face_and_metronome_widens_volley() -> void:
	var run := _run()
	var deck := _deck()
	_until(run, CampaignRun.Phase.REWARD, 2)
	var cog := load("res://data/dice/cog.tres") as DiceData
	run.prepare_offers(deck, deck.deck.duplicate(), [cog])
	assert_gt(run.pending_etchings.size(), 0)
	var before_0 := deck.satchel.dice[0].faces.duplicate()
	var before_1 := deck.satchel.dice[1].faces.duplicate()
	assert_true(run.apply_etching(run.pending_etchings[0], 0, deck))
	var changed: bool = deck.satchel.dice[0].faces != before_0 or deck.satchel.dice[1].faces != before_1
	assert_true(changed, "an etching rewrites a Satchel face")
	var rules := load(RULES_PATH) as RulesData
	var metronome: RelicData = run.content.night.rewards.relic(&"brass_metronome")
	run.relics.append(metronome)
	var adjusted := run.adjusted_rules(rules)
	assert_eq(adjusted.volley_window_seconds, 2.0)
	assert_eq(rules.volley_window_seconds, 1.5)


func test_filled_gap_needs_two_blanks() -> void:
	var run := _run()
	var deck := _deck()
	var gap: EtchingData = run.content.night.rewards.etching(&"filled_gap")
	assert_eq(gap.min_blanks, 2)
	assert_false(gap.fits(load("res://data/dice/cog.tres") as DiceData), "one Blank is not enough")
	assert_true(gap.fits(load("res://data/dice/witchbone.tres") as DiceData))
	assert_eq(gap.added_spec(), {"force": 1})


func test_mess_tin_is_offered_only_in_a_party() -> void:
	var run := _run()
	run.party_size = 1
	assert_false(_ids(run).has("mess_tin"))
	run.party_size = 2
	assert_true(_ids(run).has("mess_tin"))


func test_workshop_entry_and_exit() -> void:
	var run := _run()
	_until(run, CampaignRun.Phase.WORKSHOP)
	assert_eq(run.current_node().id, &"chandlery")
	assert_eq(run.fights_cleared, 2)
	run.leave_workshop()
	assert_eq(run.phase, CampaignRun.Phase.MAP)
	assert_eq(run.current_node().id, &"tallow_lock")


func test_outro_is_reached_after_the_boss() -> void:
	var run := _run()
	_until(run, CampaignRun.Phase.OUTRO)
	assert_eq(run.current_node().id, &"sunken_steps")
	assert_eq(run.current_tide().id, &"boss")
	assert_eq(run.fights_cleared, 4)
	assert_eq(run.buildings_saved, 4)
	run.finish_outro()
	assert_eq(run.phase, CampaignRun.Phase.SUMMARY)


func test_defeat_retries_the_same_tide() -> void:
	var run := _run()
	run.finish_intro()
	run.begin_from_map()
	var tide_id: StringName = run.current_tide().id
	run.on_tide_lost()
	assert_eq(run.phase, CampaignRun.Phase.DEFEATED)
	assert_eq(run.fights_cleared, 0)
	run.retry()
	assert_eq(run.phase, CampaignRun.Phase.TIDE)
	assert_eq(run.current_tide().id, tide_id)
	run.on_tide_lost()
	run.abandon()
	assert_eq(run.phase, CampaignRun.Phase.SUMMARY)


func test_missing_enemy_ids_fall_back() -> void:
	var content := _content()
	var bare := CampaignCatalog.new()
	bare.enemies[&"spawnling"] = content.catalog.enemy(&"spawnling")
	bare.enemies[&"drowned_citizen"] = content.catalog.enemy(&"drowned_citizen")
	bare.enemies[&"bell_jar_abbess"] = content.catalog.enemy(&"bell_jar_abbess")
	var custom := NightContent.new()
	custom.night = content.night
	custom.catalog = bare
	assert_eq(custom.resolve_enemy(&"brinebloat").id, &"spawnling")
	assert_eq(custom.resolve_enemy(&"toll_taker").id, &"drowned_citizen")
	assert_eq(custom.resolve_enemy(&"old_gloam").id, &"bell_jar_abbess")
	assert_eq(custom.resolve_enemy(&"spawnling").id, &"spawnling")
	var live: EnemyData = content.resolve_enemy(&"brinebloat")
	if content.catalog.enemy(&"brinebloat") != null:
		assert_eq(live.id, &"brinebloat")
	else:
		assert_eq(live.id, &"spawnling")


func test_boss_tide_uses_old_gloam_phases() -> void:
	var run := _run()
	_until(run, CampaignRun.Phase.OUTRO)
	var enc := run.current_encounter()
	assert_eq(enc.boss.id, &"old_gloam")
	assert_eq(enc.boss.phases.size(), 3)
	assert_eq(enc.add_threat_percent, 50)
	assert_false(enc.exact_mix)
	assert_eq(enc.enemies.size(), 0, "phase adds replace the stand-in mix")
	assert_eq(enc.arenas[0].id, &"sunken_steps")
	assert_eq(enc.next_waves.size(), 0, "the boss is one wave")
	var battle := _battle(enc, 1)
	var gloam := battle.monsters()[0]
	assert_eq(gloam.enemy.id, &"old_gloam")
	assert_eq(gloam.phase_index, 0)
	assert_eq(battle.pending_spawns().size(), 4)
	run.node_index = 1
	run.tide_index = 0
	run.phase = CampaignRun.Phase.TIDE
	var bloats := run.current_encounter()
	assert_eq(bloats.enemies[0].id, &"brinebloat")
	assert_null(bloats.boss)
	run.node_index = 3
	run.tide_index = 0
	var tolls := run.current_encounter()
	assert_eq(tolls.enemies[0].id, &"toll_taker")


func test_exact_mix_keeps_authored_counts() -> void:
	var run := _run()
	run.finish_intro()
	run.begin_from_map()
	var enc := run.current_encounter()
	assert_true(enc.exact_mix)
	assert_eq(_count(_battle(enc, 1), &"spawnling"), 4)
	assert_eq(_count(_battle(enc, 2), &"spawnling"), 8)


func _ids(run: CampaignRun) -> PackedStringArray:
	var out := PackedStringArray()
	for relic: RelicData in run.relic_candidates():
		out.append(String(relic.id))
	return out


func _battle(enc: EncounterData, players: int) -> Battle:
	var setup := BattleSetup.new()
	setup.rules = load(RULES_PATH) as RulesData
	setup.encounter = enc
	setup.rng_seed = 3
	var hero := load(STOKER_PATH) as ClassData
	for _i: int in players:
		setup.add_hero(hero)
	return Battle.new(setup)


func _count(battle: Battle, id: StringName) -> int:
	var n := 0
	for u: Unit in battle.units:
		if u.enemy != null and u.enemy.id == id:
			n += 1
	for enemy: EnemyData in battle.pending_spawns():
		if enemy.id == id:
			n += 1
	return n
