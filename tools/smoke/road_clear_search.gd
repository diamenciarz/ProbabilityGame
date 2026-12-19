class_name RoadClearSearch
extends RefCounted
## Finds a fixed input script that clears one Road at Dusk beat
## (docs/architecture.md, Road clear check). Each try plays the beat once on
## RoadRunner with a randomised goal-seeking player: it fires a goal's card
## the moment an aim meets the goal, spends a Move goal out of a telegraph,
## otherwise mixes the batch bot's commands with random plays, Moves and
## face taps. Every command sent is recorded, so the first try that clears
## the beat is a RoadClearPlay that replays exactly. The beat's data is never
## changed; only the player's inputs vary. In Gold mode the player also chases
## the beat's Gold goals, and only a clear that earns Gold counts.

const THINK_TICKS: int = 5
## Below this share of HP the player stops holding cards for goals.
const PANIC_HP_PERCENT: int = 35

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Tries made by the last `search`, and the best goal progress seen (0..1).
var tries_made: int = 0
var best_progress: float = 0.0
## The most goal monsters any aim of a goal card reached, over all tries.
var best_aim: int = 0
## The runner of the last try, for reports.
var last_runner: RoadRunner

var _p_rand: float = 0.1
var _p_bot: float = 0.8
var _hold_crowd: bool = true
var _risky: bool = false
var _passive: float = 0.0
var _keep_alive: bool = false
## Aim checks per held card that found no aim meeting its goal; past
## `_release_after` the card is no longer held (its goal may come through a
## lamb, a wheel or a later intent the preview does not show).
var _unmet: Dictionary = {}
var _release_after: int = 60
var _fire_chance: float = 1.0
## Ticks the player waits between its own damage plays outside goal plays
## (0 = none): lets statuses such as Knell build before the kill.
var _damage_gap: int = 0
var _last_damage_tick: int = -100000
## Gold mode: chase the Gold goals too; a clear counts only with Gold.
var _gold: bool = false


## Up to `tries` plays of `hero_id`'s Across Town beat `beat`, cycling the
## monster seeds in `seeds`. The first play that clears it (with Gold when
## `gold`), or null.
func search(hero_id: StringName, beat: int, tries: int, seeds: PackedInt32Array = PackedInt32Array([1, 2, 3]), rng_seed: int = 1, gold: bool = false) -> RoadClearPlay:
	rng.seed = rng_seed
	_gold = gold
	tries_made = 0
	best_progress = 0.0
	best_aim = 0
	for i: int in tries:
		tries_made += 1
		var p: RoadClearPlay = rollout(hero_id, beat, seeds[i % seeds.size()])
		if p != null:
			return p
	return null


## One randomised play. The recorded script when it cleared the beat.
func rollout(hero_id: StringName, beat: int, seed: int) -> RoadClearPlay:
	_p_rand = rng.randf_range(0.0, 0.35)
	_p_bot = rng.randf_range(0.3, 1.0)
	_hold_crowd = rng.randf() < 0.7
	_risky = rng.randf() < 0.3
	_passive = rng.randf_range(0.0, 1.0) if rng.randf() < 0.6 else 0.0
	_keep_alive = rng.randf() < 0.5
	_unmet.clear()
	_release_after = rng.randi_range(10, 150)
	_fire_chance = rng.randf_range(0.05, 1.0)
	_damage_gap = rng.randi_range(100, 330) if rng.randf() < 0.4 else 0
	_last_damage_tick = -100000
	var r: RoadRunner = RoadClearPlay.start_runner(hero_id, beat, seed)
	var b: Battle = r.battle
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var play: RoadClearPlay = RoadClearPlay.new()
	play.road_id = hero_id
	play.beat_index = beat
	play.seed = seed
	play.gold = _gold
	var cap: int = RoadClearPlay.limit_ticks(r)
	var offset: int = rng.randi_range(0, THINK_TICKS - 1)
	var later: Array[BattleCommand] = []
	while r.running() and b.tick <= cap:
		var u: Unit = r.hero()
		var now: Array[BattleCommand] = later
		later = []
		if now.is_empty() and u != null and u.active() and (b.tick + offset) % THINK_TICKS == 0:
			now = _decide(r, b, u, bot)
			# A card's sockets fill a tick before it fires, as a dice key
			# press comes before the aim click: the road reads the socketed
			# faces between the two.
			var socketed: bool = false
			for c: BattleCommand in now:
				socketed = socketed or c.type == BattleCommand.Type.SOCKET_FACE
			if socketed:
				while not now.is_empty() and now.back().type != BattleCommand.Type.SOCKET_FACE:
					later.push_front(now.pop_back() as BattleCommand)
		for c: BattleCommand in now:
			var sent: BattleCommand = RoadClearPlay.copy_command(c, b.tick, r.hero_id)
			play.commands.append({"at": b.tick, "cmd": RoadClearPlay.copy_command(c, b.tick, r.hero_id)})
			b.submit(sent)
		b.step()
		r.update()
	last_runner = r
	best_progress = maxf(best_progress, progress(r, _gold))
	return play if r.outcome == RoadRunner.Outcome.SUCCESS and (not _gold or r.gold) else null


