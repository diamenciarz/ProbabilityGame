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
	if not battle._movement._can_step_to(u, cmd.target_hex):
		battle._reject(cmd, "blocked")
		return
	battle._interrupt_channel(u)
	battle._movement._move(u, cmd.target_hex)
	battle._dice._start_cooldown(u, g, battle.rules.step_cooldown_seconds)

## Drawback keywords paid as the card is played (core rules 5.8). `slot` is
## the played card's slot, or -1 for a Move.
## Recoil waits until the card has resolved (_apply_drawbacks_after).
func _apply_drawbacks(u: Unit, list: Array[DrawbackData], slot: int, targets: Array[Unit] = [], force: bool = false) -> void:
	var h: HeroState = u.hero
	for d: DrawbackData in list:
		if not force and (d.fuse_seconds > 0.0 or d.kind == DrawbackData.Kind.BACKFIRE):
			continue
		match d.kind:
			DrawbackData.Kind.ENRAGE:
				for t: Unit in targets:
					if t.team == Unit.Team.MONSTERS and t.on_board():
						t.enrage += d.amount
						battle._emit(battle.T.ENRAGED, u.id, t.id, d.amount)
			DrawbackData.Kind.CORRUPTION:
				battle._gain_gauge(u, d.amount)

## Recoil, paid once the card has resolved (core rules 5.8).
func _apply_drawbacks_after(u: Unit, list: Array[DrawbackData], force: bool = false) -> void:
	for d: DrawbackData in list:
		if not u.on_board():
			return
		if not force and (d.fuse_seconds > 0.0 or d.kind == DrawbackData.Kind.BACKFIRE):
			continue
		match d.kind:
			DrawbackData.Kind.RECOIL:
				battle._deal_damage(null, u, d.amount, -1, false, &"recoil")

## Plans the class Move in `cmd` (core rules 3.1). Pure: changes no state.
## `paid_by` is a tapped Motion face.
func _plan_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> Battle.MovePlan:
	var p: Battle.MovePlan = Battle.MovePlan.new()
	var h: HeroState = u.hero
	var md: MoveData = h.class_data.move
	if md == null:
		p.error = "no class Move"
		return p
	p.step = paid_by == null and h.steps_ready > 0 and not h.group(&"move").is_ready()
	if paid_by == null and not p.step and not h.group(&"move").is_ready():
		p.error = "cooldown"
		return p
	if battle._intents._blocks_own_move(u):
		p.error = "cannot move"
		return p
	# Cost first, so a face that pays is not taken by a socket: the tapped
	# face, a chosen face, the oldest fitting face, or the fallback.
	p.cost = paid_by
	if p.cost == null and not p.step and cmd.face_uid >= 0:
		p.cost = h.find_face(cmd.face_uid)
		if p.cost == null or not battle._movement._pays_move(p.cost, md, true):
			p.error = "face cannot pay"
			return p
	if p.cost == null and not p.step and battle._movement._has_face_cost(md):
		for f: Face in h.tray:
			if battle._movement._pays_move(f, md, false):
				p.cost = f
				break
		if p.cost == null and md.fallback_drawbacks.is_empty():
			p.error = "no face to pay"
			return p
	p.fills = battle._cards._fill_socket_list(u, md.sockets, cmd.face_uids, p.cost, false)
	# Step: the Motion face that makes the Move also fills its first empty [M] socket.
	if paid_by != null and paid_by.has(Face.MOTION):
		for i: int in md.sockets.size():
			if p.fills[i] == null and md.sockets[i].kind == SocketData.Kind.MOTION:
				p.fills[i] = paid_by
				break
	for i: int in md.sockets.size():
		if p.fills[i] == null:
			if md.sockets[i].required:
				p.error = "needs socket %d" % i
				return p
		elif md.sockets[i].waives_move_cost:
			p.waived = true
	var bonus: int = battle._movement._move_bonus(md, p.fills)
	if p.step:
		bonus += _step_bonus(md, p.fills)
	if md.verb == MoveData.Verb.GLIDE and Board.line_direction(u.hex, cmd.target_hex) < 0:
		p.error = "not in a line"
		return p
	for c: Battle.MoveChoice in battle._movement._move_choices(u, md, bonus):
		if c.dest == cmd.target_hex:
			p.choice = c
			break
	if p.choice == null:
		p.error = "out of range"
		if md.verb == MoveData.Verb.GLIDE and battle._movement._move_line(u, md, Board.line_direction(u.hex, cmd.target_hex), bonus).has(cmd.target_hex):
			p.error = "blocked"
		return p
	if _swap_ally_blocked(u, md, p.choice.other_id, p.cost != null or p.step or p.waived):
		p.error = "ally needs a paid swap"
		return p
	return p

