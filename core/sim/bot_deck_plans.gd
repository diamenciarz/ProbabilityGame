class_name BotDeckPlans
extends RefCounted
## Batch-bot aims for cards that work through the hero's own objects or the
## board (CardAnchors): lamp lines, lamp-anchored cards, a chosen push
## direction, and the canal. BotPolicy hands these cards here from its
## special-card path. Each plan is [score, command, units hit], or [] when the
## card has no good play now. Reads the battle only.


## True for the cards this file aims.
static func handles(card: CardData) -> bool:
	if card.target == CardData.Target.SUMMON_LINE or card.needs_canal or card.keeps_direction:
		return true
	return card.anchor_summon != &"" and card.fuse_clung_summon == &""


static func plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	if b.monsters().is_empty():
		return []
	if card.anchor_count > 0:
		return _rite_plan(b, u, card)
	if card.target == CardData.Target.SUMMON_LINE:
		return _line_plan(bot, b, u, card)
	if card.keeps_direction:
		return _hook_plan(bot, b, u, card)
	if card.needs_canal:
		return _canal_plan(bot, b, u, card)
	if card.projectile_range > 0:
		return _lamp_shot_plan(bot, b, u, card)
	if card.target == CardData.Target.UNIT:
		return _glare_plan(bot, b, u, card)
	if card.target == CardData.Target.EMPTY_HEX:
		return _carry_plan(bot, b, u, card)
	return []


## Gas Curfew: once enough lamps stand, and a line already holds a monster.
static func _rite_plan(b: Battle, u: Unit, card: CardData) -> Array:
	if CardAnchors.own(b, u, card.anchor_summon).size() < card.anchor_count:
		return []
	var hits: Array[Unit] = []
	for ln: CardAnchors.Line in CardAnchors.lines(b, u, card.anchor_summon, false, 0):
		for v: Unit in CardAnchors.line_units(b, u, card, ln):
			if v.team != u.team and not hits.has(v):
				hits.append(v)
	if hits.is_empty():
		return []
	return [10 * hits.size(), BattleCommand.play(b.tick, u.id, card.id, u.id), hits]


## Arc the Wick and Gas Main: the lamp line with the most monsters and no ally
## (an ally is fine when a Ward face can spare them). A charge card waits for
## a Force face for its spark.
static func _line_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	for s: SocketData in card.sockets:
		if s.charge and bot._face_of(u.hero, Face.FORCE) == null:
			return []
	var spare: bool = bot._can_spare(u, card)
	var best: Array = []
	for ln: CardAnchors.Line in CardAnchors.card_lines(b, u, card):
		var hits: Array[Unit] = []
		var ally: bool = false
		for v: Unit in CardAnchors.line_units(b, u, card, ln):
			if v.team == u.team:
				ally = ally or not spare
			elif bot._guard_ok(u, card, v, b):
				hits.append(v)
		if ally or hits.is_empty():
			continue
		var score: int = maxi(card.base_damage(), 1) * 10 * hits.size()
		if best.is_empty() or score > int(best[0]):
			var cmd: BattleCommand = BattleCommand.play(b.tick, u.id, card.id, -1, ln.hexes[ln.hexes.size() / 2])
			best = [score, cmd, hits]
	return best


## Will-o'-the-Wick: a lamp in reach and a direction whose first unit from the
## hex beside the lamp is a monster; never a lane whose first unit is an ally.
static func _lamp_shot_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	var best: Array = []
	var best_d: int = 1000000
	for lamp: Unit in CardAnchors.own(b, u, card.anchor_summon):
		if card.anchor_range > 0 and HexCoord.distance_v(u.hex, lamp.hex) > card.anchor_range:
			continue
		for d: int in 6:
			var at: Vector2i = lamp.hex
			for k: int in card.projectile_range:
				at += HexCoord.DIRECTIONS[d]
				if b.board.cell(at) == Board.Cell.NONE or b.board.is_solid(at):
					break
				var v: Unit = b.board.unit_at(at)
				if v == null or not v.on_board():
					continue
				if v.team != u.team and bot._guard_ok(u, card, v, b) and k < best_d:
					best_d = k
					best = [card.base_damage() * 10, BattleCommand.play(b.tick, u.id, card.id, lamp.id, Vector2i.ZERO, d), [v] as Array[Unit]]
				break
	return best