## The goals the player chases: the win goals, and the Gold goals in Gold mode.
static func goals(r: RoadRunner, gold: bool) -> Array[RoadGoalData]:
	return r.beat.win + r.beat.gold if gold else r.beat.win


## Share of the goals met (each goal counts its own fraction).
static func progress(r: RoadRunner, gold: bool = false) -> float:
	var all: Array[RoadGoalData] = goals(r, gold)
	if all.is_empty():
		return 0.0
	var sum: float = 0.0
	for g: RoadGoalData in all:
		var n: int = r.count(g)
		if g.at_most >= 0 and n > g.at_most:
			continue
		sum += clampf(float(n) / float(maxi(1, g.at_least)), 0.0, 1.0)
	return sum / float(all.size())


func _decide(r: RoadRunner, b: Battle, u: Unit, bot: BotPolicy) -> Array[BattleCommand]:
	var held: Dictionary = _held_cards(r, u, bot)
	for g: RoadGoalData in goals(r, _gold):
		if r.count(g) >= g.at_least:
			continue
		if g.counter in [&"card_plays", &"hits", &"kills"]:
			var fire: Array[BattleCommand] = _fire_for(r, b, u, g, bot)
			if not fire.is_empty():
				return fire
		elif g.counter == &"class_moves":
			var mv: BattleCommand = _move_for(b, u, g)
			if mv != null:
				return [mv]
	var swap: BattleCommand = _swap_for_turnabout(r, b, u)
	if swap != null:
		return [swap]
	# A goal that needs a crowd (an Overheat or a play on several monsters)
	# sometimes waits for the monsters to close in instead of fighting.
	var crowd: bool = _wants_crowd(r, u)
	if crowd and rng.randf() < _passive:
		var step: BattleCommand = _crowd_step(b, u)
		if step != null:
			return [step]
	if _passive > 0.0 and crowd and rng.randf() < _passive:
		return []
	var spare: bool = _keep_alive and crowd
	if rng.randf() < _p_rand:
		var c: Array[BattleCommand] = _random_action(r, b, u)
		var last: BattleCommand = c.back() as BattleCommand if not c.is_empty() else null
		if last != null and not (spare and _damage_play(u, last, bot)) and not (last.type == BattleCommand.Type.PLAY_CARD and held.has(last.card_id) and rng.randf() < 0.9):
			return c
	if rng.randf() >= _p_bot:
		return []
	var keep_move: bool = _move_goal(r) != null
	var out: Array[BattleCommand] = []
	for c: BattleCommand in bot.decide(b):
		if c.actor_id != r.hero_id:
			continue
		if c.type == BattleCommand.Type.PLAY_CARD and held.has(c.card_id):
			continue
		if keep_move and c.type == BattleCommand.Type.MOVE:
			continue
		if spare and _damage_play(u, c, bot):
			continue
		if _damage_play(u, c, bot):
			if b.tick - _last_damage_tick < _damage_gap:
				continue
			_last_damage_tick = b.tick
		out.append(c)
	return out


