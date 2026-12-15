class_name RoadAutoplay
extends FightAutoplay
## The road smoke's goal-seeking player (docs/architecture.md, Road smoke).
## It reads the beat's open success goals and chases them through the fight
## screen's input, like a player who knows what the beat asks:
##
## - a card a goal names (card_plays, hits, kills) is held back from the batch
##   bot and fired only when the aim preview shows a play that meets the goal
##   (enough monsters hit, carrying the goal's statuses, the goal's enemy), with
##   the Force face the goal asks for in the Tray;
## - a Move goal (class_moves) keeps the Move for the moment the hero stands in
##   a monster telegraph, then moves out of every telegraph, through the most
##   monsters when the goal wants hits;
## - spots, covers and charges walk to the next work spot or tap a face;
## - everything else (all_down, events, the final fight) is the batch bot.
##
## A card whose preview never shows a monster on any aim (it works through
## lambs, wheels or another unit's attack) is left to the batch bot, and every
## hold is dropped while the hero is below `PANIC_HP_PERCENT`, so a goal it
## cannot reach costs the beat, never the run.

## Below this share of HP the bot stops holding cards for goals.
const PANIC_HP_PERCENT: int = 35
## Aims are re-read every this many ticks.
const THINK_TICKS: int = 5

var runner: RoadRunner
## Plays the goal layer made, by goal kind, for the smoke report.
var goal_plays: int = 0
var goal_moves: int = 0
var _held: Dictionary = {}
var _blind: Dictionary = {}
## Aims read per card with no monster on any of them.
var _blind_checks: Dictionary = {}
## A card is left to the batch bot after this many aim reads with no monster.
const BLIND_AFTER: int = 90


func _init(p_screen: FightScreen, p_bot: BotPolicy) -> void:
	super(p_screen, p_bot)
	runner = p_screen.road


func act() -> void:
	if runner == null or not runner.running():
		super.act()
		return
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	if u == null or not u.active():
		return
	_held = _held_cards(u)
	if _goal_step(b, u):
		return
	_bot_step(b, u)


## The batch bot's commands, minus the cards held for a goal and the Move
## kept for a telegraph.
func _bot_step(b: Battle, u: Unit) -> void:
	# While a Move goal is open and the Move is ready, the goal layer does the
	# dodging, so the Move is spent out of the telegraph.
	var keep_move: bool = _move_goal() != null and (not _in_danger(b, u) or b.move_option(u).reason.is_empty())
	var used_slots: Array[int] = []
	for c: BattleCommand in bot.decide(b):
		if c.actor_id != screen.session.hero_id:
			unsent += 1
			continue
		if c.type == BattleCommand.Type.PLAY_CARD and _held.has(c.card_id):
			continue
		if keep_move and (c.type == BattleCommand.Type.MOVE or (c.type == BattleCommand.Type.STEP and _in_danger(b, u))):
			continue
		_enter(c, used_slots)


func _goal_step(b: Battle, u: Unit) -> bool:
	for g: RoadGoalData in runner.beat.win:
		if runner.count(g) >= g.at_least:
			continue
		match g.counter:
			&"spots":
				return _walk_to_spot(b, u)
			&"covers":
				if _tap(u, Face.WARD):
					return true
			&"charges":
				if _tap(u, Face.FORCE):
					return true
			&"class_moves":
				if _move_for(b, u, g):
					return true
			&"card_plays", &"hits", &"kills":
				if _fire_for(b, u, g):
					return true
	return false


# --- Cards -------------------------------------------------------------------

## Cards an open goal names, unless the hero is in trouble or the card's aim
## never shows a monster.
func _held_cards(u: Unit) -> Dictionary:
	var out: Dictionary = {}
	if u.hp * 100 < PANIC_HP_PERCENT * u.max_hp:
		return out
	for g: RoadGoalData in runner.beat.win:
		if runner.count(g) >= g.at_least or not g.counter in [&"card_plays", &"hits", &"kills"]:
			continue
		if g.card != &"" and not _blind.has(g.card):
			out[g.card] = true
			if g.min_hits > 1 or not g.statuses.is_empty() or g.enemy != &"":
				# Keep the crowd alive for the big play: other damage waits.
				for c: CardData in u.hero.hand.slots:
					if c != null and c.id != g.card and bot._is_damage(c):
						out[c.id] = true
		elif g.card == &"" and (g.with_face or g.force_at_least > 0 or g.kills):
			# Any card counts, but only played the goal's way: the goal layer
			# plays the damage cards, and socketed cards wait for a face.
			for c: CardData in u.hero.hand.slots:
				if c != null and (bot._is_damage(c) or (not c.sockets.is_empty() and not _faces_ready(u, g))):
					out[c.id] = true
	return out