## SWAP with `swap_allies_need_face`: an allied hero is not a target when the
## Move would be paid with its fallback drawbacks instead of a face or a Step.
func _swap_ally_blocked(u: Unit, md: MoveData, other_id: int, paid: bool) -> bool:
	if paid or not md.swap_allies_need_face or md.verb != MoveData.Verb.SWAP or other_id < 0:
		return false
	var v: Unit = battle.unit(other_id)
	return v != null and v.is_hero() and v.team == u.team

func _has_face_cost(md: MoveData) -> bool:
	return md.cost_symbol != &"" or md.cost_any_face

## Whether `f` pays the Move's face cost. `_chosen` is kept for callers that pick a face.
func _pays_move(f: Face, md: MoveData, _chosen: bool) -> bool:
	if f == null or f.is_blank():
		return false
	if md.cost_any_face:
		return true
	return md.cost_symbol != &"" and f.has(md.cost_symbol)

## A Step's face counts in the Move's first empty [M] socket (dice 1.1).
func _step_bonus(md: MoveData, fills: Array[Face]) -> int:
	for i: int in md.sockets.size():
		if md.sockets[i].kind == SocketData.Kind.MOTION and (i >= fills.size() or fills[i] == null):
			return md.sockets[i].bonus_area
	return 0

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
	return MoveRegistry.choices(self, u, md, bonus)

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
			var c: Battle.MoveChoice = battle._movement._choice(h, battle.board.path_to(h))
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
	var p: Battle.MovePlan = battle._movement._plan_move(u, cmd, paid_by)
	if not p.error.is_empty():
		battle._reject(cmd, p.error)
		return
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	for i: int in md.sockets.size():
		if p.fills[i] != null:
			battle._effects._apply_socket(u, md.sockets[i], p.fills[i], ctx)
	var c: Battle.MoveChoice = p.choice
	var pays_own_cost: bool = paid_by == null and not p.step
	if p.step:
		h.steps_ready -= 1
	var toss: bool = md.verb == MoveData.Verb.LEAP and (p.cost == null or not p.cost.has(Face.MOTION))
	# Commit.
	for f: Face in p.fills:
		if f != null:
			battle._dice._spend_face(u, f)
	battle._effects._gain_socket_ward(u, md.sockets, p.fills)
	if p.cost != null:
		if not p.fills.has(p.cost):
			battle._dice._spend_face(u, p.cost)
	elif not p.step and (battle._movement._has_face_cost(md) or c.fallback):
		battle._movement._apply_drawbacks(u, md.fallback_drawbacks, -1)
		battle._movement._apply_drawbacks_after(u, md.fallback_drawbacks, -1)
	if pays_own_cost:
		if not p.waived:
			battle._movement._apply_drawbacks(u, md.drawbacks, -1)
			battle._movement._apply_drawbacks_after(u, md.drawbacks, -1)
		if md.gauge_cost > 0:
			if h.gauge >= md.gauge_cost:
				h.gauge -= md.gauge_cost
				battle._emit(battle.T.GAUGE_CHANGED, u.id, -1, h.gauge, h.class_data.gauge.id if h.class_data.gauge != null else &"")
			else:
				battle._deal_damage(null, u, md.hp_cost_if_gauge_short, -1, false, md.id)
		if md.costs_satchel_roll and h.class_data.satchel_dice != null:
			var reload: float = BagPrice.reload_seconds(battle.rules, h.class_data.satchel_dice.dice.size())
			battle._dice._start_cooldown(u, h.group(&"satchel"), reload)
	battle._interrupt_channel(u)
	if pays_own_cost:
		battle._dice._start_cooldown(u, h.group(&"move"), md.cooldown_seconds)
	h.moves += 1
	var ev: BattleEvent = battle._emit(battle.T.CLASS_MOVE, u.id, c.other_id, c.path.size(), md.id, "fallback" if p.cost == null and (battle._movement._has_face_cost(md) or c.fallback) else "paid")
	ev.hex = c.dest
	ev.hexes = c.path
	if not u.active():
		return
	var other: Unit = battle.unit(c.other_id)
	MoveRegistry.execute(self, u, md, c, ctx, other, toss)
	# A shot waiting for this hero's Step launches from where they land.
	battle._projectiles.release(u)
	# Every second Move that ends in a canal pays the class cost. The first,
	# third and so on are free. A street step does not count.
	var swim_cost: int = 0
	if u.hero != null and u.hero.class_data != null:
		swim_cost = u.hero.class_data.canal_swim_cost
	if u.alive and swim_cost > 0 and battle.board.is_water(u.hex):
		u.hero.canal_swims += 1
		if u.hero.canal_swims % 2 == 0:
			battle._deal_damage(u, u, swim_cost, -1, false, &"canal_swim")
	# The anchor pays last, so a lamp or wheel at its last HP still carries you.
	if pays_own_cost and not p.waived and other != null and other.alive and not c.fallback:
		if md.anchor_hp_cost > 0:
			battle._deal_damage(null, other, md.anchor_hp_cost, -1, false, md.id)
		if md.anchor_bells_cost > 0 and other.bells_left > 0:
			other.bells_left = maxi(other.bells_left - md.anchor_bells_cost, 0)
			if other.bells_left == 0:
				battle._spawning._expire_summon(other)