func _wants_crowd(r: RoadRunner, u: Unit) -> bool:
	if u.hp * 100 < PANIC_HP_PERCENT * u.max_hp:
		return false
	for g: RoadGoalData in goals(r, _gold):
		if r.count(g) >= g.at_least:
			continue
		if g.counter == &"overheats" or (g.counter == &"card_plays" and g.min_hits > 1):
			return true
		if g.counter == &"events" and (g.event == &"TURNABOUT" or g.actor_role == &"monster"):
			return true
	return false


## The Move to the free hex with the most monsters next to it, when that is
## more than next to the hero now (Blow the Valve, an Overheat).
func _crowd_step(b: Battle, u: Unit) -> BattleCommand:
	var mo: MoveOption = b.move_option(u)
	if not mo.reason.is_empty() or mo.destinations.is_empty():
		return null
	var here: int = _adjacent_monsters(b, u.hex)
	var best: int = here
	var pick: Vector2i = u.hex
	for d: Vector2i in mo.destinations:
		var n: int = _adjacent_monsters(b, d)
		if n > best or (n == best and n > here and rng.randf() < 0.5):
			best = n
			pick = d
	return b.move_command(u, pick) if pick != u.hex else null


static func _adjacent_monsters(b: Battle, h: Vector2i) -> int:
	var n: int = 0
	for m: Unit in b.monsters():
		if HexCoord.distance_v(m.hex, h) == 1:
			n += 1
	return n


func _damage_play(u: Unit, c: BattleCommand, bot: BotPolicy) -> bool:
	if c.type != BattleCommand.Type.PLAY_CARD:
		return false
	for card: CardData in u.hero.hand.slots:
		if card != null and card.id == c.card_id:
			return bot._is_damage(card)
	return false


## With a TURNABOUT goal open and the hero inside a telegraph, swap with a
## monster (the Notary's Substitution puts it in the hero's place).
func _swap_for_turnabout(r: RoadRunner, b: Battle, u: Unit) -> BattleCommand:
	var open: bool = false
	for g: RoadGoalData in goals(r, _gold):
		if g.counter == &"events" and g.event == &"TURNABOUT" and r.count(g) < g.at_least:
			open = true
	if not open or not _hostile(b).has(u.hex):
		return null
	var mo: MoveOption = b.move_option(u)
	if not mo.reason.is_empty():
		return null
	var picks: Array[Vector2i] = []
	for d: Vector2i in mo.destinations:
		var m: Unit = b.board.unit_at(d)
		if m != null and m.alive and m.kind == Unit.Kind.MONSTER:
			picks.append(d)
	if picks.is_empty() or rng.randf() < 0.3:
		return null
	return b.move_command(u, picks[rng.randi_range(0, picks.size() - 1)])


# --- Goal cards --------------------------------------------------------------

func _held_cards(r: RoadRunner, u: Unit, bot: BotPolicy) -> Dictionary:
	var out: Dictionary = {}
	if u.hp * 100 < PANIC_HP_PERCENT * u.max_hp:
		return out
	for g: RoadGoalData in goals(r, _gold):
		if r.count(g) >= g.at_least or not g.counter in [&"card_plays", &"hits", &"kills"]:
			continue
		if g.card != &"" and int(_unmet.get(g.card, 0)) < _release_after:
			out[g.card] = true
			if _hold_crowd and (g.min_hits > 1 or not g.statuses.is_empty() or g.enemy != &""):
				for c: CardData in u.hero.hand.slots:
					if c != null and c.id != g.card and bot._is_damage(c):
						out[c.id] = true
	return out


