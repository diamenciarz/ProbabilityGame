class_name BotDeckPlansE
extends RefCounted
## Batch-bot plans for cards whose play needs a summon or a moment picked:
## wheels to roll or shave, lambs to wind up, belled or fold, heroes in
## telegraphs. Each plan is [score, command, units hit], or [] for no play.

## Whether BotPolicy should ask `plan` for this card instead of its generic plan.
static func handles(card: CardData) -> bool:
	# Lamp cards are aimed by BotDeckPlans and the cauldron's Boil-Over by
	# BotPolicy._pot_plan; this file plans the lamb and wheel cards.
	if card.anchor_summon == &"lamp" or card.fuse_clung_summon in [&"lamp", &"cauldron"]:
		return false
	if card.anchor_summon != &"" or card.fuse_clung_summon != &"":
		return true
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.HERO_WARD_AREA and e.in_telegraph_only:
			return true
	return false


## Extra checks for a generic UNIT target: a straight line when the card
## needs one, and no hero beside a monster that an area Fuse would splash.
static func unit_ok(b: Battle, u: Unit, card: CardData, f: Unit) -> bool:
	if card.straight_line and Board.line_direction(u.hex, f.hex) < 0:
		return false
	if card.fuse_area_radius > 0 and card.fuse_clung_summon == &"":
		for h: Unit in b.heroes():
			if h.on_board() and HexCoord.distance_v(h.hex, f.hex) <= card.fuse_area_radius:
				return false
	return true


static func plan(b: Battle, u: Unit, card: CardData) -> Array:
	var none: Array[Unit] = []
	var foes: Array[Unit] = b.monsters()
	if foes.is_empty() or not b._cards.anchor_ok(u, card):
		return []
	for e: EffectData in card.effects:
		match e.kind:
			EffectData.Kind.HERO_WARD_AREA:
				return _alarm(b, u, card, e)
			EffectData.Kind.ROLL_WHEELS:
				return _roll(b, u, card, e)
			EffectData.Kind.TEND_SUMMONS:
				return _tend(b, u, card, e)
			EffectData.Kind.RECALL_SUMMONS:
				return _recall(b, u, card, e)
	if card.beside_summons > 0:
		var hits: Array[Unit] = b._cards._beside_summons(u, card)
		return [maxi(card.base_damage(), 1) * 10 * hits.size(), BattleCommand.play(b.tick, u.id, card.id, u.id), hits] if not hits.is_empty() else []
	if card.anchor_area:
		return _shave(b, u, card)
	if card.fuse_clung_summon != &"":
		return _overwind(b, u, card)
	if card.group == CardData.Group.RITES and card.target == CardData.Target.UNIT:
		# Bellwether: the lamb with the most monsters beside it, else nearest to one.
		var best: Unit = null
		var best_key: int = -1000000
		for v: Unit in b._movement._own_summons(u, card.anchor_summon, card.anchor_range):
			var key: int = _adjacent_monsters(b, v) * 100 - _nearest(v.hex, foes)
			if key > best_key:
				best_key = key
				best = v
		return [3, BattleCommand.play(b.tick, u.id, card.id, best.id, best.hex), none] if best != null else []
	return []


static func _alarm(b: Battle, u: Unit, card: CardData, e: EffectData) -> Array:
	var covered: Dictionary[Vector2i, bool] = {}
	for it: Intent in b.intents:
		if b.hostile(it):
			for h: Vector2i in b.intent_hexes(it):
				covered[h] = true
	var n: int = 0
	for h: Unit in b.heroes():
		if h.active() and covered.has(h.hex) and HexCoord.distance_v(h.hex, u.hex) <= e.radius:
			n += 1
	var none: Array[Unit] = []
	return [10 * n, BattleCommand.play(b.tick, u.id, card.id, u.id), none] if n > 0 else []