## A Move that hits counts as a hero's card hit (core rules 3.1):
## allies take the friendly share.
func _move_hit(u: Unit, md: MoveData, v: Unit, dmg: int, ctx: Battle.PlayContext) -> void:
	if battle.parries(u, v):
		# Riposte (core rules 6.5): a Move that hits it is parried too.
		battle._damage._parry(u, v, md.id)
		return
	if dmg > 0:
		battle._deal_damage(u, v, dmg, u.id, true, md.id)
	if md.path_status != &"" and v.on_board():
		battle._apply_status(v, battle.rules.status(md.path_status), md.path_status_stacks, u)
	for e: EffectData in ctx.extra:
		if v.on_board():
			battle._effects._apply_effect(e, u, v, ctx)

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
	battle._movement._terrain_enter(u)
	battle._movement._terrain_enter(v)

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
	battle._movement._melt_butter(old)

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
		# The hex under a canal-bound unit just became street. Put it back
		# on the nearest water before anyone acts from the dry hex.
		battle._movement._reel_bound()

func _flood(source: Unit, start: Vector2i, count: int, bells: int) -> void:
	var hexes: Array[Vector2i] = battle.board.flood_hexes(start, count)
	if hexes.is_empty():
		return
	for h: Vector2i in hexes:
		battle.board.flood[h] = bells
		battle.board.set_cell(h, Board.Cell.CANAL)
	battle._movement._melt_butter(hexes)
	var e: BattleEvent = battle._emit(battle.T.TERRAIN_SET, source.id, -1, bells, &"canal")
	e.hexes = hexes
	for h: Vector2i in hexes:
		var v: Unit = battle.board.unit_at(h)
		if v != null and v.on_board() and not v.canal_born and not v.canal_walker:
			battle._movement._enter_canal(v, source.id)

func _tick_butter() -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in battle.board.butter.keys():
		battle.board.butter[h] -= 1
		if battle.board.butter[h] <= 0:
			gone.append(h)
	battle._movement._melt_butter(gone)

## Called when `u` enters a butter hex moving in `dir`. Monsters, and heroes
## that were pushed, skid; moving summons glide; other heroes stay (they glide
## with their own Move). Returns true if the unit's movement was taken over.
func _enter_butter(u: Unit, dir: int, credit: int, pushed: bool = false) -> bool:
	if not u.on_board() or not battle.board.butter.has(u.hex):
		return false
	if battle._movement._skids_on_butter(u, pushed):
		if credit >= 0:
			battle._movement._skid(u, dir, credit)
		else:
			# A unit that walked onto butter: the butter's layer and card.
			var prev: StringName = battle._card_override
			battle._card_override = battle.board.butter_card.get(u.hex, &"")
			battle._movement._skid(u, dir, battle.board.butter_owner.get(u.hex, -1))
			battle._card_override = prev
		return true
	if u.kind == Unit.Kind.SUMMON and u.move > 0:
		var foe: Unit = battle._intents._nearest(u.hex, battle.monsters())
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
			battle._movement._terrain_enter(u)
		return true
	return false

## True if `u` skids when it enters butter: every monster, and a hero moved
## by a push.
func _skids_on_butter(u: Unit, pushed: bool) -> bool:
	return u.team == Unit.Team.MONSTERS or (pushed and u.is_hero())

