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
## default standard), night (bool: the fights are one Night, so hero HP carries
## from a won fight to the next, with the heal from RulesData; a lost fight
## starts a fresh night).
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
	var night: bool = bool(options.get("night", false))
	var run_hp: RunHp = RunHp.new()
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
			var hero: HeroSetup = setup.add_hero(load(CLASS_DIR.path_join(cid + ".tres")) as ClassData)
			if night:
				hero.start_hp = run_hp.start_hp(hero.player_id)
		var row: Dictionary = run_one(setup, bot_mode)
		if night:
			if bool(row["win"]):
				run_hp.after_fight(row["heroes"], rules)
			else:
				run_hp.reset()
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
## A boss with party scale also records how that scale fired: party_at_start,
## the add cap, the add attention wait, rings per Toll Ring, heroes per
## Clapper Swing, and adds that surfaced together. Other fights omit them.
static func run_one(setup: BattleSetup, bot_mode: String = "batch") -> Dictionary:
	var battle: Battle = Battle.new(setup)
	var bot: BotPolicy = BotPolicy.new(setup.rules, bot_mode)
	var scale: PartyScaleData = battle._spawning.party_scale()
	var rings: Array[int] = []
	var swings: Array[int] = []
	var spawns: Array[int] = []
	var attention: int = -1
	while not battle.ended:
		for c: BattleCommand in bot.decide(battle):
			battle.submit(c)
		var mark: int = battle.events.size()
		battle.step()
		if scale != null:
			attention = _note_party_scale(battle, scale, mark, rings, swings, spawns, attention)
	var row: Dictionary = battle.result()
	if scale != null:
		row["party_at_start"] = battle.party_at_start
		row["add_cap"] = battle.add_alive_cap()
		row["attention_wait"] = attention if attention >= 0 else _add_attention_wait(battle, scale)
		row["toll_rings"] = rings
		row["clapper_hits"] = swings
		row["toll_spawns"] = spawns
	return row


## Rings, swing coverage and adds that came up on this step.
## A clump Spawnling is not a toll batch, so it stays out of `toll_spawns`.
static func _note_party_scale(battle: Battle, scale: PartyScaleData, mark: int, rings: Array[int], swings: Array[int], spawns: Array[int], attention: int) -> int:
	var boss_id: StringName = &""
	if battle.setup.encounter != null and battle.setup.encounter.boss != null:
		boss_id = battle.setup.encounter.boss.id
	var surfaced: int = 0
	for i: int in range(mark, battle.events.size()):
		var e: BattleEvent = battle.events[i]
		if e.type == BattleEvent.Type.SURFACED and e.key != boss_id and e.detail != "clump":
			surfaced += 1
		elif e.type == BattleEvent.Type.TELEGRAPH_STARTED and scale.is_ring(e.key):
			rings.append(_ring_count(e.hexes.size()))
		elif e.type == BattleEvent.Type.TELEGRAPH_STARTED and scale.is_swing(e.key):
			swings.append(_heroes_covered(battle, e.hexes))
	if surfaced > 0:
		spawns.append(surfaced)
	if attention < 0:
		for u: Unit in battle.units:
			if u.kind == Unit.Kind.MONSTER and u.enemy != null and not u.enemy.boss:
				return battle._spawning.attention_wait_limit(u)
	return attention


## Bells an add waits on the attention cap. The boss keeps the full wait.
static func _add_attention_wait(battle: Battle, scale: PartyScaleData) -> int:
	for u: Unit in battle.units:
		if u.kind == Unit.Kind.MONSTER and u.enemy != null and not u.enemy.boss:
			return battle._spawning.attention_wait_limit(u)
	var sooner: int = scale.at(scale.attention_bells_sooner, battle.party_at_start)
	return maxi(0, battle.rules.routine_wait_bells - sooner)


## Concentric rings in a Toll Ring telegraph. Negative when the hex count is not a ring.
static func _ring_count(hexes: int) -> int:
	for n: int in range(1, 8):
		if 3 * n * (n + 1) == hexes:
			return n
	return -hexes


static func _heroes_covered(battle: Battle, hexes: Array[Vector2i]) -> int:
	var n: int = 0
	for u: Unit in battle.heroes():
		if u.alive and hexes.has(u.hex):
			n += 1
	return n