## Bowl and Turn the Wheels: the wheel and direction whose rolls strike the
## most monsters and no ally.
static func _roll(b: Battle, u: Unit, card: CardData, e: EffectData) -> Array:
	var best_cmd: BattleCommand = null
	var best_hits: Array[Unit] = []
	var best_score: int = 0
	var wheels: Array[Unit] = b._movement._own_summons(u, e.summon_id, e.radius if e.radius > 0 else card.anchor_range)
	if e.radius <= 0:
		for w: Unit in wheels:
			var dir: int = HexCoord.direction_between(u.hex, w.hex)
			var p: Array = RollWheelsEffect.plan(b, w, dir, e.amount)
			var s: Unit = p[2]
			if s == null or s.team == u.team:
				continue
			var score: int = e.value + e.per_hex_damage * int(p[1])
			if score > best_score:
				best_score = score
				best_hits = [s]
				best_cmd = BattleCommand.play(b.tick, u.id, card.id, w.id, w.hex)
	else:
		for d: int in 6:
			var hits: Array[Unit] = []
			var ally: bool = false
			for w: Unit in wheels:
				var p: Array = RollWheelsEffect.plan(b, w, d, e.amount)
				var s: Unit = p[2]
				if s == null:
					continue
				if s.team == u.team:
					ally = true
				elif not hits.has(s):
					hits.append(s)
			if not ally and hits.size() * e.value > best_score:
				best_score = hits.size() * e.value
				best_hits = hits
				best_cmd = BattleCommand.play(b.tick, u.id, card.id, u.id, Vector2i.ZERO, d)
	if best_cmd == null:
		return []
	return [best_score * 10, best_cmd, best_hits]


## Grater: the wheel in reach with the most monsters beside it and no hero.
static func _shave(b: Battle, u: Unit, card: CardData) -> Array:
	var best: Unit = null
	var best_hits: Array[Unit] = []
	for w: Unit in b._movement._own_summons(u, card.anchor_summon, card.anchor_range):
		var hits: Array[Unit] = []
		var ally: bool = false
		for v: Unit in b.units:
			if v == w or not v.on_board() or HexCoord.distance_v(v.hex, w.hex) > card.area:
				continue
			if v.team == u.team:
				ally = true
			else:
				hits.append(v)
		if not ally and hits.size() > best_hits.size():
			best = w
			best_hits = hits
	if best == null:
		return []
	return [maxi(card.base_damage(), 1) * 10 * best_hits.size(), BattleCommand.play(b.tick, u.id, card.id, best.id, best.hex), best_hits]


## Overwound: the lamb in range with the most monsters beside it and no hero.
static func _overwind(b: Battle, u: Unit, card: CardData) -> Array:
	var best: Unit = null
	var best_hits: Array[Unit] = []
	for v: Unit in b._movement._own_summons(u, card.fuse_clung_summon, card.range_hexes):
		var hits: Array[Unit] = []
		var ally: bool = false
		for w: Unit in b.units:
			if w == v or not w.on_board() or HexCoord.distance_v(w.hex, v.hex) > 1:
				continue
			if w.is_hero():
				ally = true
			elif w.team != u.team:
				hits.append(w)
		if not ally and hits.size() > best_hits.size():
			best = v
			best_hits = hits
	if best == null:
		return []
	return [maxi(card.base_damage(), 1) * 10 * best_hits.size(), BattleCommand.play(b.tick, u.id, card.id, best.id, best.hex), best_hits]


## Spare Parts: when a lamb in reach is hurt or has 2 Bells or fewer left.
static func _tend(b: Battle, u: Unit, card: CardData, e: EffectData) -> Array:
	var none: Array[Unit] = []
	for v: Unit in b._movement._own_summons(u, e.summon_id, e.radius):
		if v.hp < v.max_hp or (v.bells_left > 0 and v.bells_left <= 2):
			return [4, BattleCommand.play(b.tick, u.id, card.id, u.id), none]
	return []


## Fold the Flock: when a monster is close and lambs in reach stand 2 or more away.
static func _recall(b: Battle, u: Unit, card: CardData, e: EffectData) -> Array:
	var none: Array[Unit] = []
	if _nearest(u.hex, b.monsters()) > 2:
		return []
	var far: int = 0
	for v: Unit in b._movement._own_summons(u, e.summon_id, e.amount):
		if HexCoord.distance_v(v.hex, u.hex) >= 2:
			far += 1
	return [3 * far, BattleCommand.play(b.tick, u.id, card.id, u.id), none] if far >= 2 else []


static func _adjacent_monsters(b: Battle, v: Unit) -> int:
	var n: int = 0
	for i: int in 6:
		var m: Unit = b.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
		if m != null and m.team == Unit.Team.MONSTERS and m.on_board():
			n += 1
	return n


static func _nearest(h: Vector2i, foes: Array[Unit]) -> int:
	var best: int = 1000000
	for f: Unit in foes:
		best = mini(best, HexCoord.distance_v(h, f.hex))
	return best