## Fires `g`'s card when an aim meets it. True when it fired.
func _fire_for(b: Battle, u: Unit, g: RoadGoalData) -> bool:
	if b.tick % THINK_TICKS != 0 or (g.card != &"" and not _held.has(g.card)):
		return false
	var need: int = maxi(1, g.min_hits) if g.counter == &"card_plays" else 1
	if not _faces_ready(u, g):
		return false
	for slot: int in u.hero.hand.slots.size():
		var card: CardData = u.hero.hand.slots[slot]
		if card == null or not u.hero.hand.clocks[slot].is_ready():
			continue
		# A goal for any card takes any damage card, aimed at the weakest
		# monster when the play must kill.
		if (g.card != &"" and card.id != g.card) or (g.card == &"" and not bot._is_damage(card)):
			continue
		var t: CardTargeting = b.card_targeting(u, slot)
		if not t.reason.is_empty():
			continue
		var cands: Array[Vector2i] = [u.hex]
		if t.pick != CardTargeting.Pick.NONE:
			cands = t.valid_hexes.duplicate()
		var best: Vector2i = u.hex
		var best_n: int = -1
		var any_monster: bool = false
		for h: Vector2i in cands:
			var p: AimPreview = b.aim_preview(u, slot, h)
			if not p.aimed or not p.reason.is_empty():
				continue
			var n: int = _score(b, u, p, g)
			if g.card == &"" and g.kills and n > 0:
				n = n * 100 - _weakest(b, p)
			if n > -100:
				any_monster = any_monster or _hits_any_monster(b, p)
			if n > best_n:
				best_n = n
				best = h
		if OS.get_environment("ROAD_BOT_DEBUG") != "":
			print("bot %s slot %d pick %d cands %d best %d any %s" % [g.card, slot, t.pick, cands.size(), best_n, any_monster])
		if not any_monster:
			_blind_checks[g.card] = int(_blind_checks.get(g.card, 0)) + 1
			if int(_blind_checks[g.card]) >= BLIND_AFTER:
				_blind[g.card] = true
			continue
		_blind_checks[g.card] = 0
		if best_n < need:
			continue
		if (g.with_face or g.force_at_least > 0) and (u.hero.socket_slot != slot or u.hero.socketed_count() == 0):
			# The faces go in on this tick and the card fires on a later one,
			# as a dice key press comes before the aim click: the road reads
			# the socketed faces between the two.
			if _socket(b, u, slot) > 0:
				return true
		screen.press_slot(slot)
		if screen.mode == FightScreen.Mode.CARD:
			screen.click_hex(best)
		if screen.mode != FightScreen.Mode.IDLE:
			screen.cancel()
		goal_plays += 1
		return true
	return false


## Monsters the aim would hit that `g` counts; a big minus when it would hurt
## the hero or the neighbour.
func _score(b: Battle, u: Unit, p: AimPreview, g: RoadGoalData) -> int:
	for h: Vector2i in p.friendly_hexes:
		var v: Unit = b.board.unit_at(h)
		if v != null and (v == u or v.id == runner.ally_id):
			return -100
	var n: int = 0
	for h: Vector2i in p.hit_hexes:
		var m: Unit = b.board.unit_at(h)
		if m == null or not m.alive or m.kind != Unit.Kind.MONSTER:
			continue
		if g.enemy != &"" and (m.enemy == null or m.enemy.id != g.enemy):
			continue
		var ok: bool = true
		for st: StringName in g.statuses:
			if m.stacks(st) < maxi(1, g.stacks_at_least):
				ok = false
		if ok:
			n += 1
	return n


## Puts a face from each dice group the card's sockets read into it, as
## the dice keys do with the card selected. Returns the faces sent.
func _socket(b: Battle, u: Unit, slot: int) -> int:
	var n: int = 0
	for group: StringName in u.hero.dice_group_ids():
		if b.socket_pick(u, slot, group).reason.is_empty():
			screen.session.send(BattleCommand.socket_face(b.tick, u.id, slot, group))
			n += 1
	return n


