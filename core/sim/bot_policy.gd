class_name BotPolicy
extends RefCounted
## A simple scripted player for headless simulation.
##
## Every tick, for each hero it controls: dodge telegraphs it has had time to
## see (aim time from the rules), roll ready dice groups at once, play the best
## ready card on the weakest target in reach without hitting allies, and step
## towards the nearest monster when nothing is in reach.

var aim_ticks: int = 30
var keep_ready: int = 1
var keep_extra_from_hand: int = 6


func _init(rules: RulesData) -> void:
	aim_ticks = rules.seconds_to_ticks(rules.bot_aim_seconds)
	keep_ready = rules.bot_keep_ready
	keep_extra_from_hand = rules.bot_keep_extra_from_hand


## Commands for this tick, for every hero in the battle.
func decide(battle: Battle) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	var danger: Dictionary[Vector2i, int] = _danger(battle)
	for u: Unit in battle.heroes():
		if not u.alive or u.hero.downed:
			continue
		if u.hero.ghost:
			if u.hero.group(&"satchel").is_ready():
				out.append(BattleCommand.roll(battle.tick, u.id, &"satchel"))
			continue
		if u.hero.channel_target >= 0:
			continue
		_decide_hero(battle, u, danger, out)
	return out


func _decide_hero(b: Battle, u: Unit, danger: Dictionary[Vector2i, int], out: Array[BattleCommand]) -> void:
	var h: HeroState = u.hero
	var t: int = b.tick
	var moved: bool = false
	if danger.has(u.hex):
		var safe: Vector2i = _safe_neighbor(b, u, danger)
		if safe != u.hex:
			var motion: Face = _face_of(h, Face.Kind.MOTION)
			if motion != null:
				out.append(BattleCommand.tap(t, u.id, motion.uid, safe, Face.Kind.MOTION))
				moved = true
			elif h.group(&"step").is_ready():
				out.append(BattleCommand.step_to(t, u.id, safe))
				moved = true
		if not moved:
			var ward: Face = _face_of(h, Face.Kind.WARD)
			if ward != null:
				out.append(BattleCommand.tap(t, u.id, ward.uid))
	if moved:
		return
	# Revive an adjacent downed ally when not under threat.
	for v: Unit in b.heroes():
		if v != u and v.alive and v.hero.downed and HexCoord.distance_v(u.hex, v.hex) == 1 and not danger.has(u.hex):
			out.append(BattleCommand.revive(t, u.id, v.id))
			return
	for gid: StringName in HeroState.DICE_GROUPS:
		if h.group(gid).is_ready() and h.dice_group_data(gid) != null:
			out.append(BattleCommand.roll(t, u.id, gid))
	var cmd: BattleCommand = _best_card(b, u)
	var played: bool = cmd != null
	if played:
		out.append(cmd)
	if not played and h.group(&"step").is_ready() and not _any_in_reach(b, u):
		var dest: Vector2i = _step_toward_monsters(b, u, danger)
		if dest != u.hex:
			out.append(BattleCommand.step_to(t, u.id, dest))


## Hexes about to be hit by monster intents the bot has had time to read, with damage.
func _danger(b: Battle) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	for it: Intent in b.intents:
		var owner: Unit = b.unit(it.owner_id)
		if owner == null or owner.team != Unit.Team.MONSTERS:
			continue
		if b.tick - it.declared_tick < aim_ticks:
			continue
		for h: Vector2i in b.intent_hexes(it):
			out[h] = out.get(h, 0) + it.damage
	return out


