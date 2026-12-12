extends GutTest
## The battle state hash is stable for the same seed and commands.


func test_same_commands_same_hash() -> void:
	var a: String = BattleStateHash.snapshot(_play(42, false))
	var b: String = BattleStateHash.snapshot(_play(42, false))
	assert_eq(a, b)
	assert_eq(a.get_slice("\n", 0), BattleStateHash.SNAPSHOT_VERSION)
	var ha: String = BattleStateHash.of(_play(42, false))
	var hb: String = BattleStateHash.of(_play(42, false))
	assert_eq(ha, hb)
	assert_eq(ha.length(), 64)


func test_hash_call_does_not_change_the_battle() -> void:
	var battle: Battle = _play(42, false)
	var before: String = BattleStateHash.snapshot(battle)
	var hashed: String = BattleStateHash.of(battle)
	assert_eq(BattleStateHash.snapshot(battle), before)
	assert_eq(BattleStateHash.of(battle), hashed)


func test_different_command_changes_the_hash() -> void:
	assert_ne(BattleStateHash.of(_play(42, false)), BattleStateHash.of(_play(42, true)))


func test_different_seed_changes_the_hash() -> void:
	assert_ne(BattleStateHash.of(_play(1, false)), BattleStateHash.of(_play(2, false)))


func _play(seed_value: int, extra_command: bool) -> Battle:
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = load("res://data/rules/core_rules.tres") as RulesData
	setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
	setup.rng_seed = seed_value
	setup.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	var battle: Battle = Battle.new(setup)
	var bot: BotPolicy = BotPolicy.new(battle.rules, "asap")
	for i: int in 180:
		if battle.ended:
			break
		for c: BattleCommand in bot.decide(battle):
			battle.submit(c)
		if extra_command and i == 10:
			battle.submit(BattleCommand.step_to(battle.tick, battle.heroes()[0].id, Vector2i(99, 99)))
		battle.step()
	return battle