## HP of the weakest monster `p` hits.
func _weakest(b: Battle, p: AimPreview) -> int:
	var low: int = 99
	for h: Vector2i in p.hit_hexes:
		var m: Unit = b.board.unit_at(h)
		if m != null and m.alive and m.kind == Unit.Kind.MONSTER:
			low = mini(low, m.hp)
	return low


func _hits_any_monster(b: Battle, p: AimPreview) -> bool:
	for h: Vector2i in p.hit_hexes:
		var m: Unit = b.board.unit_at(h)
		if m != null and m.alive and m.kind == Unit.Kind.MONSTER:
			return true
	return false


## The Tray holds what `g` asks the play to carry (a face, enough Force).
func _faces_ready(u: Unit, g: RoadGoalData) -> bool:
	if not g.with_face and g.force_at_least <= 0:
		return true
	for f: Face in u.hero.tray:
		if f.count(Face.FORCE) >= maxi(1, g.force_at_least) or (g.with_face and g.force_at_least <= 0 and not f.is_blank()):
			return true
	return false


# --- Moves -------------------------------------------------------------------

func _move_goal() -> RoadGoalData:
	for g: RoadGoalData in runner.beat.win:
		if g.counter == &"class_moves" and runner.count(g) < g.at_least:
			return g
	return null


func _hostile(b: Battle) -> Dictionary:
	var out: Dictionary = {}
	for it: Intent in b.intents:
		if b.hostile(it):
			for h: Vector2i in b.intent_hexes(it):
				out[h] = true
	return out


func _in_danger(b: Battle, u: Unit) -> bool:
	return _hostile(b).has(u.hex)


## Uses the Move for `g`: out of a telegraph (and through monsters when `g`
## wants hits). True when it moved.
func _move_for(b: Battle, u: Unit, g: RoadGoalData) -> bool:
	var danger: Dictionary = _hostile(b)
	if g.out_of_telegraph and not danger.has(u.hex):
		return false
	var mo: MoveOption = b.move_option(u)
	if OS.get_environment("ROAD_BOT_DEBUG") != "":
		print("bot move danger %s reason '%s' dests %d" % [danger.has(u.hex), mo.reason, mo.destinations.size()])
	if not mo.reason.is_empty() or mo.destinations.is_empty():
		return false
	var pick: Vector2i = u.hex
	var best: int = -1000
	for d: Vector2i in mo.destinations:
		if danger.has(d) and g.out_of_telegraph:
			continue
		var hits: int = 0
		var path: Array = mo.paths.get(d, [])
		for h: Variant in path:
			var m: Unit = b.board.unit_at(h as Vector2i)
			if m != null and m.alive and m.kind == Unit.Kind.MONSTER:
				hits += 1
		var score: int = hits * 10 - HexCoord.distance_v(d, u.hex) - (100 if danger.has(d) else 0)
		if score > best:
			best = score
			pick = d
	if pick == u.hex or (g.min_hits > 0 and not g.out_of_telegraph and best < g.min_hits * 10 - 10):
		return false
	screen.press_move()
	if screen.mode == FightScreen.Mode.MOVE:
		screen.click_hex(pick)
	if screen.mode != FightScreen.Mode.IDLE:
		screen.cancel()
	goal_moves += 1
	return true


# --- Work spots and taps (Out the Door) --------------------------------------

func _tap(u: Unit, symbol: StringName) -> bool:
	for f: Face in u.hero.tray:
		if f.has(symbol) and not f.has(Face.MOTION):
			screen.press_face(f.uid, false)
			return true
	return false


func _walk_to_spot(b: Battle, u: Unit) -> bool:
	var goal: Vector2i = Vector2i.ZERO
	var best: int = 1000
	for s: Vector2i in runner.beat.spots:
		var d: int = HexCoord.distance_v(s, u.hex)
		if d > 1 and d < best and not runner.visited_spot(s):
			best = d
			goal = s
	if best == 1000:
		return false
	var mo: MoveOption = b.move_option(u)
	if not mo.reason.is_empty() or mo.destinations.is_empty():
		return true
	var pick: Vector2i = mo.destinations[0]
	for h: Vector2i in mo.destinations:
		if HexCoord.distance_v(h, goal) < HexCoord.distance_v(pick, goal):
			pick = h
	if HexCoord.distance_v(pick, goal) >= HexCoord.distance_v(u.hex, goal):
		return true
	screen.press_move()
	if screen.mode == FightScreen.Mode.MOVE:
		screen.click_hex(pick)
	if screen.mode != FightScreen.Mode.IDLE:
		screen.cancel()
	return true
