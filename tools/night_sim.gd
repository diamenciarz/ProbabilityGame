extends SceneTree
## Whole-Night harness: Night 1 fights (Lamp Quay, Brewer's Steps, Tallow Lock) then Old Gloam, played in a row.
## HP carries over. After each fight every hero heals heal_pct of max HP (rounded up, capped); a Ghost or downed hero
## restarts from 0 so it comes back at heal_pct. After fights 1-3 a hero below patch_below percent of max HP takes
## Patch Up (skip the card, heal patch_pct more). Everyone starts the Night at full HP. Local harness only.
##   godot --headless --path ROOT -s tools/night_sim.gd -- --nights N --seed S --players P --classes a,b --bot batch --out f.json
##        [--heal 30] [--patch 40] [--patch_below 40] [--fathom 0]
func _init() -> void:
	var a: Dictionary = {"nights": "20", "seed": "1", "players": "1", "classes": "stoker", "bot": "batch", "out": "/tmp/night.json", "heal": "30", "patch": "40", "patch_below": "40", "fathom": "0"}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i + 1 < args.size():
		a[args[i].trim_prefix("--")] = args[i + 1]
		i += 2
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	var content: NightContent = NightContent.load_night()
	var master: SimRng = SimRng.new(int(a["seed"]))
	var cls: PackedStringArray = String(a["classes"]).split(",")
	var heal_pct: int = int(a["heal"])
	var patch_pct: int = int(a["patch"])
	var patch_below: int = int(a["patch_below"])
	var node_ids: Array[int] = []
	var nodes: Array[MapNodeData] = content.night.map.nodes
	for n: int in nodes.size():
		if nodes[n].kind != MapNodeData.Kind.WORKSHOP:
			node_ids.append(n)
	var rows: Array = []
	for night: int in int(a["nights"]):
		var hp_in: Array[int] = []
		var players: int = int(a["players"])
		var hp_carry: Array[int] = []
		hp_carry.resize(players)
		hp_carry.fill(-1)
		var fights_won: int = 0
		var fight_rows: Array = []
		var patches: int = 0
		var timeouts: int = 0
		var lost_at: int = -1
		for fi: int in node_ids.size():
			if int(a.get("only", "-1")) >= 0 and fi != int(a["only"]):
				continue
			var run: CampaignRun = CampaignRun.start(content, master.fork())
			run.party_size = players
			run.node_index = node_ids[fi]
			run.tide_index = 0
			var setup: BattleSetup = BattleSetup.new()
			setup.rules = rules
			setup.encounter = run.current_encounter()
			setup.fathom = int(a["fathom"])
			setup.rng_seed = master.fork().get_seed()
			for p: int in players:
				setup.add_hero(load("res://data/classes/%s.tres" % cls[p % cls.size()]) as ClassData)
			var battle: Battle = Battle.new(setup)
			var heroes: Array[Unit] = battle.heroes()
			var start_hp: Array = []
			for p: int in heroes.size():
				if hp_carry[p] >= 0:
					heroes[p].hp = mini(hp_carry[p], heroes[p].max_hp)
				start_hp.append(heroes[p].hp)
			var bot: BotPolicy = BotPolicy.new(rules, a["bot"])
			while not battle.ended:
				for c: BattleCommand in bot.decide(battle):
					battle.submit(c)
				battle.step()
			var res: Dictionary = battle.result()
			var won: bool = bool(res["win"])
			var timed_out: bool = String(res["outcome"]) == "timeout"
			if timed_out:
				timeouts += 1
				# A stalled fight is excused (counted as cleared, HP as it stood); strict mode reads timeouts == 0.
				won = true
			var end_hp: Array = []
			for p: int in heroes.size():
				var u: Unit = heroes[p]
				var h: int = 0 if (u.hero.downed or u.hero.ghost or not u.alive) else u.hp
				end_hp.append(h)
				var mx: int = u.max_hp
				var healed: int = mini(mx, h + int(ceil(float(mx * heal_pct) / 100.0)))
				var patched: bool = false
				if fi < node_ids.size() - 1 and patch_pct > 0 and healed * 100 < patch_below * mx:
					healed = mini(mx, healed + int(ceil(float(mx * patch_pct) / 100.0)))
					patched = true
					patches += 1
				hp_carry[p] = healed
			var alive: Array = []
			for m: Unit in battle.monsters():
				alive.append("%s@%d,%d hp%d" % [m.enemy.id if m.enemy != null else "?", m.hex.x, m.hex.y, m.hp])
			fight_rows.append({"alive": alive, "bells": battle.bell_index, "won": won, "seconds": res["seconds"], "start_hp": start_hp, "end_hp": end_hp, "outcome": res["outcome"]})
			if not won:
				lost_at = fi
				break
			fights_won += 1
		rows.append({"win": fights_won == node_ids.size(), "timeouts": timeouts, "fights_won": fights_won, "lost_at": lost_at, "patches": patches, "fights": fight_rows})
	var fa: FileAccess = FileAccess.open(a["out"], FileAccess.WRITE)
	fa.store_string(JSON.stringify({"args": a, "rows": rows}))
	fa.close()
	quit(0)
