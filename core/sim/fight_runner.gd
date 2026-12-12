class_name FightRunner
extends RefCounted
## Runs real fights headlessly: a party driven by BotPolicy against an
## encounter, one forked RNG seed per fight.

const RULES_PATH: String = "res://data/rules/core_rules.tres"
const ENCOUNTER_PATH: String = "res://data/encounters/standard.tres"
const CLASS_DIR: String = "res://data/classes"


## Options: players (int), classes (Array of class ids, repeated to fill the
## party), fathom (int), modifiers (Array of modifier ids), max_seconds (float).
static func run_batch(count: int, batch_seed: int, options: Dictionary = {}) -> Dictionary:
	var rules: RulesData = load(RULES_PATH) as RulesData
	var encounter: EncounterData = load(ENCOUNTER_PATH) as EncounterData
	var players: int = int(options.get("players", 1))
	var class_ids: PackedStringArray = PackedStringArray(options.get("classes", ["stoker"]))
	var fathom: int = int(options.get("fathom", 0))
	var mod_ids: PackedStringArray = PackedStringArray(options.get("modifiers", []))
	var max_seconds: float = float(options.get("max_seconds", 300.0))
	var master: SimRng = SimRng.new(batch_seed)
	var fights: Array = []
	var wins: int = 0
	var total_seconds: float = 0.0
	for i: int in count:
		var setup: BattleSetup = BattleSetup.new()
		setup.rules = rules
		setup.encounter = encounter
		setup.fathom = fathom
		setup.max_seconds = max_seconds
		setup.rng_seed = master.fork().get_seed()
		for m: String in mod_ids:
			setup.modifiers.append(load("res://data/modifiers/%s.tres" % m) as ModifierData)
		for p: int in players:
			var cid: String = class_ids[p % class_ids.size()]
			setup.add_hero(load(CLASS_DIR.path_join(cid + ".tres")) as ClassData)
		var row: Dictionary = run_one(setup)
		row["index"] = i
		row["seed"] = setup.rng_seed
		fights.append(row)
		if bool(row["win"]):
			wins += 1
		total_seconds += float(row["seconds"])
	return {
		"seed": batch_seed,
		"fights": count,
		"players": players,
		"classes": Array(class_ids),
		"fathom": fathom,
		"modifiers": Array(mod_ids),
		"tick_rate": rules.tick_rate,
		"summary": {
			"win_rate": float(wins) / float(count) if count > 0 else 0.0,
			"mean_seconds": total_seconds / float(count) if count > 0 else 0.0,
		},
		"results": fights,
	}


## Runs one fight with the bot to the end and returns Battle.result().
static func run_one(setup: BattleSetup) -> Dictionary:
	var battle: Battle = Battle.new(setup)
	var bot: BotPolicy = BotPolicy.new(setup.rules)
	while not battle.ended:
		for c: BattleCommand in bot.decide(battle):
			battle.submit(c)
		battle.step()
	return battle.result()
