class_name BattleMovement
extends RefCounted
## Steps, class Moves, butter, pushes, pulls, swaps and floods.
## Battle owns the fight state. This reads and changes it through `battle`.

const AUTO_CARD: StringName = Battle.AUTO_CARD

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


# --- Movement ---------------------------------------------------------------

func _can_step_to(u: Unit, h: Vector2i) -> bool:
	if HexCoord.distance_v(u.hex, h) != battle.rules.step_distance:
		return false
	if u.status_sum(&"blocks_own_movement") > 0:
		return false
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_own_movement:
			return false
	return battle.board.is_free(u, h)


func _cmd_step(u: Unit, cmd: BattleCommand) -> void:
	if u.hero.class_data.move != null:
		battle._reject(cmd, "class has its own Move")
		return
	var g: GroupState = u.hero.group(&"move")
	if not g.is_ready():
		battle._reject(cmd, "cooldown")
		return
	if not battle._can_step_to(u, cmd.target_hex):
		battle._reject(cmd, "blocked")
		return
	battle._interrupt_channel(u)
	battle._move(u, cmd.target_hex)
	battle._start_cooldown(u, g, battle.rules.step_cooldown_seconds)


## Drawback keywords paid as the card is played (core rules 5.8). `slot` is
## the played card's slot, or -1 for a Move (its Jam falls on the first slot).
## Recoil and Kick wait until the card has resolved (_apply_drawbacks_after).
func _apply_drawbacks(u: Unit, list: Array[DrawbackData], slot: int, targets: Array[Unit] = []) -> void:
	var h: HeroState = u.hero
	for d: DrawbackData in list:
		match d.kind:
			DrawbackData.Kind.SPOIL:
				for k: int in mini(d.amount, h.tray.size()):
					var old: Face = h.tray.pop_front()
					h.spoiled += 1
					battle._emit(battle.T.FACE_DISCARDED, u.id, -1, old.uid, &"spoil")
			DrawbackData.Kind.JAM:
				var n: int = h.hand.slots.size()
				if n == 0:
					continue
				var j: int = (slot + 1) % n
				var ticks: int = battle.rules.seconds_to_ticks(float(d.amount))
				var gs: GroupState = h.hand.clocks[j]
				h.jams += 1
				if gs.lock_at_least(ticks, battle.tick):
					battle._emit(battle.T.SLOT_JAMMED, u.id, -1, j, gs.id, str(ticks))
			DrawbackData.Kind.ENRAGE:
				for t: Unit in targets:
					if t.team == Unit.Team.MONSTERS and t.on_board():
						t.enrage += d.amount
						battle._emit(battle.T.ENRAGED, u.id, t.id, d.amount)
			DrawbackData.Kind.EXHAUST:
				h.group(&"class_dice").exhausted.append(d.element)
				battle._emit(battle.T.DIE_EXHAUSTED, u.id, -1, 0, d.element)
			DrawbackData.Kind.CORRUPTION:
				battle._gain_gauge(u, d.amount)


## Recoil and Kick, paid once the card has resolved (core rules 5.8). Kick
## pushes the player along `kick_dir` (-1: nothing to be kicked away from).
func _apply_drawbacks_after(u: Unit, list: Array[DrawbackData], kick_dir: int) -> void:
	for d: DrawbackData in list:
		if not u.on_board():
			return
		match d.kind:
			DrawbackData.Kind.RECOIL:
				battle._deal_damage(null, u, d.amount, -1, false, &"recoil")
			DrawbackData.Kind.KICK:
				if kick_dir >= 0:
					battle._emit(battle.T.KICKED, u.id, -1, d.amount)
					battle._push(u, kick_dir, d.amount, u.id)


