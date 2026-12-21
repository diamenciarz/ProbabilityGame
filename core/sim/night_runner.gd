class_name NightRunner
extends RefCounted
## Plays whole Nights headlessly: every fight node of the Night's map in order,
## the boss last, with hero HP carried between fights by
## RunHp. A won fight heals `fight_heal_percent`. Decks stay the class starter
## deck.
##
## A fight that times out with a hero standing counts as cleared, with HP as it
## stood, and is counted in `timeouts`. A loss ends the Night.

## Options: players (int), classes (Array of class ids, repeated to fill the
## party), fathom (int), bot (batch, keep1 or asap), max_seconds (float per
## fight), night_path (res:// path of a NightData).
static func run_batch(count: int, batch_seed: int, options: Dictionary = {}) -> Dictionary:
	var rules: RulesData = load(FightRunner.RULES_PATH) as RulesData
	var content: NightContent = NightContent.load_night(String(options.get("night_path", NightContent.NIGHT1_PATH)))
	var master: SimRng = SimRng.new(batch_seed)
	var players: int = int(options.get("players", 1))
	var class_ids: PackedStringArray = FightRunner._class_ids(options)
	var nights: Array = []
	var wins: int = 0
	var fights_won: int = 0
	var timeouts: int = 0
	var lost_at: Dictionary = {}
	for i: int in count:
		var row: Dictionary = run_night(content, rules, master.fork(), options)
		row["index"] = i
		nights.append(row)
		if bool(row["win"]):
			wins += 1
		else:
			var key: String = String(row["lost_at"])
			lost_at[key] = int(lost_at.get(key, 0)) + 1
		fights_won += int(row["fights_won"])
		timeouts += int(row["timeouts"])
	return {
		"seed": batch_seed,
		"nights": count,
		"players": players,
		"classes": Array(class_ids),
		"fathom": int(options.get("fathom", 0)),
		"bot": String(options.get("bot", "batch")),
		"fight_heal_percent": rules.fight_heal_percent,
		"summary": {
			"win_rate": float(wins) / float(count) if count > 0 else 0.0,
			"mean_fights_won": float(fights_won) / float(count) if count > 0 else 0.0,
			"lost_at": lost_at,
			"timeouts": timeouts,
		},
		"results": nights,
	}


## The fight nodes of a Night in map order.
static func fight_nodes(content: NightContent) -> Array[int]:
	var out: Array[int] = []
	var nodes: Array[MapNodeData] = content.night.map.nodes
	for n: int in nodes.size():
		out.append(n)
	return out


## One Night from full HP. `rng` gives one forked seed per fight.
## Returns win, fights_won, lost_at (node id of the lost fight, "" on a win),
## timeouts and one row per fight played.
static func run_night(content: NightContent, rules: RulesData, rng: SimRng, options: Dictionary = {}) -> Dictionary:
	var players: int = int(options.get("players", 1))
	var class_ids: PackedStringArray = FightRunner._class_ids(options)
	var fathom: int = int(options.get("fathom", 0))
	var bot_mode: String = String(options.get("bot", "batch"))
	var max_seconds: float = float(options.get("max_seconds", 300.0))
	var run: CampaignRun = CampaignRun.start(content, rng.fork())
	run.party_size = players
	var run_hp: RunHp = RunHp.new()
	var nodes: Array[int] = fight_nodes(content)
	var fights: Array = []
	var fights_won: int = 0
	var timeouts: int = 0
	var lost_at: String = ""
	for fi: int in nodes.size():
		run.node_index = nodes[fi]
		run.tide_index = 0
		var node: MapNodeData = run.current_node()
		var setup: BattleSetup = BattleSetup.new()
		setup.rules = rules
		setup.encounter = run.current_encounter()
		setup.fathom = fathom
		setup.max_seconds = max_seconds
		if setup.encounter != null and setup.encounter.rhythm:
			setup.max_seconds = maxf(max_seconds, 480.0)
			setup.brass_early = setup.encounter.brass_early
			setup.weight_signs_set = setup.encounter.weight_signs_set
		setup.rng_seed = rng.fork().get_seed()
		var start_hp: Array = []
		for p: int in players:
			var cid: String = class_ids[p % class_ids.size()]
			var hero: HeroSetup = setup.add_hero(load(FightRunner.CLASS_DIR.path_join(cid + ".tres")) as ClassData)
			hero.start_hp = run_hp.start_hp(hero.player_id)
		var res: Dictionary = FightRunner.run_one(setup, bot_mode)
		var outcome: String = String(res["outcome"])
		var heroes: Array = res["heroes"]
		var end_hp: Array = []
		var max_hp: Array = []
		var standing: bool = false
		for h: Variant in heroes:
			var hr: Dictionary = h as Dictionary
			var hp: int = maxi(0, int(hr["end_hp"]))
			end_hp.append(hp)
			max_hp.append(int(hr["max_hp"]))
			standing = standing or hp > 0
		# start_hp is the HP each hero actually began with (full when RunHp had none).
		for p: int in heroes.size():
			var carried: int = run_hp.start_hp(int((heroes[p] as Dictionary)["player"]))
			start_hp.append(int(max_hp[p]) if carried < 0 else mini(carried, int(max_hp[p])))
		var timed_out: bool = outcome == "timeout" and standing
		var cleared: bool = outcome == "win" or timed_out
		if timed_out:
			timeouts += 1
		if cleared:
			fights_won += 1
			run_hp.after_fight(heroes, rules)
		fights.append({
			"node": String(node.id) if node != null else "",
			"outcome": outcome,
			"cleared": cleared,
			"seconds": res["seconds"],
			"start_hp": start_hp,
			"end_hp": end_hp,
			"max_hp": max_hp,
		})
		if not cleared:
			lost_at = String(node.id) if node != null else str(fi)
			break
	return {
		"win": lost_at.is_empty() and fights_won == nodes.size(),
		"fights_won": fights_won,
		"lost_at": lost_at,
		"timeouts": timeouts,
		"fights": fights,
	}