class SkidPlan extends RefCounted:
	var path: Array[Vector2i] = []
	var collided: bool = false
	var blocker: Unit = null
	var blocker_hex: Vector2i = Vector2i.ZERO
	var water: bool = false


class PullPlan extends RefCounted:
	var path: Array[Vector2i] = []
	var last_dir: int = -1


## Who stands on `h` once `shift` (earlier pushes in this preview) is applied.
## Null shift reads the board as it is.
func _occupant(h: Vector2i, shift: PathForecast.Shift) -> Unit:
	if shift != null and shift.here.has(h):
		return shift.here[h]
	var live: Unit = battle.board.unit_at(h)
	if shift != null and live != null and shift.gone.has(h) and shift.gone[h] == live.id:
		return null
	return live


## The skid _skid resolves, without moving anyone. `from` is the butter hex
## the unit has just entered.
func _plan_skid(m: Unit, from: Vector2i, dir: int, shift: PathForecast.Shift = null) -> SkidPlan:
	var p: SkidPlan = SkidPlan.new()
	var at: Vector2i = from
	var step: Vector2i = HexCoord.DIRECTIONS[posmod(dir, 6)]
	for k: int in battle.rules.skid_max_hexes:
		var nxt: Vector2i = at + step
		# The canal tether is not a wall. Stop on the last water hex with no
		# collision. The map edge stays a skid collision (core rules 8.1).
		if m.canal_bound and not battle.board.is_water(nxt):
			break
		var blocker: Unit = battle._movement._occupant(nxt, shift)
		if blocker != null or battle.board.is_solid(nxt) or not (battle.board.can_stand(m, nxt) or battle.board.is_water(nxt)):
			p.collided = true
			p.blocker = blocker
			p.blocker_hex = nxt
			break
		at = nxt
		p.path.append(nxt)
		if battle.board.is_water(nxt) and not (m.canal_born or m.canal_walker or m.canal_bound):
			p.water = true
			break
	return p


## A unit (a monster, or a pushed hero) skids in `dir` until it would hit
## something or has skidded the rules' maximum. A collision hurts it and what
## it hit, allies included. Its live aimed intents move with it and turn to
## the skid direction. The skid counters count monsters only.
func _skid(m: Unit, dir: int, credit: int) -> void:
	var start: Vector2i = m.hex
	var counted: bool = m.team == Unit.Team.MONSTERS
	if counted:
		battle.skids += 1
	var p: SkidPlan = battle._movement._plan_skid(m, m.hex, dir)
	if not p.path.is_empty():
		battle.board.place(m, p.path.back())
	if p.water:
		var se: BattleEvent = battle._emit(battle.T.SKIDDED, m.id, credit, HexCoord.distance_v(start, m.hex))
		se.hex = m.hex
		battle._movement._enter_canal(m, credit)
		battle._movement._reel_in(m)
		return
	var e: BattleEvent = battle._emit(battle.T.SKIDDED, m.id, credit, HexCoord.distance_v(start, m.hex))
	e.hex = m.hex
	for it: Intent in battle.live_intents_of(m):
		if it.data.anchor == IntentData.Anchor.AIMED and it.facing != dir:
			it.facing = dir
			battle._emit(battle.T.TELEGRAPH_ROTATED, credit, m.id, it.uid, it.data.id)
	if p.collided:
		if counted:
			battle.skid_collisions += 1
		battle._emit(battle.T.BUMPED, m.id, p.blocker.id if p.blocker != null else -1, 0, &"skid")
		battle._bump(m, p.blocker, battle.rules.skid_collision_damage, credit, &"skid")
	if m.on_board():
		battle._movement._terrain_enter(m)
	battle._movement._reel_in(m)

func _move(u: Unit, to: Vector2i) -> void:
	if u.canal_bound and not battle.board.is_water(to):
		battle._movement._reel_in(u)
		return
	var from: Vector2i = u.hex
	battle.board.place(u, to)
	var e: BattleEvent = battle._emit(battle.T.MOVED, u.id, -1, HexCoord.distance_v(from, to))
	e.hex = to
	battle._movement._terrain_enter(u)