## Mantle Glare: the lamp in range with the most monsters within the glare.
static func _glare_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	var best: Array = []
	for lamp: Unit in CardAnchors.own(b, u, card.anchor_summon):
		if HexCoord.distance_v(u.hex, lamp.hex) > card.range_hexes:
			continue
		var hits: Array[Unit] = []
		for v: Unit in CardAnchors.around(b, card, lamp):
			if v.team != u.team and bot._guard_ok(u, card, v, b):
				hits.append(v)
		if hits.is_empty() or (not best.is_empty() and hits.size() * 10 <= int(best[0])):
			continue
		best = [hits.size() * 10 * maxi(card.base_damage(), 1), BattleCommand.play(b.tick, u.id, card.id, lamp.id, lamp.hex), hits]
	return best


## Carry the Flame: the lamp in reach moves to the free street hex within range
## beside the most monsters.
static func _carry_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	var lamp: Unit = CardAnchors.anchor_near(b, u, card, -1)
	if lamp == null:
		return []
	var best_hex: Vector2i = lamp.hex
	var best_hits: Array[Unit] = []
	for h: Vector2i in b.board.hexes():
		if HexCoord.distance_v(u.hex, h) > card.range_hexes or b.board.cell(h) != Board.Cell.STREET or b.board.unit_at(h) != null:
			continue
		var hits: Array[Unit] = []
		for i: int in 6:
			var v: Unit = b.board.unit_at(h + HexCoord.DIRECTIONS[i])
			if v != null and v.team != u.team and v.on_board() and bot._guard_ok(u, card, v, b):
				hits.append(v)
		if hits.size() > best_hits.size():
			best_hits = hits
			best_hex = h
	if best_hits.is_empty():
		return []
	return [10 * best_hits.size(), BattleCommand.play(b.tick, u.id, card.id, lamp.id, best_hex), best_hits]


## Floodgate Hook: the weakest monster in range, pushed the way that drowns it,
## Bumps it, or takes it furthest from the heroes.
static func _hook_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	var target: Unit = null
	for f: Unit in b.monsters():
		if HexCoord.distance_v(u.hex, f.hex) <= card.range_hexes and bot._guard_ok(u, card, f, b) and (target == null or f.hp < target.hp):
			target = f
	if target == null:
		return []
	var push: int = 0
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.PUSH:
			push = maxi(push, e.amount)
	var best_dir: int = 0
	var best_score: int = -1000000
	for d: int in 6:
		var f: PathForecast = b.predict_push(target, d, push)
		var end: Vector2i = f.final_hex if f != null and not f.path.is_empty() else target.hex
		var score: int = bot._nearest_distance(end, _active_heroes(b)) * 10
		if f != null and f.drown:
			score += 100
		if f != null and f.has_bump:
			score += 30
		if score > best_score:
			best_score = score
			best_dir = d
	return [5, BattleCommand.play(b.tick, u.id, card.id, target.id, target.hex, best_dir), [target] as Array[Unit]]


## Bow Wave: in the canal with a monster beside her and no ally (unless a Ward
## face spares them).
static func _canal_plan(bot: BotPolicy, b: Battle, u: Unit, card: CardData) -> Array:
	if not b.board.is_water(u.hex):
		return []
	var spare: bool = bot._can_spare(u, card)
	var hits: Array[Unit] = []
	for i: int in 6:
		var v: Unit = b.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
		if v == null or not v.on_board():
			continue
		if v.team == u.team:
			if v.is_hero() and not spare:
				return []
			continue
		if bot._guard_ok(u, card, v, b):
			hits.append(v)
	if hits.is_empty():
		return []
	return [10 * hits.size(), BattleCommand.play(b.tick, u.id, card.id), hits]


static func _active_heroes(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in b.heroes():
		if v.active():
			out.append(v)
	return out
