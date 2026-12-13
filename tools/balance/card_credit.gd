extends SceneTree
## Per-card utility credit, read from the battle event log. Tools only; core is untouched.
##   godot --headless -s tools/balance/card_credit.gd -- --class C --fights N --seed S --out f.json [--bot batch] [--fathom 0]
##
## Attribution: a play owns the events from its card_played until the next card_played. A rite card also owns the
## window from rite_started until rite_ended. Damage the sim credits to another card stays with that card; a rite
## is credited with the extra its hits carry (Keen Eye) only through the hit count, an estimate.

var rows: Dictionary = {}

const SELF_HARM := ["steam_dash", "boiler", "backlash", "recoil"]

func row(card: String) -> Dictionary:
	if not rows.has(card):
		rows[card] = {"plays": 0, "damage_credited": 0, "damage_uncredited_after_play": 0, "burst_after_play": 0, "parried": 0,
			"heal": 0, "ward": 0, "status_applied": 0, "summons": 0, "answers": 0, "pushes": 0, "volleys": 0,
			"bell_moved": 0, "bell_seconds_saved": 0.0, "slots_jammed_by_card": 0,
			"rite_plays": 0, "rite_seconds": 0.0, "hits_on_monsters_in_rite": 0, "hero_hits_taken_in_rite": 0,
			"hero_damage_taken_in_rite": 0, "plays_in_rite": 0, "proving_applied_in_rite": 0, "heals_in_rite": 0,
			"prevented": 0, "dealt_bonus": 0, "cooldown_seconds": 0.0, "heal_from_card": 0,
			"flock_taken": 0, "bump_avoided": 0}
	return rows[card]

func _init() -> void:
	var a: Dictionary = {"class": "stoker", "fights": "50", "seed": "1", "out": "/tmp/cc.json", "bot": "batch", "fathom": "0"}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i + 1 < args.size():
		a[args[i].trim_prefix("--")] = args[i + 1]
		i += 2
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	var master: SimRng = SimRng.new(int(a["seed"]))
	var total_ticks: int = 0
	var all_plays: int = 0
	var wins: int = 0
	var total_secs: float = 0.0
	for f: int in int(a["fights"]):
		var setup: BattleSetup = BattleSetup.new()
		setup.rules = rules
		setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
		setup.fathom = int(a["fathom"])
		setup.rng_seed = master.fork().get_seed()
		setup.add_hero(load("res://data/classes/%s.tres" % a["class"]) as ClassData)
		var battle: Battle = Battle.new(setup)
		var bot: BotPolicy = BotPolicy.new(rules, a["bot"])
		while not battle.ended:
			for c: BattleCommand in bot.decide(battle):
				battle.submit(c)
			battle.step()
		var res: Dictionary = battle.result()
		if res["win"]:
			wins += 1
		total_secs += float(res["seconds"])
		all_plays += int(res["heroes"][0]["cards_played"])
		analyse(battle)
	var out: Dictionary = {"class": a["class"], "fights": int(a["fights"]), "wins": wins, "plays_per_second_all": float(all_plays) / maxf(total_secs, 1.0), "cards": rows}
	var fa: FileAccess = FileAccess.open(a["out"], FileAccess.WRITE)
	fa.store_string(JSON.stringify(out, "\t"))
	fa.close()
	quit(0)