## `entering` is false for the Bell's re-check of units already standing there.
func _terrain_enter(u: Unit, entering: bool = true) -> void:
	if not battle.board.terrain.has(u.hex):
		return
	var td: StatusData = battle.board.terrain[u.hex]
	var applies: StringName = td.terrain_applies_status
	if applies != &"":
		battle._apply_status(u, battle.rules.status(applies), 1, null)
	if entering and td.terrain_enter_damage > 0 and u.on_board():
		var src: Array = battle.board.terrain_source.get(u.hex, [-1, &""])
		battle._deal_damage(null, u, td.terrain_enter_damage, int(src[0]), false, td.id, true, StringName(src[1]))


## Fall Back N (core rules 5.8): `u` is pushed `n` hexes along `dir`, one hex
## at a time, and stays put when the landing hex is a wall, occupied, unsafe
## canal or inside a live enemy telegraph. Not a Move: costs nothing.
func _fall_back(u: Unit, dir: int, n: int) -> void:
	if n <= 0 or dir < 0 or not u.on_board():
		return
	var covered: Dictionary[Vector2i, bool] = battle._cards._hostile_telegraph_hexes()
	var at: Vector2i = u.hex
	for k: int in n:
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[posmod(dir, 6)]
		if battle.board.cell(nxt) == Board.Cell.NONE or not battle.board.can_stand(u, nxt) or battle.board.unit_at(nxt) != null:
			break
		at = nxt
	if at == u.hex or covered.has(at):
		return
	var from: Vector2i = u.hex
	_move(u, at)
	var e: BattleEvent = battle._emit(battle.T.FELL_BACK, u.id, -1, HexCoord.distance_v(from, at))
	e.hex = at

## `mover` ran into `blocker` (null for a wall): both take `dmg`. An object
## with Bump extras adds damage and a status to the mover; a flocked summon
## takes no Bump damage.
## The pusher's credit and card take the Bump; an object's extra damage
## and status are credited to the object's owner and card.
func _bump(mover: Unit, blocker: Unit, dmg: int, credit: int, cause: StringName) -> void:
	if blocker != null and blocker.tuning_shift != 0.0:
		battle._night5.on_weight_hit(blocker)
	battle._damage._break_shell(mover, cause)
	battle._damage._break_shell(blocker, cause)
	var mould_hit: Unit = null
	if battle._damage.is_moulded(blocker) and mover != null and mover.team == Unit.Team.MONSTERS:
		mould_hit = blocker
	elif battle._damage.is_moulded(mover) and blocker != null and blocker.team == Unit.Team.MONSTERS:
		mould_hit = mover
	battle._damage.shatter_mould_from_body(mover, blocker, cause)
	battle._damage.shatter_mould_from_body(blocker, mover, cause)
	var mover_dmg: int = dmg
	var extra: Array[Battle.Share] = []
	if blocker != null and blocker.summon != null and blocker.summon.bump_extra_damage > 0:
		mover_dmg += blocker.summon.bump_extra_damage
		extra.append(Battle.Share.new(blocker.owner_id, blocker.summon_card, blocker.summon.bump_extra_damage))
	var mover_flock: StatusInstance = battle._movement._flock_instance(mover)
	if mover_flock == null or not mover_flock.data.flock_no_bump:
		battle._deal_damage(null, mover, mover_dmg, credit, false, cause, true, AUTO_CARD, extra)
	else:
		battle._movement._log_bump_avoided(mover, mover_dmg, mover_flock, cause)
	var blocker_flock: StatusInstance = battle._movement._flock_instance(blocker)
	if blocker != null and (blocker_flock == null or not blocker_flock.data.flock_no_bump):
		battle._deal_damage(null, blocker, dmg, credit, false, cause)
	elif blocker_flock != null and blocker_flock.data.flock_no_bump:
		battle._movement._log_bump_avoided(blocker, dmg, blocker_flock, cause)
	if blocker != null and blocker.summon != null and blocker.summon.bump_status != &"" and mover.on_board():
		battle._apply_status(mover, battle.rules.status(blocker.summon.bump_status), maxi(blocker.bump_stacks, 1), battle.unit(blocker.owner_id), -1, blocker.summon_card)
	if mould_hit != null:
		battle._damage.expose_after_mould(mould_hit)

## Damage `mover` takes from a bump of `dmg`, including an object's extra
## and a flock that shrugs the hit off. The same number the preview shows.
## `_bump` logs the shrugged amount separately, so this stays the HP lost.
func _bump_amount(mover: Unit, blocker: Unit, dmg: int) -> int:
	var mover_dmg: int = dmg
	if blocker != null and blocker.summon != null and blocker.summon.bump_extra_damage > 0:
		mover_dmg += blocker.summon.bump_extra_damage
	if battle._movement._flock(mover) != null and battle._movement._flock(mover).flock_no_bump:
		return 0
	return mover_dmg


