class_name FightRunner
extends RefCounted
## Runs real fights headlessly: a party driven by BotPolicy against an
## encounter, one forked RNG seed per fight.

const RULES_PATH: String = "res://data/rules/core_rules.tres"
const ENCOUNTER_PATH: String = "res://data/encounters/standard.tres"
const CLASS_DIR: String = "res://data/classes"


## Options: players (int), classes (Array of class ids, repeated to fill the
## party; omitted means the first class in class_registry()), fathom (int),
## modifiers (Array of modifier ids), max_seconds (float),
## bot (play policy: batch, keep1 or asap), encounter (id under data/encounters/,
## default standard).
static func run_batch(count: int, batch_seed: int, options: Dictionary = {}) -> Dictionary:
	var rules: RulesData = load(RULES_PATH) as RulesData
	var encounter_id: String = String(options.get("encounter", "standard"))
	var encounter: EncounterData = load("res://data/encounters/%s.tres" % encounter_id) as EncounterData
	var players: int = int(options.get("players", 1))
	var class_ids: PackedStringArray = _class_ids(options)
	var fathom: int = int(options.get("fathom", 0))
	var mod_ids: PackedStringArray = PackedStringArray(options.get("modifiers", []))
	var max_seconds: float = float(options.get("max_seconds", 300.0))
	var bot_mode: String = String(options.get("bot", "batch"))
	var master: SimRng = SimRng.new(batch_seed)
	var fights: Array = []
	var wins: int = 0
	var total_seconds: float = 0.0
	var win_seconds: float = 0.0
	var hero_fights: int = 0
	var hp_lost: int = 0
	var plays: int = 0
	var hero_seconds: float = 0.0
	var volleys: int = 0
	var volley_bonus: int = 0
	var moves: int = 0
	var combos: int = 0
	var fizzles: int = 0
	var skid_count: int = 0
	var cards: Dictionary = {}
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
		var row: Dictionary = run_one(setup, bot_mode)
		row["index"] = i
		row["seed"] = setup.rng_seed
		fights.append(row)
		if bool(row["win"]):
			wins += 1
			win_seconds += float(row["seconds"])
		total_seconds += float(row["seconds"])
		combos += int(row["combos"])
		fizzles += int(row["combos_fizzled"])
		skid_count += int(row["monsters"]["skids"])
		for hero: Dictionary in row["heroes"]:
			hero_fights += 1
			hp_lost += int(hero["damage_taken"])
			plays += int(hero["cards_played"])
			hero_seconds += float(row["seconds"])
			volleys += int(hero["volleys"])
			volley_bonus += int(hero["volley_bonus_damage"])
			moves += int(hero["moves"])
			var hero_cards: Dictionary = hero["cards"]
			for id: String in hero_cards:
				var c: Dictionary = hero_cards[id]
				if not cards.has(id):
					cards[id] = {"plays": 0, "damage": 0, "indirect_damage": 0, "volleys": 0, "volley_bonus_damage": 0}
				for k: String in ["plays", "damage", "indirect_damage", "volleys", "volley_bonus_damage"]:
					cards[id][k] = int(cards[id][k]) + int(c[k])
	var card_ids: Array = cards.keys()
	card_ids.sort()
	var card_rows: Dictionary = {}
	for id: String in card_ids:
		card_rows[id] = cards[id]
	return {
		"seed": batch_seed,
		"fights": count,
		"players": players,
		"classes": Array(class_ids),
		"fathom": fathom,
		"modifiers": Array(mod_ids),
		"bot": bot_mode,
		"encounter": encounter_id,
		"tick_rate": rules.tick_rate,
		"summary": {
			"win_rate": float(wins) / float(count) if count > 0 else 0.0,
			"mean_seconds": total_seconds / float(count) if count > 0 else 0.0,
			"mean_win_seconds": win_seconds / float(wins) if wins > 0 else 0.0,
			"mean_hp_lost_per_hero": float(hp_lost) / float(hero_fights) if hero_fights > 0 else 0.0,
			"cards_per_second_per_hero": float(plays) / hero_seconds if hero_seconds > 0.0 else 0.0,
			"volleys": volleys,
			"volley_bonus_damage": volley_bonus,
			"moves": moves,
			"combos": combos,
			"combos_fizzled": fizzles,
			"skids": skid_count,
			"cards": card_rows,
		},
		"results": fights,
	}


## Every class in data/classes. Starter classes come first, in the order stored
## in data/progression/starter_unlocks.tres, then every other class by id.
## The first entry is the class used when a fight is started without one.
static func class_registry() -> Array[ClassData]:
	var by_id: Dictionary[String, ClassData] = {}
	var files: PackedStringArray = ResourceLoader.list_directory(CLASS_DIR)
	for file_name: String in files:
		if not file_name.ends_with(".tres"):
			continue
		var loaded: ClassData = load(CLASS_DIR.path_join(file_name)) as ClassData
		if loaded == null or String(loaded.id).is_empty():
			continue
		by_id[String(loaded.id)] = loaded
	var order: PackedStringArray = PackedStringArray()
	var seen: Dictionary[String, bool] = {}
	var starters: Resource = load("res://data/progression/starter_unlocks.tres")
	if starters != null:
		var starter_ids: Variant = starters.get("starter_classes")
		if starter_ids is Array:
			for raw: Variant in starter_ids:
				var key: String = String(raw)
				if by_id.has(key) and not seen.has(key):
					order.append(key)
					seen[key] = true
	var rest: PackedStringArray = PackedStringArray()
	for key: String in by_id:
		if not seen.has(key):
			rest.append(key)
	rest.sort()
	for key: String in rest:
		order.append(key)
	var out: Array[ClassData] = []
	for key: String in order:
		out.append(by_id[key])
	return out


static func _class_ids(options: Dictionary) -> PackedStringArray:
	if options.has("classes"):
		return PackedStringArray(options["classes"])
	var registry: Array[ClassData] = class_registry()
	assert(not registry.is_empty(), "class registry is empty")
	return PackedStringArray([String(registry[0].id)])


## Runs one fight with the bot to the end and returns Battle.result().
static func run_one(setup: BattleSetup, bot_mode: String = "batch") -> Dictionary:
	var battle: Battle = Battle.new(setup)
	var bot: BotPolicy = BotPolicy.new(setup.rules, bot_mode)
	while not battle.ended:
		for c: BattleCommand in bot.decide(battle):
			battle.submit(c)
		battle.step()
	return battle.result()
