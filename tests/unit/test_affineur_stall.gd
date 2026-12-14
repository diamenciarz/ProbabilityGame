extends GutTest
## Solo Affineur Fathom 0 used to time out with one or two Drowned Citizens
## left: the batch bot kept issuing Roll Out a Wheel after the cap of 2, and
## Ride the Wheel offered no step when the adjacent wheel could not roll.
## Seed 593302951 is one of those fights from batch seed 42 (index 16).

const SEED: int = 593302951


func test_stalled_seed_ends_in_time() -> void:
	var setup: BattleSetup = BattleSetup.new()
	# Authored enemy numbers: this checks the stall fix, not difficulty.
	setup.rules = (load("res://data/rules/core_rules.tres") as RulesData).duplicate() as RulesData
	BattleFixture.neutral_difficulty(setup.rules)
	setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
	setup.fathom = 0
	setup.rng_seed = SEED
	setup.max_seconds = 300.0
	setup.add_hero(load("res://data/classes/affineur.tres") as ClassData)
	var row: Dictionary = FightRunner.run_one(setup, "batch")
	# The fix under test is the stall: the fight ends inside the time limit. With
	# the Affineur's page deck the seed can be won or lost (balance is not
	# checked here).
	assert_ne(row["outcome"], "timeout", "seed %d" % SEED)
	assert_lt(float(row["seconds"]), 300.0)
	if row["outcome"] == "win":
		var monsters: Dictionary = row["monsters"]
		assert_eq(int(monsters["killed"]) + int(monsters["fled"]), int(monsters["spawned"]))