## Socket commands and the play that meet `g` now, or nothing.
func _fire_for(r: RoadRunner, b: Battle, u: Unit, g: RoadGoalData, bot: BotPolicy) -> Array[BattleCommand]:
	var none: Array[BattleCommand] = []
	if not _faces_ready(u, g):
		return none
	var need: int = maxi(1, g.min_hits) if g.counter == &"card_plays" else 1
	for slot: int in u.hero.hand.slots.size():
		var card: CardData = u.hero.hand.slots[slot]
		if card == null or not u.hero.hand.clocks[slot].is_ready():
			continue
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
		for h: Vector2i in cands:
			var p: AimPreview = b.aim_preview(u, slot, h)
			if not p.aimed or not p.reason.is_empty():
				continue
			var n: int = _score(r, b, u, p, g)
			if n > best_n or (n == best_n and rng.randf() < 0.5):
				best_n = n
				best = h
		best_aim = maxi(best_aim, best_n)
		if best_n < need:
			_unmet[card.id] = int(_unmet.get(card.id, 0)) + 1
			continue
		# A goal on the hit's damage cannot be read from the aim: fire at a
		# random moment among the aims that reach a monster.
		if (g.min_amount > 0 or g.kills) and rng.randf() > _fire_chance:
			continue
		var out: Array[BattleCommand] = _socket_all(b, u, slot) if (g.with_face or g.force_at_least > 0 or g.rolls_at_least > 0 or rng.randf() < (0.9 if g.min_amount > 0 else 0.5)) else none.duplicate()
		var play: BattleCommand = b.play_command(u, slot, best)
		if not card.options.is_empty():
			play.option = rng.randi_range(0, card.options.size() - 1)
		out.append(play)
		return out
	return none


func _score(r: RoadRunner, b: Battle, u: Unit, p: AimPreview, g: RoadGoalData) -> int:
	if not _risky:
		for h: Vector2i in p.friendly_hexes:
			var v: Unit = b.board.unit_at(h)
			if v != null and (v == u or v.id == r.ally_id):
				return -100
	var turn: int = _rotation_steps(u, p.card)
	if turn > 0:
		# A redirect card (Amend the Clause): its hits are the monsters the
		# target's turned intent will cover.
		var t: Unit = b.board.unit_at(p.hex)
		return _redirect_hits(b, t, turn) if t != null and t.kind == Unit.Kind.MONSTER else 0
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


## Steps a ROTATE_INTENTS card may turn an intent (one more with a Force 2+
## face in the Tray), or 0 for any other card.
static func _rotation_steps(u: Unit, card: CardData) -> int:
	if card == null:
		return 0
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.ROTATE_INTENTS and e.amount == 0:
			var steps: int = maxi(1, e.max_rotation)
			for f: Face in u.hero.tray:
				if f.count(Face.FORCE) >= 2:
					return steps + 1
			return steps
	return 0


## Monsters other than `m` that the best turn of `m`'s aimed intents covers.
static func _redirect_hits(b: Battle, m: Unit, steps: int) -> int:
	var best: int = 0
	for it: Intent in b.live_intents_of(m):
		if it.data.anchor != IntentData.Anchor.AIMED:
			continue
		for k: int in range(1, steps + 1):
			for f: int in [posmod(it.facing + k, 6), posmod(it.facing - k, 6)]:
				var n: int = 0
				for o: Vector2i in it.data.offsets:
					var v: Unit = b.board.unit_at(m.hex + HexCoord.rotate_v(o, f))
					if v != null and v != m and v.alive and v.kind == Unit.Kind.MONSTER:
						n += 1
				best = maxi(best, n)
	return best


func _faces_ready(u: Unit, g: RoadGoalData) -> bool:
	if not g.with_face and g.force_at_least <= 0:
		return true
	for f: Face in u.hero.tray:
		if f.count(Face.FORCE) >= maxi(1, g.force_at_least) or (g.with_face and g.force_at_least <= 0 and not f.is_blank()):
			return true
	return false