## Flocking (Scrap Shepherd): the owner's flock status if `v` is a summon
## beside enough summons of its own kind, else null.
func _flock(v: Unit) -> StatusData:
	var inst: StatusInstance = battle._movement._flock_instance(v)
	return inst.data if inst != null else null


## The owner's flock status instance when `v` is flocked, else null.
func _flock_instance(v: Unit) -> StatusInstance:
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
			return inst
	return null

## Bump damage Flocking skipped. The HP numbers are unchanged.
func _log_bump_avoided(mover: Unit, dmg: int, inst: StatusInstance, cause: StringName) -> void:
	if dmg <= 0 or inst == null:
		return
	var ev: BattleEvent = battle._emit(battle.T.BUMP_AVOIDED, mover.id, -1, dmg, cause)
	ev.source_card = inst.source_card
	ev.source_hero = battle._damage._credit_unit(inst.source_id)


## The map edge, or a canal-bound unit's next hex leaving the water.
## Either stop deals no Bump. A wall, a building or a unit still does.
func _edge_stop(u: Unit, h: Vector2i) -> bool:
	if battle.board.is_arena_edge(h):
		return true
	return u != null and u.canal_bound and not battle.board.is_water(h)


## Every canal-bound unit that is standing on dry ground goes back to water.
func _reel_bound() -> void:
	for u: Unit in battle.units:
		battle._movement._reel_in(u)


## Moves `u` to the nearest empty water hex when the tether has been left
## behind (a flood dried, or a step that landed on the street). No Bump.
func _reel_in(u: Unit) -> void:
	if u == null or not u.alive or not u.canal_bound or not u.on_board():
		return
	if battle.board.is_water(u.hex):
		return
	var dest: Vector2i = battle.board.nearest_water(u, u.hex)
	if dest == u.hex or not battle.board.is_water(dest):
		return
	var from: Vector2i = u.hex
	battle.board.place(u, dest)
	var e: BattleEvent = battle._emit(battle.T.MOVED, u.id, -1, HexCoord.distance_v(from, dest))
	e.hex = dest


func _plan_push(target: Unit, from: Vector2i, dir: int, n: int, shift: PathForecast.Shift = null) -> Battle.PushPlan:
	var p: Battle.PushPlan = Battle.PushPlan.new()
	if n <= 0 or not target.on_board() or target.immovable():
		return p
	var at: Vector2i = from
	for k: int in n:
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[posmod(dir, 6)]
		# The map edge, and the canal tether, stop the move on the last legal
		# hex and deal no Bump. A unit standing past that edge is not hit.
		if battle._movement._edge_stop(target, nxt):
			break
		var blocker: Unit = battle._movement._occupant(nxt, shift)
		if battle.board.is_solid(nxt) or (blocker != null and blocker != target):
			p.bump = n - k
			p.blocker = blocker
			break
		at = nxt
		p.path.append(nxt)
		if battle.board.is_water(nxt) and not target.canal_born and not target.canal_bound:
			p.water = true
			break
		if battle.board.butter.has(nxt) and battle._movement._skids_on_butter(target, true):
			break
	return p

## Pushes and returns the hexes actually moved.
func _push(target: Unit, dir: int, n: int, credit: int) -> int:
	if target != null and target.tuning_shift != 0.0:
		battle._night5.on_weight_hit(target)
		return 0
	var p: Battle.PushPlan = battle._movement._plan_push(target, target.hex, dir, n)
	var start: Vector2i = target.hex
	if not p.path.is_empty():
		battle.board.place(target, p.path.back())
		battle._damage._break_shell(target, &"push")
	if p.water:
		var pe: BattleEvent = battle._emit(battle.T.PUSHED, target.id, credit, HexCoord.distance_v(start, target.hex))
		pe.hex = target.hex
		battle._movement._enter_canal(target, credit)
		return HexCoord.distance_v(start, target.hex)
	if p.bump > 0:
		battle._emit(battle.T.BUMPED, target.id, p.blocker.id if p.blocker != null else -1, p.bump)
		battle._bump(target, p.blocker, p.bump * battle.rules.bump_damage_per_hex, credit, &"bump")
	var moved: int = HexCoord.distance_v(start, target.hex)
	if target.alive and moved > 0:
		var e: BattleEvent = battle._emit(battle.T.PUSHED, target.id, credit, moved)
		e.hex = target.hex
		battle._movement._terrain_enter(target)
		battle._movement._enter_butter(target, posmod(dir, 6), credit, true)
	battle._movement._reel_in(target)
	if moved > 0 or p.bump > 0:
		battle._night5.interrupt(target, credit)
	return moved

