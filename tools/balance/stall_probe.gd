extends SceneTree
## Why does a class not act? Plays 4-player (or solo) fights of one class with the
## `batch` bot and, every tick, files each active hero that played no card under
## one reason. Usage:
##   godot --headless -s tools/balance/stall_probe.gd -- --class notary_of_the_deep
##     --players 4 --fights 60 --seed 1 [--bot batch]
## Fights use the same seeds as FightRunner.run_batch (master.fork() per fight).
## Reasons (per hero-tick; they add up to the hero's active ticks):
##   played       the bot played a card this tick
##   cooldown     no card in hand can be played yet (all locked, or the hand is empty)
##   no_target    cards are ready but none has a legal target the bot accepts
##   ally_block   at least one ready card has no target only because an ally is
##                inside its area or line (a single-target card is never blocked)
##   drawback     the only ready, aimable cards carry drawbacks the bot holds
##   batch_wait   the bot holds ready cards for a bigger batch
## no_target is split further (`far` = no monster within the longest range of a
## ready card): in range but unaimable, or far with the Move on cooldown, far with
## a Move or Step issued, or far with the Move ready and nothing issued (no Motion face in
## the Tray, or a face but no hex that brings the hero closer).
## Also counted: Move commands refused for "ally needs a paid swap" (Substitution).

const REASONS: Array[String] = ["played", "cooldown", "no_target", "ally_block", "drawback", "batch_wait"]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var class_id: String = "notary_of_the_deep"
	var players: int = 4
	var fights: int = 60
	var seed_value: int = 1
	var mode: String = "batch"
	var i: int = 0
	while i < args.size() - 1:
		match args[i]:
			"--class": class_id = args[i + 1]
			"--players": players = int(args[i + 1])
			"--fights": fights = int(args[i + 1])
			"--seed": seed_value = int(args[i + 1])
			"--bot": mode = args[i + 1]
		i += 2
	var rules: RulesData = load(FightRunner.RULES_PATH) as RulesData
	var encounter: EncounterData = load(FightRunner.ENCOUNTER_PATH) as EncounterData
	var master: SimRng = SimRng.new(seed_value)
	var counts: Dictionary = {}
	for r: String in REASONS:
		counts[r] = 0
	var swap_refused: int = 0
	var split: Dictionary = {"near_unaimable": 0, "far_move_cooldown": 0, "far_moving": 0, "far_ready_no_motion_face": 0, "far_ready_no_better_hex": 0}
	var plays: int = 0
	var hero_seconds: float = 0.0
	var wins: int = 0
	var downed_ticks: int = 0
	for f: int in fights:
		var setup: BattleSetup = BattleSetup.new()
		setup.rules = rules
		setup.encounter = encounter
		setup.max_seconds = 300.0
		setup.rng_seed = master.fork().get_seed()
		for p: int in players:
			setup.add_hero(load(FightRunner.CLASS_DIR.path_join(class_id + ".tres")) as ClassData)
		var battle: Battle = Battle.new(setup)
		var bot: BotPolicy = BotPolicy.new(rules, mode)
		while not battle.ended:
			var cmds: Array[BattleCommand] = bot.decide(battle)
			var played: Dictionary[int, bool] = {}
			for c: BattleCommand in cmds:
				if c.type == BattleCommand.Type.PLAY_CARD:
					played[c.actor_id] = true
			for u: Unit in battle.heroes():
				if not u.alive or u.hero.downed or u.hero.ghost:
					downed_ticks += 1
					continue
				var why: String = "played" if played.has(u.id) else _idle_reason(battle, bot, u)
				counts[why] += 1
				if why == "no_target":
					split[_no_target_kind(battle, bot, u, cmds)] += 1
			for c: BattleCommand in cmds:
				battle.submit(c)
			var mark: int = battle.events.size()
			battle.step()
			for k: int in range(mark, battle.events.size()):
				var e: BattleEvent = battle.events[k]
				if e.type == BattleEvent.Type.COMMAND_REJECTED and str(e.detail).contains("paid swap"):
					swap_refused += 1
		var row: Dictionary = battle.result()
		if bool(row["win"]):
			wins += 1
		for h: Variant in row["heroes"]:
			plays += int((h as Dictionary)["cards_played"])
		hero_seconds += float(battle.tick) / float(rules.tick_rate) * float(players)
	var active: int = 0
	for r: String in REASONS:
		active += int(counts[r])
	print("%s %dp bot=%s seed %d, %d fights: win %.0f%%, %.3f plays/s/hero" % [class_id, players, mode, seed_value, fights, 100.0 * float(wins) / float(fights), float(plays) / hero_seconds])
	for r: String in REASONS:
		print("  %-11s %5.1f%% of active hero-ticks" % [r, 100.0 * float(counts[r]) / float(maxi(active, 1))])
	var far_total: int = 0
	for k: String in split:
		far_total += int(split[k])
	for k: String in split:
		print("    no_target / %-24s %5.1f%% of no_target" % [k, 100.0 * float(split[k]) / float(maxi(far_total, 1))])
	print("  downed/ghost hero-ticks: %.1f%% of all" % (100.0 * float(downed_ticks) / float(maxi(active + downed_ticks, 1))))
	print("  Substitution refused (ally needs a paid swap): %d" % swap_refused)
	quit(0)