func analyse(battle: Battle) -> void:
	var hid: int = battle.heroes()[0].id
	var monster: Dictionary = {}
	var summon_owner: Dictionary = {}
	for u: Unit in battle.units:
		if u.team == Unit.Team.MONSTERS and not u.is_hero():
			monster[u.id] = true
		if u.kind == Unit.Kind.SUMMON:
			summon_owner[u.id] = u.owner_id
	var resolving: String = ""
	var rite: String = ""
	var rite_start: int = 0
	var last_bell: int = 0
	var bell_ticks: int = 120
	for e: BattleEvent in battle.events:
		var key: String = String(e.key)
		match e.type:
			BattleEvent.Type.BELL:
				last_bell = e.tick
			BattleEvent.Type.CARD_PLAYED:
				if e.actor != hid:
					continue
				resolving = key
				row(resolving)["plays"] = int(row(resolving)["plays"]) + 1
				if rite != "" and key != rite:
					row(rite)["plays_in_rite"] = int(row(rite)["plays_in_rite"]) + 1
			BattleEvent.Type.RITE_STARTED:
				if e.actor == hid:
					rite = key
					rite_start = e.tick
					row(rite)["rite_plays"] = int(row(rite)["rite_plays"]) + 1
			BattleEvent.Type.RITE_ENDED:
				if rite != "" and rite == key:
					row(rite)["rite_seconds"] = float(row(rite)["rite_seconds"]) + float(e.tick - rite_start) / 30.0
					rite = ""
			BattleEvent.Type.DAMAGE:
				if e.target == hid:
					for part0: Dictionary in e.prevented:
						var pc0: String = String(part0.get("card", ""))
						if pc0 != "":
							row(pc0)["prevented"] = int(row(pc0)["prevented"]) + int(part0.get("amount", 0))
							if String(e.key) in SELF_HARM:
								row(pc0)["prevented_self"] = int(row(pc0).get("prevented_self", 0)) + int(part0.get("amount", 0))
					if rite != "" and not SELF_HARM.has(key):
						row(rite)["hero_hits_taken_in_rite"] = int(row(rite)["hero_hits_taken_in_rite"]) + 1
						row(rite)["hero_damage_taken_in_rite"] = int(row(rite)["hero_damage_taken_in_rite"]) + e.amount
					continue
				if not monster.has(e.target):
					continue
				var owner: String = String(e.source_card)
				if owner != "":
					row(owner)["damage_credited"] = int(row(owner)["damage_credited"]) + e.amount
				elif (e.source_hero == hid or summon_owner.get(e.actor, -1) == hid) and resolving != "":
					row(resolving)["damage_uncredited_after_play"] = int(row(resolving)["damage_uncredited_after_play"]) + e.amount
				if rite != "" and (e.source_hero == hid or e.actor == hid):
					row(rite)["hits_on_monsters_in_rite"] = int(row(rite)["hits_on_monsters_in_rite"]) + 1
				for part: Dictionary in e.prevented:
					var pcard: String = String(part.get("card", ""))
					if pcard != "":
						row(pcard)["prevented"] = int(row(pcard)["prevented"]) + int(part.get("amount", 0))
				for part2: Dictionary in e.dealt_bonus:
					var bcard: String = String(part2.get("card", ""))
					if bcard != "":
						row(bcard)["dealt_bonus"] = int(row(bcard)["dealt_bonus"]) + int(part2.get("amount", 0))
				if e.flock_taken > 0 and e.flock_card != &"":
					row(String(e.flock_card))["flock_taken"] = int(row(String(e.flock_card))["flock_taken"]) + e.flock_taken
			BattleEvent.Type.BURST:
				if resolving != "":
					row(resolving)["burst_after_play"] = int(row(resolving)["burst_after_play"]) + 1
			BattleEvent.Type.PARRIED:
				if resolving != "" and e.target == hid:
					row(resolving)["parried"] = int(row(resolving)["parried"]) + 1
			BattleEvent.Type.HEAL:
				if e.source_card != &"":
					row(String(e.source_card))["heal_from_card"] = int(row(String(e.source_card))["heal_from_card"]) + e.amount
				if e.target == hid:
					if rite != "":
						row(rite)["heals_in_rite"] = int(row(rite)["heals_in_rite"]) + e.amount
					elif resolving != "":
						row(resolving)["heal"] = int(row(resolving)["heal"]) + e.amount
			BattleEvent.Type.COOLDOWN_REFUND:
				if e.source_card != &"":
					row(String(e.source_card))["cooldown_seconds"] = float(row(String(e.source_card))["cooldown_seconds"]) + float(e.amount) / 3000.0
			BattleEvent.Type.BUMP_AVOIDED:
				if e.source_card != &"":
					row(String(e.source_card))["bump_avoided"] = int(row(String(e.source_card))["bump_avoided"]) + e.amount
			BattleEvent.Type.WARD_GAINED:
				if e.target == hid and resolving != "":
					row(resolving)["ward"] = int(row(resolving)["ward"]) + e.amount
			BattleEvent.Type.STATUS_APPLIED:
				if rite != "" and key == "proving":
					row(rite)["proving_applied_in_rite"] = int(row(rite)["proving_applied_in_rite"]) + e.amount if e.amount > 0 else int(row(rite)["proving_applied_in_rite"]) + 1
				elif resolving != "" and key.begins_with(resolving):
					row(resolving)["status_applied"] = int(row(resolving)["status_applied"]) + 1
			BattleEvent.Type.SUMMONED:
				if e.actor == hid and resolving != "":
					row(resolving)["summons"] = int(row(resolving)["summons"]) + 1
			BattleEvent.Type.BELL_MOVED:
				if resolving != "":
					row(resolving)["bell_moved"] = int(row(resolving)["bell_moved"]) + 1
					row(resolving)["bell_seconds_saved"] = float(row(resolving)["bell_seconds_saved"]) + maxf(float((last_bell + bell_ticks) - e.amount) / 30.0, 0.0)
			BattleEvent.Type.SLOT_JAMMED:
				if resolving != "":
					row(resolving)["slots_jammed_by_card"] = int(row(resolving)["slots_jammed_by_card"]) + 1
			BattleEvent.Type.ANSWER:
				if resolving != "":
					row(resolving)["answers"] = int(row(resolving)["answers"]) + 1
			BattleEvent.Type.PUSHED:
				if resolving != "" and e.actor == hid:
					row(resolving)["pushes"] = int(row(resolving)["pushes"]) + 1
			BattleEvent.Type.VOLLEY:
				if resolving != "":
					row(resolving)["volleys"] = int(row(resolving)["volleys"]) + 1
			_:
				pass
	if rite != "":
		row(rite)["rite_seconds"] = float(row(rite)["rite_seconds"]) + float(battle.tick - rite_start) / 30.0
