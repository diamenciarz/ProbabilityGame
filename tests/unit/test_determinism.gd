extends GutTest
## Same seed and same commands give an identical event log; the sim runner
## output is deterministic per seed (criterion 6).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _setup(seed_value: int, players: int) -> BattleSetup:
	var s: BattleSetup = BattleSetup.new()
	s.rules = load("res://data/rules/core_rules.tres") as RulesData
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.rng_seed = seed_value
	for i: int in players:
		s.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	return s


func _log(seed_value: int, players: int) -> Array:
	var b: Battle = Battle.new(_setup(seed_value, players))
	var bot: BotPolicy = BotPolicy.new(b.rules)
	while not b.ended:
		for c: BattleCommand in bot.decide(b):
			b.submit(c)
		b.step()
	return b.event_log()


func test_same_seed_and_commands_give_the_same_event_log() -> void:
	var a: Array = _log(1234, 2)
	var b: Array = _log(1234, 2)
	assert_gt(a.size(), 500)
	assert_eq(JSON.stringify(a), JSON.stringify(b))


func test_different_seeds_give_different_fights() -> void:
	assert_ne(JSON.stringify(_log(1, 1)), JSON.stringify(_log(2, 1)))


func test_fight_runner_batches_are_deterministic() -> void:
	var a: Dictionary = FightRunner.run_batch(3, 42, {"players": 2})
	var b: Dictionary = FightRunner.run_batch(3, 42, {"players": 2})
	assert_eq(JSON.stringify(a), JSON.stringify(b))


func test_fight_runner_reports_the_required_fields() -> void:
	var out: Dictionary = FightRunner.run_batch(2, 7)
	assert_eq(out["fights"], 2)
	var results: Array = out["results"]
	assert_eq(results.size(), 2)
	var row: Dictionary = results[0]
	for key: String in ["outcome", "win", "seconds", "heroes", "monsters", "seed"]:
		assert_has(row, key)
	var hero: Dictionary = row["heroes"][0]
	for key: String in ["damage_dealt", "dps", "cooldown_idle_seconds", "cooldown_idle_by_group", "damage_taken"]:
		assert_has(hero, key)
	assert_true(String(row["outcome"]) in ["win", "loss", "timeout"])


func test_each_bot_mode_is_deterministic_per_seed() -> void:
	for mode: String in BotPolicy.MODES:
		var a: Dictionary = FightRunner.run_batch(2, 42, {"bot": mode})
		var b: Dictionary = FightRunner.run_batch(2, 42, {"bot": mode})
		assert_eq(a["bot"], mode)
		assert_eq(JSON.stringify(a), JSON.stringify(b), mode)


func test_batch_reaches_more_volleys_than_asap() -> void:
	# 60 solo Stoker fights. Over 30 the counts can sit a Volley or two either way.
	var batch: Dictionary = FightRunner.run_batch(60, 42, {"bot": "batch"})
	var asap: Dictionary = FightRunner.run_batch(60, 42, {"bot": "asap"})
	assert_gt(int(batch["summary"]["volleys"]), int(asap["summary"]["volleys"]))


func test_batch_and_asap_both_record_volleys() -> void:
	# Batch holds cards for Volleys and also plays a ready damage card between
	# Bell utility plays, so a 10-fight total is not strictly above asap.
	var batch: Dictionary = FightRunner.run_batch(10, 42, {"bot": "batch"})
	var asap: Dictionary = FightRunner.run_batch(10, 42, {"bot": "asap"})
	assert_gt(int(batch["summary"]["volleys"]), 0)
	assert_gt(int(asap["summary"]["volleys"]), 0)


func test_summary_has_per_card_stats() -> void:
	var r: Dictionary = FightRunner.run_batch(1, 42)
	var cards: Dictionary = r["summary"]["cards"]
	assert_true(cards.has("shovel"))
	for key: String in ["plays", "damage", "indirect_damage", "volleys", "volley_bonus_damage"]:
		assert_true((cards["shovel"] as Dictionary).has(key), key)
	var hero: Dictionary = r["results"][0]["heroes"][0]
	assert_true(hero.has("cards"))
	assert_true(hero.has("volley_bonus_damage"))
	var plays: int = 0
	for id: String in hero["cards"]:
		plays += int(hero["cards"][id]["plays"])
	assert_eq(plays, int(hero["cards_played"]), "per-card plays add up")