func _safe_neighbor(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var best: Vector2i = u.hex
	var best_d: int = 1000000
	var foes: Array[Unit] = b.monsters()
	for i: int in 6:
		var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
		if danger.has(n) or not b.board.is_free(u, n):
			continue
		var d: int = _nearest_distance(n, foes)
		if d < best_d:
			best_d = d
			best = n
	return best


func _step_toward_monsters(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var foes: Array[Unit] = b.monsters()
	if foes.is_empty():
		return u.hex
	var best: Vector2i = u.hex
	var best_d: int = _nearest_distance(u.hex, foes)
	for i: int in 6:
		var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
		if danger.has(n) or not b.board.is_free(u, n):
			continue
		var d: int = _nearest_distance(n, foes)
		if d < best_d:
			best_d = d
			best = n
	return best


func _nearest_distance(h: Vector2i, foes: Array[Unit]) -> int:
	var best: int = 1000000
	for f: Unit in foes:
		best = mini(best, HexCoord.distance_v(h, f.hex))
	return best


func _face_of(h: HeroState, kind: Face.Kind) -> Face:
	for f: Face in h.tray:
		if f.kind == kind:
			return f
	for f: Face in h.tray:
		if f.kind == Face.Kind.STAR:
			return f
	return null


func _any_in_reach(b: Battle, u: Unit) -> bool:
	for f: Unit in b.monsters():
		if HexCoord.distance_v(u.hex, f.hex) <= 2:
			return true
	return false


## Best play in hand (simulation play rule "keep-1", core rules 16.3):
## 1. a card that would Answer a live intent on a hero; 2. a card into an
## opening (an Exposed target); 3. otherwise the best-value card, keeping 1
## ready Arts or Calls card (2 for big hands). Rites are played as soon as
## they are drawn unless the same Rite is already running.
func _best_card(b: Battle, u: Unit) -> BattleCommand:
	var hand: CardHand = u.hero.hand
	var threats: Dictionary[int, bool] = _threatening_monsters(b)
	var ready_keepable: int = 0
	for card: CardData in hand.playable():
		if card.group != CardData.Group.RITES:
			ready_keepable += 1
	var keep: int = keep_ready + (1 if hand.slots.size() >= keep_extra_from_hand else 0)
	var best: BattleCommand = null
	var best_score: int = 0
	for card: CardData in hand.playable():
		if not b.can_play(u, card):
			continue
		if card.group == CardData.Group.RITES:
			if card.rite_status != null and u.has_status(card.rite_status.id):
				continue
			return BattleCommand.play(b.tick, u.id, card.id, u.id)
		var plan: Array = _plan(b, u, card)
		if plan.is_empty():
			continue
		var score: int = plan[0]
		var hit: Array[Unit] = []
		hit.assign(plan[2])
		var answer: bool = false
		var opening: bool = false
		for v: Unit in hit:
			if threats.has(v.id) and (_damage_of(u, card) >= v.hp or _moves(card)):
				answer = true
			if v.has_status(&"exposed"):
				opening = true
		if answer:
			score += 100000
		elif opening:
			score += 10000
		elif ready_keepable <= keep:
			continue
		if score > best_score:
			best_score = score
			best = plan[1]
	return best


## Monsters with a live intent covering an active hero.
func _threatening_monsters(b: Battle) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for it: Intent in b.intents:
		var owner: Unit = b.unit(it.owner_id)
		if owner == null or owner.team != Unit.Team.MONSTERS:
			continue
		for h: Vector2i in b.intent_hexes(it):
			var v: Unit = b.board.unit_at(h)
			if v != null and v.is_hero() and v.active():
				out[owner.id] = true
	return out


func _damage_of(u: Unit, card: CardData) -> int:
	if not card.effects.is_empty() and card.effects[0].kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
		return u.hero.gauge
	return card.base_damage()


func _moves(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL:
			return true
	return false


## [score, command, units hit] for a card, or [] if there is no good target.
func _plan(b: Battle, u: Unit, card: CardData) -> Array:
	var t: int = b.tick
	var dmg: int = maxi(card.base_damage(), 1)
	if card.effects.size() > 0 and card.effects[0].kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
		dmg = u.hero.gauge
	var foes: Array[Unit] = b.monsters()
	match card.target:
		CardData.Target.SELF, CardData.Target.ALLY_OR_SELF:
			if _nearest_distance(u.hex, foes) <= 3:
				return [1, BattleCommand.play(t, u.id, card.id, u.id), [] as Array[Unit]]
		CardData.Target.UNIT:
			var reach: int = card.range_hexes
			var target: Unit = null
			for f: Unit in foes:
				if HexCoord.distance_v(u.hex, f.hex) <= reach and (target == null or f.hp < target.hp):
					target = f
			if target != null:
				return [dmg * 10 + card.range_hexes, BattleCommand.play(t, u.id, card.id, target.id, target.hex), [target] as Array[Unit]]
		CardData.Target.ADJACENT, CardData.Target.RADIUS:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else card.area
			var hits: Array[Unit] = []
			for v: Unit in b.units:
				if v == u or not v.on_board() or HexCoord.distance_v(u.hex, v.hex) > rad:
					continue
				if v.team == u.team and not _monsters_only(card):
					return []
				if v.team != u.team:
					hits.append(v)
			if not hits.is_empty():
				return [dmg * 10 * hits.size(), BattleCommand.play(t, u.id, card.id), hits]
		CardData.Target.LINE:
			var best_dir: int = -1
			var best_hits: Array[Unit] = []
			for d: int in 6:
				var hits: Array[Unit] = []
				var ally: bool = false
				for hx: Vector2i in b.board.line(u.hex, d, card.area):
					var v: Unit = b.board.unit_at(hx)
					if v != null:
						if v.team == u.team:
							ally = true
						else:
							hits.append(v)
				if not ally and hits.size() > best_hits.size():
					best_hits = hits
					best_dir = d
			if best_dir >= 0:
				return [dmg * 10 * best_hits.size(), BattleCommand.play(t, u.id, card.id, -1, Vector2i.ZERO, best_dir), best_hits]
		CardData.Target.EMPTY_HEX:
			if foes.is_empty() or _nearest_distance(u.hex, foes) > 3:
				return []
			var best_hex: Vector2i = u.hex
			var best_d: int = 1000000
			for i: int in 6:
				var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
				if HexCoord.distance_v(u.hex, n) > card.range_hexes or b.board.cell(n) != Board.Cell.STREET or b.board.unit_at(n) != null:
					continue
				var d: int = _nearest_distance(n, foes)
				if d < best_d:
					best_d = d
					best_hex = n
			if best_hex != u.hex:
				return [5, BattleCommand.play(t, u.id, card.id, -1, best_hex), [] as Array[Unit]]
	return []


func _monsters_only(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if not e.monsters_only and not e.on_self:
			return false
	return true