## A socket command for each dice group with a face that fits the card.
func _socket_all(b: Battle, u: Unit, slot: int) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	for group: StringName in u.hero.dice_group_ids():
		if b.socket_pick(u, slot, group).reason.is_empty():
			out.append(BattleCommand.socket_face(b.tick, u.id, slot, group))
	return out


# --- Moves -------------------------------------------------------------------

func _move_goal(r: RoadRunner) -> RoadGoalData:
	for g: RoadGoalData in goals(r, _gold):
		if g.counter == &"class_moves" and r.count(g) < g.at_least:
			return g
	return null


func _hostile(b: Battle) -> Dictionary:
	var out: Dictionary = {}
	for it: Intent in b.intents:
		if b.hostile(it):
			for h: Vector2i in b.intent_hexes(it):
				out[h] = true
	return out


func _move_for(b: Battle, u: Unit, g: RoadGoalData) -> BattleCommand:
	var danger: Dictionary = _hostile(b)
	if g.out_of_telegraph and not danger.has(u.hex):
		return null
	var mo: MoveOption = b.move_option(u)
	if not mo.reason.is_empty() or mo.destinations.is_empty():
		return null
	var pick: Vector2i = u.hex
	var best: float = -1000.0
	for d: Vector2i in mo.destinations:
		if danger.has(d) and g.out_of_telegraph:
			continue
		var hits: int = 0
		for h: Variant in mo.paths.get(d, []):
			var m: Unit = b.board.unit_at(h as Vector2i)
			if m != null and m.alive and m.kind == Unit.Kind.MONSTER:
				hits += 1
		var score: float = hits * 10 - HexCoord.distance_v(d, u.hex) - (100 if danger.has(d) else 0) + rng.randf() * 3.0
		if score > best:
			best = score
			pick = d
	if pick == u.hex:
		return null
	if g.min_hits > 0 and best < g.min_hits * 10 - 10:
		# Not enough monsters on any path: wait for a better line, sometimes.
		if rng.randf() < 0.9:
			return null
	return b.move_command(u, pick)


# --- Random inputs -----------------------------------------------------------

func _random_action(r: RoadRunner, b: Battle, u: Unit) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	match rng.randi_range(0, 3):
		0, 1:
			var slots: Array[int] = []
			for i: int in u.hero.hand.slots.size():
				if u.hero.hand.slots[i] != null and u.hero.hand.clocks[i].is_ready() and b.card_targeting(u, i).reason.is_empty():
					slots.append(i)
			if slots.is_empty():
				return out
			var slot: int = slots[rng.randi_range(0, slots.size() - 1)]
			var t: CardTargeting = b.card_targeting(u, slot)
			var hex: Vector2i = u.hex
			if t.pick != CardTargeting.Pick.NONE and not t.valid_hexes.is_empty():
				hex = t.valid_hexes[rng.randi_range(0, t.valid_hexes.size() - 1)]
			if rng.randf() < 0.6:
				out.append_array(_socket_all(b, u, slot))
			var play: BattleCommand = b.play_command(u, slot, hex)
			var card: CardData = u.hero.hand.slots[slot]
			if not card.options.is_empty():
				play.option = rng.randi_range(0, card.options.size() - 1)
			out.append(play)
		2:
			var mo: MoveOption = b.move_option(u)
			if mo.reason.is_empty() and not mo.destinations.is_empty():
				out.append(b.move_command(u, mo.destinations[rng.randi_range(0, mo.destinations.size() - 1)]))
		3:
			if u.hero.tray.is_empty():
				return out
			var f: Face = u.hero.tray[rng.randi_range(0, u.hero.tray.size() - 1)]
			if f.has(Face.MOTION):
				var mo: MoveOption = b.move_option(u, f.uid)
				if mo.reason.is_empty() and not mo.destinations.is_empty():
					out.append(b.move_command(u, mo.destinations[rng.randi_range(0, mo.destinations.size() - 1)], f.uid))
			else:
				out.append(BattleCommand.tap(b.tick, u.id, f.uid))
	return out