## Why a hero that played no card this tick did not. Read-only: it asks the bot
## what it asked while deciding and issues nothing.
func _idle_reason(b: Battle, bot: BotPolicy, u: Unit) -> String:
	var ready: Array[CardData] = []
	for card: CardData in u.hero.hand.playable():
		if b.can_play(u, card):
			ready.append(card)
	if ready.is_empty():
		return "cooldown"
	var aimable: Array[CardData] = []
	var ally_blocked: bool = false
	for card: CardData in ready:
		if not bot._plan(b, u, card).is_empty():
			aimable.append(card)
		elif _ally_in_the_way(b, u, card):
			ally_blocked = true
	if aimable.is_empty():
		return "ally_block" if ally_blocked else "no_target"
	var free_ones: int = 0
	for card: CardData in aimable:
		if card.drawbacks.is_empty() or card.group == CardData.Group.RITES:
			free_ones += 1
	return "batch_wait" if free_ones > 0 else "drawback"


## Why a hero with ready cards but no aimable one stands there.
func _no_target_kind(b: Battle, bot: BotPolicy, u: Unit, cmds: Array[BattleCommand]) -> String:
	var reach: int = 0
	for card: CardData in u.hero.hand.playable():
		if b.can_play(u, card):
			reach = maxi(reach, card.range_hexes if card.target != CardData.Target.RADIUS else card.area)
	var nearest: int = 1000000
	for f: Unit in b.monsters():
		nearest = mini(nearest, HexCoord.distance_v(u.hex, f.hex))
	if nearest <= reach:
		return "near_unaimable"
	for c: BattleCommand in cmds:
		if c.actor_id == u.id and (c.type == BattleCommand.Type.MOVE or c.type == BattleCommand.Type.STEP or c.type == BattleCommand.Type.TAP_FACE):
			return "far_moving"
	if not u.hero.group(&"move").is_ready():
		return "far_move_cooldown"
	if bot._face_of(u.hero, Face.MOTION) == null:
		return "far_ready_no_motion_face"
	return "far_ready_no_better_hex"


## True when an ally standing in the card's area (or on a line it could take) is
## the only thing that makes the card unaimable.
func _ally_in_the_way(b: Battle, u: Unit, card: CardData) -> bool:
	var rad: int = 0
	if card.target == CardData.Target.ADJACENT:
		rad = 1
	elif card.target == CardData.Target.RADIUS:
		rad = card.area
	if rad > 0:
		var foe: bool = false
		var ally: bool = false
		for v: Unit in b.units:
			if v == u or not v.on_board() or HexCoord.distance_v(u.hex, v.hex) > rad:
				continue
			if v.team == u.team:
				ally = true
			else:
				foe = true
		return ally and foe
	if card.target == CardData.Target.LINE:
		for d: int in 6:
			var foe: bool = false
			var ally: bool = false
			for hx: Vector2i in b.board.line(u.hex, d, card.area):
				var v: Unit = b.board.unit_at(hx)
				if v != null:
					if v.team == u.team:
						ally = true
					else:
						foe = true
			if ally and foe:
				return true
	return false