## Direction a Kick pushes the player: straight back from a line card's
## direction, or away from the unit or hex it was aimed at. -1 for a card
## with nothing to be kicked away from (self, radius).
func _kick_direction(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> int:
	match card.target:
		CardData.Target.LINE:
			return posmod(ctx.direction + 3, 6)
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			if not targets.is_empty() and targets[0] != u:
				var from: Vector2i = ctx.lunge_to if ctx.lunge else u.hex
				return HexCoord.direction_between(targets[0].hex, from)
		CardData.Target.EMPTY_HEX, CardData.Target.HEX:
			if ctx.hex != u.hex:
				return HexCoord.direction_between(ctx.hex, u.hex)
	return -1


## Plans the class Move in `cmd` (core rules 3.1). Pure: changes no state.
## `paid_by` is a tapped Motion face.
func _plan_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> Battle.MovePlan:
	var p: Battle.MovePlan = Battle.MovePlan.new()
	var h: HeroState = u.hero
	var md: MoveData = h.class_data.move
	if md == null:
		p.error = "no class Move"
		return p
	if paid_by == null and not h.group(&"move").is_ready():
		p.error = "cooldown"
		return p
	if battle._blocks_own_move(u):
		p.error = "cannot move"
		return p
	p.fills = battle._fill_socket_list(u, md.sockets, cmd.face_uids, paid_by, false)
	for i: int in md.sockets.size():
		if p.fills[i] == null:
			if md.sockets[i].required:
				p.error = "needs socket %d" % i
				return p
		elif md.sockets[i].waives_move_cost:
			p.waived = true
	var bonus: int = battle._move_bonus(md, p.fills)
	if md.verb == MoveData.Verb.GLIDE and Board.line_direction(u.hex, cmd.target_hex) < 0:
		p.error = "not in a line"
		return p
	for c: Battle.MoveChoice in battle._move_choices(u, md, bonus):
		if c.dest == cmd.target_hex:
			p.choice = c
			break
	if p.choice == null:
		p.error = "out of range"
		if md.verb == MoveData.Verb.GLIDE and battle._move_line(u, md, Board.line_direction(u.hex, cmd.target_hex), bonus).has(cmd.target_hex):
			p.error = "blocked"
		return p
	# Cost: the tapped face, a chosen face, the oldest fitting face, or the fallback.
	p.cost = paid_by
	if p.cost == null and cmd.face_uid >= 0:
		p.cost = h.find_face(cmd.face_uid)
		if p.cost == null or p.fills.has(p.cost) or not battle._pays_move(p.cost, md, true):
			p.error = "face cannot pay"
			return p
	if p.cost == null and battle._has_face_cost(md):
		for f: Face in h.tray:
			if not p.fills.has(f) and battle._pays_move(f, md, false):
				p.cost = f
				break
		if p.cost == null and md.cost_any_face:
			for f: Face in h.tray:
				if not p.fills.has(f) and f.kind == Face.Kind.STAR:
					p.cost = f
					break
		if p.cost == null and md.fallback_drawbacks.is_empty():
			p.error = "no face to pay"
	return p


func _has_face_cost(md: MoveData) -> bool:
	return not md.cost_elements.is_empty() or md.cost_any_face


func _pays_move(f: Face, md: MoveData, chosen: bool) -> bool:
	if f.kind == Face.Kind.STAR:
		return chosen and md.cost_star and battle._has_face_cost(md)
	if md.cost_any_face:
		return f.kind != Face.Kind.BLANK
	if f.kind == Face.Kind.ESSENCE:
		return md.cost_elements.has(f.element)
	return false


## Extra reach from filled sockets ([M]).
func _move_bonus(md: MoveData, fills: Array[Face]) -> int:
	var bonus: int = 0
	for i: int in md.sockets.size():
		if i < fills.size() and fills[i] != null:
			bonus += md.sockets[i].bonus_area
	return bonus


## The hexes of a straight line from `u` in `dir`, up to the Move's reach,
## stopping at walls and water.
func _move_line(u: Unit, md: MoveData, dir: int, bonus: int) -> Array[Vector2i]:
	var line: Array[Vector2i] = []
	if dir < 0:
		return line
	for k: int in range(1, md.range_hexes + bonus + 1):
		var c: Vector2i = u.hex + HexCoord.DIRECTIONS[dir] * k
		if battle.board.is_solid(c) or battle.board.is_water(c):
			break
		line.append(c)
	return line


## Every place `u`'s class Move can take it now, by verb (core rules 16.9).
## `bonus` is the reach added by sockets.
func _move_choices(u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	match md.verb:
		MoveData.Verb.GLIDE:
			for dir: int in 6:
				var line: Array[Vector2i] = battle._move_line(u, md, dir, bonus)
				for k: int in line.size():
					if battle.board.unit_at(line[k]) != null:
						break
					out.append(battle._choice(line[k], line))
		MoveData.Verb.DASH:
			for dir: int in 6:
				var path: Array[Vector2i] = []
				for k: int in range(1, reach + 1):
					var c: Vector2i = u.hex + HexCoord.DIRECTIONS[dir] * k
					if not battle.board.can_stand(u, c):
						break
					path.append(c)
					if battle.board.unit_at(c) == null:
						out.append(battle._choice(c, path.duplicate()))
		MoveData.Verb.JUMP:
			var lamps: Array[Unit] = battle._own_summons(u, md.anchor_summon, md.anchor_range + bonus)
			lamps.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp > b.hp or (a.hp == b.hp and a.id < b.id))
			var seen: Dictionary[Vector2i, bool] = {}
			for lamp: Unit in lamps:
				for d: int in 6:
					var n: Vector2i = lamp.hex + HexCoord.DIRECTIONS[d]
					if seen.has(n) or not battle.board.is_free(u, n):
						continue
					seen[n] = true
					var c: Battle.MoveChoice = battle._choice(n, Board.hex_line(u.hex, n))
					c.other_id = lamp.id
					out.append(c)
			if lamps.is_empty():
				out = battle._fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.CROOK:
			for lamb: Unit in battle._own_summons(u, md.anchor_summon, md.anchor_range + bonus):
				if battle.board.can_stand(u, lamb.hex) and battle.board.can_stand(lamb, u.hex):
					var c: Battle.MoveChoice = battle._choice(lamb.hex, [lamb.hex])
					c.other_id = lamb.id
					out.append(c)
			if out.is_empty():
				out = battle._fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.SWAP:
			for v: Unit in battle.units:
				if v == u or not v.on_board() or v.link_id >= 0:
					continue
				var r: int = (md.swap_monster_range if v.team == Unit.Team.MONSTERS else md.range_hexes) + bonus
				if HexCoord.distance_v(u.hex, v.hex) <= r and battle.board.can_stand(u, v.hex) and battle.board.can_stand(v, u.hex):
					var c: Battle.MoveChoice = battle._choice(v.hex, [v.hex])
					c.other_id = v.id
					out.append(c)
		MoveData.Verb.RIDE:
			for d: int in 6:
				var wheel: Unit = battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[d])
				if wheel == null or not wheel.alive or wheel.owner_id != u.id or wheel.summon == null or wheel.summon.id != md.anchor_summon:
					continue
				var c: Battle.MoveChoice = Battle.MoveChoice.new()
				c.other_id = wheel.id
				var pos: Vector2i = wheel.hex
				c.path.append(pos)
				for k: int in reach:
					var nxt: Vector2i = pos + HexCoord.DIRECTIONS[d]
					var hit: Unit = battle.board.unit_at(nxt)
					if hit != null:
						c.strike_id = hit.id
						break
					if battle.board.is_solid(nxt) or battle.board.is_water(nxt):
						break
					pos = nxt
					c.path.append(pos)
				c.travelled = c.path.size() - 1
				c.wheel_to = pos
				c.dest = pos - HexCoord.DIRECTIONS[d]
				if c.travelled > 0:
					out.append(c)
			if out.is_empty() and battle._own_summons(u, md.anchor_summon, 1).is_empty():
				out = battle._fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.SWIM:
			if battle.board.is_water(u.hex):
				var parent: Dictionary[Vector2i, Vector2i] = {u.hex: u.hex}
				var frontier: Array[Vector2i] = [u.hex]
				for step: int in reach:
					var nxt_frontier: Array[Vector2i] = []
					for h: Vector2i in frontier:
						for d: int in 6:
							var n: Vector2i = h + HexCoord.DIRECTIONS[d]
							var v: Unit = battle.board.unit_at(n)
							if parent.has(n) or not battle.board.is_water(n) or not battle.board.can_stand(u, n) or (v != null and not v.canal_born):
								continue
							parent[n] = h
							nxt_frontier.append(n)
							if v == null:
								var path: Array[Vector2i] = [n]
								while parent[path[0]] != u.hex:
									path.push_front(parent[path[0]])
								out.append(battle._choice(n, path))
					frontier = nxt_frontier
			for c: Battle.MoveChoice in battle._fallback_choices(u, md.fallback_range_hexes):
				if not battle.board.is_water(u.hex) or not battle.board.is_water(c.dest):
					out.append(c)
		MoveData.Verb.BEAT:
			if battle.tick - battle.last_bell_tick <= battle.rules.seconds_to_ticks(md.beat_window_seconds):
				var reachable: Dictionary[Vector2i, int] = battle.board.reachable(u, reach)
				for h: Vector2i in reachable:
					if h != u.hex:
						out.append(battle._choice(h, battle.board.path_to(h)))
			else:
				out = battle._fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.LEAP:
			for h: Vector2i in battle.board.hexes():
				var dist: int = HexCoord.distance_v(u.hex, h)
				if dist >= 1 and dist <= reach and battle.board.is_free(u, h):
					out.append(battle._choice(h, [h]))
		MoveData.Verb.SINK:
			for h: Vector2i in battle.board.hexes():
				var dist: int = HexCoord.distance_v(u.hex, h)
				if dist < 1 or dist > reach or not battle.board.is_free(u, h):
					continue
				if battle.board.is_water(h) or battle.board.beside_canal(h) or not battle._beside_status(h, md.landing_status).is_empty():
					out.append(battle._choice(h, [h]))
	return out