## Where `u` stands once `shift` (earlier moves in this preview) is applied.
func standing(u: Unit, shift: PathForecast.Shift) -> Vector2i:
	if u == null:
		return Vector2i.ZERO
	if shift != null:
		for h: Vector2i in shift.here:
			if shift.here[h] == u:
				return h
	return u.hex


## The pull _pull resolves, without moving anyone. Stops at the first hex
## the unit cannot enter, and on butter when the unit is a monster.
## `use_aim` pulls toward `aim` (a lunge that has not been placed yet).
func _plan_pull(target: Unit, toward: Unit, n: int, shift: PathForecast.Shift = null, aim: Vector2i = Vector2i.ZERO, use_aim: bool = false) -> PullPlan:
	var p: PullPlan = PullPlan.new()
	if n <= 0 or target == null or toward == null or not target.on_board() or target.immovable():
		return p
	var at: Vector2i = battle._movement.standing(target, shift)
	var toward_hex: Vector2i = aim if use_aim else battle._movement.standing(toward, shift)
	for k: int in n:
		var dir: int = HexCoord.direction_between(at, toward_hex)
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[dir]
		if battle._movement._edge_stop(target, nxt):
			break
		if not battle.board.can_stand(target, nxt) or battle._movement._occupant(nxt, shift) != null:
			break
		at = nxt
		p.path.append(nxt)
		p.last_dir = dir
		if battle.board.butter.has(nxt) and target.team == Unit.Team.MONSTERS:
			break
	return p


func _pull(target: Unit, toward: Unit, n: int) -> void:
	var p: PullPlan = battle._movement._plan_pull(target, toward, n)
	if p.path.is_empty():
		return
	battle._night5.interrupt(target, toward.id if toward != null else -1)
	var start: Vector2i = target.hex
	for h: Vector2i in p.path:
		battle.board.place(target, h)
		battle._damage._break_shell(target, &"pull")
	var e: BattleEvent = battle._emit(battle.T.PUSHED, target.id, toward.id, -HexCoord.distance_v(start, target.hex))
	e.hex = target.hex
	battle._movement._enter_butter(target, p.last_dir, toward.id)
	battle._movement._reel_in(target)

## Where pushing `target` `n` hexes along `dir` from `from` would leave it.
## Pure: the same _plan_push and _plan_skid the sim resolves with.
func predict_push(target: Unit, from: Vector2i, dir: int, n: int, shift: PathForecast.Shift = null, kind: PathForecast.Source = PathForecast.Source.ENEMY, credit: int = -1) -> PathForecast:
	var f: PathForecast = battle._movement._blank_forecast(target, from, posmod(dir, 6), kind)
	if target == null:
		return f
	var p: Battle.PushPlan = battle._movement._plan_push(target, from, dir, n, shift)
	f.path = p.path
	if not p.path.is_empty():
		f.final_hex = p.path.back()
	var blocker: Unit = null
	if p.water:
		battle._movement._finish_canal(f, target)
	elif p.bump > 0:
		blocker = p.blocker
		var stop: Vector2i = f.landing() + HexCoord.DIRECTIONS[f.direction]
		var bump_dmg: int = p.bump * battle.rules.bump_damage_per_hex
		battle._movement._finish_bump(f, target, blocker, stop, bump_dmg)
	elif not p.path.is_empty() and battle.board.butter.has(p.path.back()) and battle._movement._skids_on_butter(target, true):
		blocker = battle._movement._append_skid(f, target, f.direction, shift)
	battle._movement._seal(f, target, blocker)
	return f