func _choice(dest: Vector2i, path: Array[Vector2i]) -> Battle.MoveChoice:
	var c: Battle.MoveChoice = Battle.MoveChoice.new()
	c.dest = dest
	c.path = path
	return c


## Free hexes within `steps` by any free path: the verb's fallback.
func _fallback_choices(u: Unit, steps: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reachable: Dictionary[Vector2i, int] = battle.board.reachable(u, steps)
	for h: Vector2i in reachable:
		if h != u.hex:
			var c: Battle.MoveChoice = battle._choice(h, battle.board.path_to(h))
			c.fallback = true
			out.append(c)
	return out


## `u`'s living summons with id `summon_id` within `reach` hexes.
func _own_summons(u: Unit, summon_id: StringName, reach: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in battle.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null and v.summon.id == summon_id and HexCoord.distance_v(u.hex, v.hex) <= reach:
			out.append(v)
	return out


## Units beside `h` that have status `status_id`.
func _beside_status(h: Vector2i, status_id: StringName) -> Array[Unit]:
	var out: Array[Unit] = []
	if status_id == &"":
		return out
	for d: int in 6:
		var v: Unit = battle.board.unit_at(h + HexCoord.DIRECTIONS[d])
		if v != null and v.on_board() and v.has_status(status_id):
			out.append(v)
	return out


## The class Move (core rules 3.1). `paid_by` is a tapped Motion face: it
## pays the cost and the cooldown is ignored.
func _cmd_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> void:
	var h: HeroState = u.hero
	var md: MoveData = h.class_data.move
	var p: Battle.MovePlan = battle._plan_move(u, cmd, paid_by)
	if not p.error.is_empty():
		battle._reject(cmd, p.error)
		return
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	for i: int in md.sockets.size():
		if p.fills[i] != null:
			battle._apply_socket(u, md.sockets[i], p.fills[i], ctx)
	var c: Battle.MoveChoice = p.choice
	var pays_own_cost: bool = paid_by == null
	var toss: bool = md.verb == MoveData.Verb.LEAP and (p.cost == null or p.cost.kind != Face.Kind.STAR)
	# Commit.
	for f: Face in p.fills:
		if f != null:
			battle._spend_face(u, f)
	battle._gain_socket_ward(u, md.sockets, p.fills)
	if p.cost != null:
		battle._spend_face(u, p.cost)
	elif battle._has_face_cost(md) or c.fallback:
		battle._apply_drawbacks(u, md.fallback_drawbacks, -1)
		battle._apply_drawbacks_after(u, md.fallback_drawbacks, -1)
	if pays_own_cost:
		if not p.waived:
			battle._apply_drawbacks(u, md.drawbacks, -1)
			battle._apply_drawbacks_after(u, md.drawbacks, -1)
		if md.gauge_cost > 0:
			if h.gauge >= md.gauge_cost:
				h.gauge -= md.gauge_cost
				battle._emit(battle.T.GAUGE_CHANGED, u.id, -1, h.gauge, h.class_data.gauge.id if h.class_data.gauge != null else &"")
			else:
				battle._deal_damage(null, u, md.hp_cost_if_gauge_short, -1, false, md.id)
		if md.costs_satchel_roll and h.class_data.satchel_dice != null:
			battle._start_cooldown(u, h.group(&"satchel"), h.class_data.satchel_dice.cooldown_seconds)
	battle._interrupt_channel(u)
	if pays_own_cost:
		battle._start_cooldown(u, h.group(&"move"), md.cooldown_seconds)
	h.moves += 1
	var ev: BattleEvent = battle._emit(battle.T.CLASS_MOVE, u.id, c.other_id, c.path.size(), md.id, "fallback" if p.cost == null and (battle._has_face_cost(md) or c.fallback) else "paid")
	ev.hex = c.dest
	ev.hexes = c.path
	if not u.active():
		return
	var other: Unit = battle.unit(c.other_id)
	match md.verb:
		MoveData.Verb.GLIDE:
			if md.lays_butter:
				battle.lay_butter(u, c.path)
			battle.board.place(u, c.dest)
			var e: BattleEvent = battle._emit(battle.T.GLIDED, u.id, -1, c.path.find(c.dest) + 1)
			e.hex = u.hex
			battle._terrain_enter(u)
		MoveData.Verb.SWAP, MoveData.Verb.CROOK:
			if c.fallback:
				battle._move(u, c.dest)
			else:
				battle._swap(u, other)
		MoveData.Verb.RIDE:
			if c.fallback:
				battle._move(u, c.dest)
			else:
				battle.board.place(other, c.wheel_to)
				var we: BattleEvent = battle._emit(battle.T.MOVED, other.id, -1, c.travelled)
				we.hex = c.wheel_to
				battle._move(u, c.dest)
				var struck: Unit = battle.unit(c.strike_id)
				if struck != null and struck.on_board():
					var dmg: int = (md.strike_damage + md.strike_damage_per_hex * c.travelled) * md.strike_damage_percent / 100
					battle._move_hit(u, md, struck, dmg, ctx)
					if md.strike_status != &"" and struck.on_board() and not battle.parries(u, struck):
						battle._apply_status(struck, battle.rules.status(md.strike_status), 1, u)
		_:
			var from: Vector2i = u.hex
			if md.melts_butter:
				battle._melt_butter(c.path)
			if not c.fallback:
				for hx: Vector2i in c.path:
					var v: Unit = battle.board.unit_at(hx)
					if v == null or v == u or not v.on_board():
						continue
					if md.verb == MoveData.Verb.SWIM and v.canal_born:
						var travel: int = HexCoord.direction_between(from, hx)
						battle._push(v, travel + 1, 1, u.id)
					elif md.path_damage > 0 or md.path_status != &"":
						battle._move_hit(u, md, v, md.path_damage, ctx)
			var land: Vector2i = c.dest
			if toss:
				var heads: bool = battle.rng.range_int(0, 1) == 1
				battle._emit(battle.T.COIN_TOSSED, u.id, u.id, 1 if heads else 0, md.id)
				if not heads:
					var spots: Array[Vector2i] = []
					for d: int in 6:
						var n: Vector2i = c.dest + HexCoord.DIRECTIONS[d]
						if battle.board.is_free(u, n):
							spots.append(n)
					if not spots.is_empty():
						land = spots[battle.rng.pick_index(spots.size())]
			if u.active():
				battle._move(u, land)
				for v: Unit in battle._beside_status(land, md.landing_status):
					battle._apply_status(v, battle.rules.status(md.landing_status), 1, u)
	# The anchor pays last, so a lamp or wheel at its last HP still carries you.
	if pays_own_cost and not p.waived and other != null and other.alive and not c.fallback:
		if md.anchor_hp_cost > 0:
			battle._deal_damage(null, other, md.anchor_hp_cost, -1, false, md.id)
		if md.anchor_bells_cost > 0 and other.bells_left > 0:
			other.bells_left = maxi(other.bells_left - md.anchor_bells_cost, 0)
			if other.bells_left == 0:
				battle._expire_summon(other)


## A Move that hits counts as a hero's card hit (core rules 3.1): Duet
## applies and allies take the friendly share.
func _move_hit(u: Unit, md: MoveData, v: Unit, dmg: int, ctx: Battle.PlayContext) -> void:
	if battle.parries(u, v):
		# Riposte (core rules 6.5): a Move that hits it is parried too.
		battle._parry(u, v, md.id)
		return
	if dmg > 0:
		battle._deal_damage(u, v, dmg, u.id, true, md.id)
	if md.path_status != &"" and v.on_board():
		battle._apply_status(v, battle.rules.status(md.path_status), md.path_status_stacks, u)
	for e: EffectData in ctx.extra:
		if v.on_board():
			battle._apply_effect(e, u, v, ctx)


## `u` and `v` trade hexes. Every telegraph on a hex now falls on whoever
## stands there; a monster swapped into another monster's intent is a
## redirect credited to `u` (a Turnabout when it lands).
func _swap(u: Unit, v: Unit) -> void:
	var a: Vector2i = u.hex
	var b: Vector2i = v.hex
	battle.board.place(u, b)
	battle.board.place(v, a)
	var e: BattleEvent = battle._emit(battle.T.SWAPPED, u.id, v.id, HexCoord.distance_v(a, b))
	e.hex = b
	e.hexes = [a, b]
	if v.team == Unit.Team.MONSTERS:
		for it: Intent in battle.intents:
			var owner: Unit = battle.unit(it.owner_id)
			if owner != null and owner != v and owner.team == Unit.Team.MONSTERS and battle.intent_hexes(it).has(a):
				it.redirected_by = u.id
	battle._terrain_enter(u)
	battle._terrain_enter(v)


# --- Butter (core rules 8.1) --------------------------------------------------

## Lays `owner`'s butter on `hexes` (walls and water excluded).

## Lays `owner`'s butter on `hexes` (walls and water excluded).
func lay_butter(owner: Unit, hexes: Array[Vector2i]) -> void:
	var laid: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if battle.board.is_solid(h) or battle.board.is_water(h):
			continue
		battle.board.butter[h] = battle.rules.butter_bells
		battle.board.butter_owner[h] = owner.id
		battle.board.butter_card[h] = battle._card_in_play if owner.hero != null and owner.hero == battle._card_hero else &""
		battle.board.butter_order[h] = battle._butter_seq
		battle._butter_seq += 1
		laid.append(h)
	if laid.is_empty():
		return
	var e: BattleEvent = battle._emit(battle.T.BUTTER_LAID, owner.id, -1, laid.size())
	e.hexes = laid
	var mine: Array[Vector2i] = []
	for h: Vector2i in battle.board.butter_owner:
		if battle.board.butter_owner[h] == owner.id:
			mine.append(h)
	if mine.size() <= battle.rules.butter_max_hexes:
		return
	mine.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return battle.board.butter_order[a] < battle.board.butter_order[b])
	var old: Array[Vector2i] = mine.slice(0, mine.size() - battle.rules.butter_max_hexes)
	battle._melt_butter(old)


func _melt_butter(hexes: Array[Vector2i]) -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if battle.board.butter.has(h):
			battle.board.butter.erase(h)
			battle.board.butter_owner.erase(h)
			battle.board.butter_card.erase(h)
			battle.board.butter_order.erase(h)
			gone.append(h)
	if not gone.is_empty():
		var e: BattleEvent = battle._emit(battle.T.BUTTER_MELTED, -1, -1, gone.size())
		e.hexes = gone


func _tick_flood() -> void:
	var dry: Array[Vector2i] = []
	for h: Vector2i in battle.board.flood.keys():
		battle.board.flood[h] -= 1
		if battle.board.flood[h] <= 0:
			battle.board.flood.erase(h)
			battle.board.set_cell(h, Board.Cell.STREET)
			dry.append(h)
	if not dry.is_empty():
		var e: BattleEvent = battle._emit(battle.T.TERRAIN_SET, -1, -1, 0, &"street")
		e.hexes = dry


func _flood(source: Unit, start: Vector2i, count: int, bells: int) -> void:
	var hexes: Array[Vector2i] = battle.board.flood_hexes(start, count)
	if hexes.is_empty():
		return
	for h: Vector2i in hexes:
		battle.board.flood[h] = bells
		battle.board.set_cell(h, Board.Cell.CANAL)
	battle._melt_butter(hexes)
	var e: BattleEvent = battle._emit(battle.T.TERRAIN_SET, source.id, -1, bells, &"canal")
	e.hexes = hexes
	for h: Vector2i in hexes:
		var v: Unit = battle.board.unit_at(h)
		if v != null and v.on_board() and not v.canal_born and not v.canal_walker:
			battle._enter_canal(v, source.id)


func _tick_butter() -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in battle.board.butter.keys():
		battle.board.butter[h] -= 1
		if battle.board.butter[h] <= 0:
			gone.append(h)
	battle._melt_butter(gone)


## Called when `u` enters a butter hex moving in `dir`. Monsters, and heroes
## that were pushed, skid; moving summons glide; other heroes stay (they glide
## with their own Move). Returns true if the unit's movement was taken over.
func _enter_butter(u: Unit, dir: int, credit: int, pushed: bool = false) -> bool:
	if not u.on_board() or not battle.board.butter.has(u.hex):
		return false
	if battle._skids_on_butter(u, pushed):
		if credit >= 0:
			battle._skid(u, dir, credit)
		else:
			# A unit that walked onto butter: the butter's layer and card.
			var prev: StringName = battle._card_override
			battle._card_override = battle.board.butter_card.get(u.hex, &"")
			battle._skid(u, dir, battle.board.butter_owner.get(u.hex, -1))
			battle._card_override = prev
		return true
	if u.kind == Unit.Kind.SUMMON and u.move > 0:
		var foe: Unit = battle._nearest(u.hex, battle.monsters())
		if foe == null:
			return false
		var best: Vector2i = u.hex
		var best_d: int = HexCoord.distance_v(u.hex, foe.hex)
		for h: Vector2i in battle.board.butter_trail(u.hex):
			if battle.board.is_free(u, h) and HexCoord.distance_v(h, foe.hex) < best_d:
				best = h
				best_d = HexCoord.distance_v(h, foe.hex)
		if best != u.hex:
			battle.board.place(u, best)
			var e: BattleEvent = battle._emit(battle.T.GLIDED, u.id, -1, 0)
			e.hex = best
			battle._terrain_enter(u)
		return true
	return false


## True if `u` skids when it enters butter: every monster, and a hero moved
## by a push.
func _skids_on_butter(u: Unit, pushed: bool) -> bool:
	return u.team == Unit.Team.MONSTERS or (pushed and u.is_hero())


## A unit (a monster, or a pushed hero) skids in `dir` until it would hit
## something or has skidded the rules' maximum. A collision hurts it and what
## it hit, allies included. Its live aimed intents move with it and turn to
## the skid direction. The skid counters count monsters only.
func _skid(m: Unit, dir: int, credit: int) -> void:
	var start: Vector2i = m.hex
	var blocker: Unit = null
	var collided: bool = false
	var counted: bool = m.team == Unit.Team.MONSTERS
	if counted:
		battle.skids += 1
	for k: int in battle.rules.skid_max_hexes:
		var nxt: Vector2i = m.hex + HexCoord.DIRECTIONS[dir]
		blocker = battle.board.unit_at(nxt)
		if blocker != null or battle.board.is_solid(nxt) or not (battle.board.can_stand(m, nxt) or battle.board.is_water(nxt)):
			collided = true
			break
		battle.board.place(m, nxt)
		if battle.board.is_water(nxt) and not (m.canal_born or m.canal_walker):
			var se: BattleEvent = battle._emit(battle.T.SKIDDED, m.id, credit, HexCoord.distance_v(start, nxt))
			se.hex = nxt
			battle._enter_canal(m, credit)
			return
	var e: BattleEvent = battle._emit(battle.T.SKIDDED, m.id, credit, HexCoord.distance_v(start, m.hex))
	e.hex = m.hex
	for it: Intent in battle.live_intents_of(m):
		if it.data.anchor == IntentData.Anchor.AIMED and it.facing != dir:
			it.facing = dir
			battle._emit(battle.T.TELEGRAPH_ROTATED, credit, m.id, it.uid, it.data.id)
	if collided:
		if counted:
			battle.skid_collisions += 1
		battle._emit(battle.T.BUMPED, m.id, blocker.id if blocker != null else -1, 0, &"skid")
		battle._bump(m, blocker, battle.rules.skid_collision_damage, credit, &"skid")
	if m.on_board():
		battle._terrain_enter(m)


func _move(u: Unit, to: Vector2i) -> void:
	var from: Vector2i = u.hex
	battle.board.place(u, to)
	var e: BattleEvent = battle._emit(battle.T.MOVED, u.id, -1, HexCoord.distance_v(from, to))
	e.hex = to
	battle._terrain_enter(u)


func _terrain_enter(u: Unit) -> void:
	if not battle.board.terrain.has(u.hex):
		return
	var applies: StringName = battle.board.terrain[u.hex].terrain_applies_status
	if applies != &"":
		battle._apply_status(u, battle.rules.status(applies), 1, null)


## `mover` ran into `blocker` (null for a wall): both take `dmg`. An object
## with Bump extras adds damage and a status to the mover; a flocked summon
## takes no Bump damage.
## The pusher's credit and card take the Bump; an object's extra damage
## and status are credited to the object's owner and card.
func _bump(mover: Unit, blocker: Unit, dmg: int, credit: int, cause: StringName) -> void:
	battle._break_shell(mover, cause)
	battle._break_shell(blocker, cause)
	var mover_dmg: int = dmg
	var extra: Array[Battle.Share] = []
	if blocker != null and blocker.summon != null and blocker.summon.bump_extra_damage > 0:
		mover_dmg += blocker.summon.bump_extra_damage
		extra.append(Battle.Share.new(blocker.owner_id, blocker.summon_card, blocker.summon.bump_extra_damage))
	if battle._flock(mover) == null or not battle._flock(mover).flock_no_bump:
		battle._deal_damage(null, mover, mover_dmg, credit, false, cause, true, AUTO_CARD, extra)
	if blocker != null and (battle._flock(blocker) == null or not battle._flock(blocker).flock_no_bump):
		battle._deal_damage(null, blocker, dmg, credit, false, cause)
	if blocker != null and blocker.summon != null and blocker.summon.bump_status != &"" and mover.on_board():
		battle._apply_status(mover, battle.rules.status(blocker.summon.bump_status), maxi(blocker.bump_stacks, 1), battle.unit(blocker.owner_id), -1, blocker.summon_card)


## Flocking (Scrap Shepherd): the owner's flock status if `v` is a summon
## beside enough summons of its own kind, else null.
func _flock(v: Unit) -> StatusData:
	if v == null or v.kind != Unit.Kind.SUMMON or v.summon == null:
		return null
	var owner: Unit = battle.unit(v.owner_id)
	if owner == null:
		return null
	for inst: StatusInstance in owner.statuses.values():
		var d: StatusData = inst.data
		if d.flock_min_adjacent <= 0:
			continue
		var n: int = 0
		for i: int in 6:
			var w: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if w != null and w.alive and w.summon == v.summon and w.owner_id == v.owner_id:
				n += 1
		if n >= d.flock_min_adjacent:
			return d
	return null


func _plan_push(target: Unit, from: Vector2i, dir: int, n: int) -> Battle.PushPlan:
	var p: Battle.PushPlan = Battle.PushPlan.new()
	if n <= 0 or not target.on_board() or target.push_immune:
		return p
	var at: Vector2i = from
	for k: int in n:
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[posmod(dir, 6)]
		var blocker: Unit = battle.board.unit_at(nxt)
		if battle.board.is_solid(nxt) or (blocker != null and blocker != target):
			p.bump = n - k
			p.blocker = blocker
			break
		at = nxt
		p.path.append(nxt)
		if battle.board.is_water(nxt) and not target.canal_born:
			p.water = true
			break
		if battle.board.butter.has(nxt) and battle._skids_on_butter(target, true):
			break
	return p


## Pushes and returns the hexes actually moved.
func _push(target: Unit, dir: int, n: int, credit: int) -> int:
	var p: Battle.PushPlan = battle._plan_push(target, target.hex, dir, n)
	var start: Vector2i = target.hex
	if not p.path.is_empty():
		battle.board.place(target, p.path.back())
		battle._break_shell(target, &"push")
	if p.water:
		var pe: BattleEvent = battle._emit(battle.T.PUSHED, target.id, credit, HexCoord.distance_v(start, target.hex))
		pe.hex = target.hex
		battle._enter_canal(target, credit)
		return HexCoord.distance_v(start, target.hex)
	if p.bump > 0:
		battle._emit(battle.T.BUMPED, target.id, p.blocker.id if p.blocker != null else -1, p.bump)
		battle._bump(target, p.blocker, p.bump * battle.rules.bump_damage_per_hex, credit, &"bump")
	var moved: int = HexCoord.distance_v(start, target.hex)
	if target.alive and moved > 0:
		var e: BattleEvent = battle._emit(battle.T.PUSHED, target.id, credit, moved)
		e.hex = target.hex
		battle._terrain_enter(target)
		battle._enter_butter(target, posmod(dir, 6), credit, true)
	return moved


func _pull(target: Unit, toward: Unit, n: int) -> void:
	if n <= 0 or not target.on_board() or target.push_immune:
		return
	var start: Vector2i = target.hex
	var last_dir: int = -1
	for k: int in n:
		var dir: int = HexCoord.direction_between(target.hex, toward.hex)
		var nxt: Vector2i = target.hex + HexCoord.DIRECTIONS[dir]
		if not battle.board.is_free(target, nxt):
			break
		battle.board.place(target, nxt)
		battle._break_shell(target, &"pull")
		last_dir = dir
		if battle.board.butter.has(nxt) and target.team == Unit.Team.MONSTERS:
			break
	if target.hex != start:
		var e: BattleEvent = battle._emit(battle.T.PUSHED, target.id, toward.id, -HexCoord.distance_v(start, target.hex))
		e.hex = target.hex
		battle._enter_butter(target, last_dir, toward.id)


func _enter_canal(u: Unit, credit: int) -> void:
	if u.canal_walker:
		return
	if not u.is_hero() and u.max_hp <= battle.rules.drown_max_hp:
		var de: BattleEvent = battle._emit(battle.T.DROWNED, u.id, credit, u.hp)
		var dcard: StringName = battle._resolve_card(credit, null)
		var hero_u: Unit = battle.unit(credit)
		if hero_u != null and hero_u.hero != null:
			de.source_hero = hero_u.id
			de.source_card = dcard
			if u.team == Unit.Team.MONSTERS:
				battle._credit_damage(credit, dcard, u.hp, battle._resolved_indirect)
		u.hp = 0
		battle._kill(u, credit)
		return
	battle._deal_damage(null, u, battle.rules.canal_damage, credit, false, &"canal")
	if u.alive and battle.board.unit_at(u.hex) == u:
		battle.board.place(u, battle.board.nearest_free(u, u.hex, true))


# --- Elements and statuses --------------------------------------------------

## Whistle: each of `owner`'s moving summons moves up to `n` hexes in `dir`,
## the farthest along first. One that runs into a unit or wall Bumps; water stops it.
## Each Bump into an enemy unit also deals it `bump_hit` damage from `owner`'s card.
func _move_summons(owner: Unit, dir: int, n: int, bump_hit: int = 0) -> void:
	if owner == null:
		return
	var flock: Array[Unit] = []
	for v: Unit in battle.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == owner.id and v.move > 0:
			flock.append(v)
	var step: Vector2i = HexCoord.DIRECTIONS[dir]
	flock.sort_custom(func(a: Unit, b: Unit) -> bool:
		var pa: int = a.hex.x * step.x + a.hex.y * step.y
		var pb: int = b.hex.x * step.x + b.hex.y * step.y
		return a.id < b.id if pa == pb else pa > pb)
	for v: Unit in flock:
		if not v.on_board():
			continue
		var start: Vector2i = v.hex
		for k: int in n:
			var nxt: Vector2i = v.hex + step
			var blocker: Unit = battle.board.unit_at(nxt)
			if battle.board.is_solid(nxt) or blocker != null:
				battle._emit(battle.T.BUMPED, v.id, blocker.id if blocker != null else -1, n - k)
				battle._bump(v, blocker, (n - k) * battle.rules.bump_damage_per_hex, owner.id, &"bump")
				if bump_hit > 0 and blocker != null and blocker.team != owner.team:
					battle._deal_damage(owner, blocker, bump_hit, owner.id, true, &"whistle")
				break
			if not battle.board.can_stand(v, nxt):
				break
			battle.board.place(v, nxt)
		if v.on_board() and v.hex != start:
			var ev: BattleEvent = battle._emit(battle.T.MOVED, v.id, owner.id, HexCoord.distance_v(start, v.hex))
			ev.hex = v.hex
			battle._terrain_enter(v)