## Where pulling `target` `n` hexes toward `toward` would leave it. Pure.
func predict_pull(target: Unit, toward: Unit, n: int, shift: PathForecast.Shift = null, kind: PathForecast.Source = PathForecast.Source.CARD, aim: Vector2i = Vector2i.ZERO, use_aim: bool = false) -> PathForecast:
	var origin: Vector2i = battle._movement.standing(target, shift) if target != null else Vector2i.ZERO
	var f: PathForecast = battle._movement._blank_forecast(target, origin, 0, kind)
	if target == null or toward == null:
		return f
	var p: PullPlan = battle._movement._plan_pull(target, toward, n, shift, aim, use_aim)
	if p.path.is_empty():
		return f
	f.path = p.path
	f.direction = p.last_dir
	f.final_hex = p.path.back()
	var blocker: Unit = null
	if battle.board.butter.has(f.final_hex) and battle._movement._skids_on_butter(target, false):
		blocker = battle._movement._append_skid(f, target, p.last_dir, shift)
	battle._movement._seal(f, target, blocker)
	return f


func _blank_forecast(target: Unit, from: Vector2i, dir: int, kind: PathForecast.Source) -> PathForecast:
	var f: PathForecast = PathForecast.new()
	f.source = kind
	f.mover_id = target.id if target != null else -1
	f.origin = from
	f.direction = dir
	f.final_hex = from
	return f


## Continues `f` with the skid that starts on its landing. Returns the unit
## the skid hits, or null.
func _append_skid(f: PathForecast, target: Unit, dir: int, shift: PathForecast.Shift) -> Unit:
	var s: SkidPlan = battle._movement._plan_skid(target, f.final_hex, dir, shift)
	f.path.append_array(s.path)
	if not s.path.is_empty():
		f.final_hex = s.path.back()
	f.direction = posmod(dir, 6)
	if s.water:
		battle._movement._finish_canal(f, target)
		return null
	if s.collided:
		battle._movement._finish_bump(f, target, s.blocker, s.blocker_hex, battle.rules.skid_collision_damage)
		return s.blocker
	return null


func _finish_bump(f: PathForecast, mover: Unit, blocker: Unit, hex: Vector2i, dmg: int) -> void:
	f.has_bump = true
	f.bump_hex = hex
	f.bump_damage = battle._movement._bump_amount(mover, blocker, dmg)


func _finish_canal(f: PathForecast, u: Unit) -> void:
	f.canal = true
	f.final_hex = f.landing()
	if u.canal_walker or u.canal_bound:
		return
	if not u.is_hero() and u.max_hp <= battle.rules.drown_max_hp:
		f.drown = true
		return
	# Climb out. The unit still occupies `origin` on the real board; once the
	# push resolves that hex is empty and is the street they can return to.
	f.final_hex = battle.board.nearest_free(u, f.landing(), true, f.origin, true)


func _seal(f: PathForecast, mover: Unit, blocker: Unit) -> void:
	f.harms_hero = battle._movement._harms_hero(mover, blocker, f)


func _harms_hero(mover: Unit, blocker: Unit, f: PathForecast) -> bool:
	if blocker != null and blocker.is_hero():
		return true
	if mover == null or not mover.is_hero():
		return false
	if f.has_bump or f.canal:
		return true
	for it: Intent in battle.intents:
		if not battle.hostile(it):
			continue
		for h: Vector2i in battle.intent_hexes(it):
			if f.path.has(h):
				return true
	return false


func _enter_canal(u: Unit, credit: int) -> void:
	if u.canal_walker or u.canal_bound:
		return
	if not u.is_hero() and u.max_hp <= battle.rules.drown_max_hp:
		var de: BattleEvent = battle._emit(battle.T.DROWNED, u.id, credit, u.hp)
		var dcard: StringName = battle._damage._resolve_card(credit, null)
		var hero_u: Unit = battle.unit(credit)
		if hero_u != null and hero_u.hero != null:
			de.source_hero = hero_u.id
			de.source_card = dcard
			if u.team == Unit.Team.MONSTERS:
				battle._damage._credit_damage(credit, dcard, u.hp, battle._resolved_indirect)
		u.hp = 0
		battle._damage._kill(u, credit)
		return
	battle._deal_damage(null, u, battle.rules.canal_damage, credit, false, &"canal")
	if u.alive and battle.board.unit_at(u.hex) == u:
		battle.board.place(u, battle.board.nearest_free(u, u.hex, true))

# --- Elements and statuses --------------------------------------------------

## Whistle: each of `owner`'s moving summons moves up to `n` hexes in `dir`,
## the farthest along first. One that runs into a unit or wall Bumps; the map
## edge and a canal tether stop it for free; water stops it.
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
			if battle._movement._edge_stop(v, nxt):
				break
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
			battle._movement._terrain_enter(v)
