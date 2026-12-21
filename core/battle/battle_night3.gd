class_name BattleNight3
extends RefCounted
## Night 3 fight rules: Witness tapes, Repossessor walks, Galley Press
## stillness, Auditor Indemnity and the Hold loss. Battle owns the state.

## A bound add farther than this from the Auditor breaks its tape.
const INDEMNITY_RANGE: int = 3
## Clerks the Auditor co-signs with.
const INDEMNITY_COUNT: int = 2
## How far the Auditor looks for clerks to co-sign. Same as the tape
## length, so a clerk pushed past the tape cannot be signed again at once.
const INDEMNITY_LOOK: int = 3

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


## After a monster is placed: stillness, and pairing with a free clerk.
func after_spawn(u: Unit) -> void:
	if u == null or u.enemy == null:
		return
	if u.enemy.immovable:
		u.push_immune = true
		u.move = 0
	if u.enemy.pairs:
		_try_pair(u)
	if u.enemy.indemnity:
		refresh_indemnity(u)


## Pair leftover clerks, drop broken tapes, and refresh Indemnity.
func on_bell() -> void:
	for m: Unit in battle.monsters():
		if m.enemy != null and m.enemy.pairs and m.partner_id < 0:
			_try_pair(m)
		if m.partner_id >= 0:
			var p: Unit = battle.unit(m.partner_id)
			if p == null or not p.alive:
				_unpair(m)
	for m: Unit in battle.monsters():
		if m.enemy != null and m.enemy.indemnity:
			refresh_indemnity(m)


## Hexes of a pair-line or wall-to-wall intent, or empty when this intent
## uses the ordinary shape.
func intent_hexes(it: Intent, owner: Unit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if it.data == null or owner == null:
		return out
	if it.data.pair_line:
		return tape_hexes(owner)
	if it.data.wall_to_wall:
		return wall_hexes(owner.hex, it.facing)
	return out


func uses_special_hexes(it: Intent) -> bool:
	return it.data != null and (it.data.pair_line or it.data.wall_to_wall)


## Hexes strictly between a clerk and its partner, when they share a line
## and stand at least 2 apart. Empty when the tape is broken.
func tape_hexes(owner: Unit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var partner: Unit = partner_of(owner)
	if partner == null or not owner.on_board() or not partner.on_board():
		return out
	var d: int = Board.line_direction(owner.hex, partner.hex)
	if d < 0:
		return out
	var dist: int = HexCoord.distance_v(owner.hex, partner.hex)
	if dist < 2:
		return out
	for k: int in range(1, dist):
		out.append(owner.hex + HexCoord.DIRECTIONS[d] * k)
	return out


func tape_intact(owner: Unit) -> bool:
	return not tape_hexes(owner).is_empty()


func partner_of(owner: Unit) -> Unit:
	if owner == null or owner.partner_id < 0:
		return null
	var p: Unit = battle.unit(owner.partner_id)
	if p == null or not p.alive or not p.on_board():
		return null
	return p


## Hexes from `from` along `facing` until the board ends. A building is
## included and stops the ray.
func wall_hexes(from: Vector2i, facing: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var h: Vector2i = from
	var dir: Vector2i = HexCoord.DIRECTIONS[posmod(facing, 6)]
	for _i: int in 24:
		h += dir
		if battle.board.cell(h) == Board.Cell.NONE:
			break
		out.append(h)
		if battle.board.is_building(h) or battle.board.blocks_line(h):
			break
	return out


## Rewrite a planned act for Night 3 monsters. `act` may be null.
func adjust_plan(m: Unit, act: Battle.ActPlan) -> Battle.ActPlan:
	if m == null or m.enemy == null or act == null:
		return act
	if m.enemy.pairs:
		act.routine_act = false
		return _plan_witness(m, act)
	if m.enemy.prefers_buildings and not battle.board.building_hexes().is_empty():
		act.routine_act = false
		return _plan_repossessor(m, act)
	return act


## True when a hit on `target` is paid by bound adds instead.
func indemnifies(target: Unit) -> bool:
	if target == null or target.enemy == null or not target.enemy.indemnity:
		return false
	return not bound_adds(target).is_empty()


func bound_adds(boss: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	if boss == null:
		return out
	for id: int in boss.indemnity_ids:
		var add: Unit = battle.unit(id)
		if add != null and add.alive and add.on_board():
			out.append(add)
	return out


## Pay `amount` across the bound adds. Returns the damage left for the boss
## (0 while any tape stands).
func pay_indemnity(source: Unit, boss: Unit, amount: int, credit: int, from_card: bool, cause: StringName) -> int:
	var adds: Array[Unit] = bound_adds(boss)
	if adds.is_empty() or amount <= 0:
		return amount
	var n: int = adds.size()
	var base: int = amount / n
	var rem: int = amount % n
	for i: int in n:
		var part: int = base + (1 if i < rem else 0)
		if part > 0 and adds[i].on_board():
			battle._damage._deal_damage(source, adds[i], part, credit, from_card, cause, true, Battle.AUTO_CARD, [], [], true)
	refresh_indemnity(boss)
	return 0


## Blot every monster the tape hit.
func after_intent(it: Intent, victims: Array[Unit]) -> void:
	if it.data == null or not it.data.pair_line:
		return
	var blot: StatusData = battle.rules.status(&"blotted")
	if blot == null:
		return
	for v: Unit in victims:
		if v.team == Unit.Team.MONSTERS and v.on_board():
			battle._apply_status(v, blot, 1, battle.unit(it.owner_id))


## Hold (core rules 10.1): fewer than half the building hexes still stand.
func hold_failed() -> bool:
	if battle.setup.encounter == null:
		return false
	if battle.setup.encounter.objective != EncounterData.Objective.HOLD:
		return false
	if battle.buildings_at_start <= 0:
		return false
	return battle.board.building_hexes().size() * 2 < battle.buildings_at_start


func refresh_indemnity(boss: Unit) -> void:
	if boss == null or not boss.alive:
		return
	var kept: Array[int] = []
	for id: int in boss.indemnity_ids:
		var add: Unit = battle.unit(id)
		if add == null or not add.alive or not add.on_board():
			continue
		if HexCoord.distance_v(add.hex, boss.hex) > INDEMNITY_RANGE:
			continue
		kept.append(id)
	boss.indemnity_ids = kept
	if boss.indemnity_ids.size() >= INDEMNITY_COUNT:
		return
	var clerks: Array[Unit] = []
	for m: Unit in battle.monsters():
		if m == boss or m.enemy == null or m.enemy.boss:
			continue
		if not m.alive or not m.on_board():
			continue
		if boss.indemnity_ids.has(m.id):
			continue
		if HexCoord.distance_v(m.hex, boss.hex) > INDEMNITY_LOOK:
			continue
		clerks.append(m)
	clerks.sort_custom(_nearer_to.bind(boss))
	for add: Unit in clerks:
		if boss.indemnity_ids.size() >= INDEMNITY_COUNT:
			break
		boss.indemnity_ids.append(add.id)


func _nearer_to(a: Unit, b: Unit, boss: Unit) -> bool:
	var da: int = HexCoord.distance_v(a.hex, boss.hex)
	var db: int = HexCoord.distance_v(b.hex, boss.hex)
	if da != db:
		return da < db
	return a.id < b.id


func _try_pair(u: Unit) -> void:
	if u.partner_id >= 0:
		return
	var best: Unit = null
	var best_d: int = 1000000
	for m: Unit in battle.monsters():
		if m == u or m.enemy == null or m.enemy.id != u.enemy.id:
			continue
		if m.partner_id >= 0 or not m.alive:
			continue
		var d: int = HexCoord.distance_v(u.hex, m.hex)
		if d < best_d or (d == best_d and (best == null or m.id < best.id)):
			best_d = d
			best = m
	if best == null:
		return
	u.partner_id = best.id
	best.partner_id = u.id


func _unpair(u: Unit) -> void:
	var p: Unit = battle.unit(u.partner_id) if u.partner_id >= 0 else null
	u.partner_id = -1
	if p != null and p.partner_id == u.id:
		p.partner_id = -1


func _plan_witness(m: Unit, act: Battle.ActPlan) -> Battle.ActPlan:
	var partner: Unit = partner_of(m)
	act.move_to = m.hex
	act.moves = false
	if partner != null:
		act.move_to = _step_keeping_tape(m, partner)
		act.moves = act.move_to != m.hex
	else:
		# The tape is gone. A lone clerk pokes, and has to walk into range
		# to do it. Standing still leaves a hero who can only swap out of reach.
		var hero: Unit = _nearest_hero(m)
		if hero != null and m.move > 0:
			act.move_to = _step_toward(m, hero.hex, m.move)
			act.moves = act.move_to != m.hex
	if partner != null and tape_intact_after(m, partner, act.move_to):
		if m.id > partner.id:
			act.declare = false
			return act
		var tape: IntentData = _pair_intent(m)
		if tape != null:
			act.declare = true
			act.data = tape
			act.facing = HexCoord.direction_between(act.move_to, partner.hex)
			act.snap = false
			return act
	var poke: IntentData = m.enemy.alternate_intent if m.enemy.alternate_intent != null else m.enemy.intent
	if poke != null and poke.pair_line:
		poke = m.enemy.alternate_intent
	if poke != null:
		act.declare = true
		act.data = poke
	return act


## Stay on the tape when it already holds. Otherwise step toward a hex
## that shares a line with the partner and keeps at least 2 hexes between.
func _step_keeping_tape(m: Unit, partner: Unit) -> Vector2i:
	if tape_intact_after(m, partner, m.hex) or m.move <= 0:
		return m.hex
	var reach: Dictionary[Vector2i, int] = battle.board.reachable(m, m.move, true)
	var best: Vector2i = m.hex
	var best_d: int = 1000000
	for h: Vector2i in reach:
		if not tape_intact_after(m, partner, h):
			continue
		var d: int = HexCoord.distance_v(h, partner.hex)
		if d < best_d or (d == best_d and reach[h] < reach.get(best, 1000000)):
			best_d = d
			best = h
	if best != m.hex:
		return best
	return _step_toward(m, partner.hex, m.move)


func tape_intact_after(owner: Unit, partner: Unit, dest: Vector2i) -> bool:
	if partner == null or not partner.on_board():
		return false
	var d: int = Board.line_direction(dest, partner.hex)
	if d < 0:
		return false
	return HexCoord.distance_v(dest, partner.hex) >= 2


func _plan_repossessor(m: Unit, act: Battle.ActPlan) -> Battle.ActPlan:
	var goal: Vector2i = _nearest_building(m.hex)
	if battle.board.cell(goal) != Board.Cell.BUILDING:
		return act
	var stand: Vector2i = _stand_beside(m, goal)
	act.moves = m.move > 0
	act.move_to = _step_toward(m, stand, m.move)
	var face: int = Board.line_direction(act.move_to, goal)
	if face < 0:
		face = HexCoord.direction_between(act.move_to, goal)
	var data: IntentData = battle._spawning._active_intent(m)
	if data != null:
		act.declare = true
		act.data = data
		act.facing = face
		act.snap = false
	return act


func _pair_intent(m: Unit) -> IntentData:
	if m.enemy.intent != null and m.enemy.intent.pair_line:
		return m.enemy.intent
	if m.enemy.alternate_intent != null and m.enemy.alternate_intent.pair_line:
		return m.enemy.alternate_intent
	for data: IntentData in m.enemy.listed_intents():
		if data.pair_line:
			return data
	return null


func _nearest_hero(m: Unit) -> Unit:
	var best: Unit = null
	var best_d: int = 1000000
	for h: Unit in battle.heroes():
		if h.hero == null or h.hero.downed or not h.alive or not h.on_board():
			continue
		var d: int = HexCoord.distance_v(m.hex, h.hex)
		if d < best_d or (d == best_d and (best == null or h.id < best.id)):
			best_d = d
			best = h
	return best


func _nearest_building(from: Vector2i) -> Vector2i:
	var best: Vector2i = from
	var best_d: int = 1000000
	for h: Vector2i in battle.board.building_hexes():
		var d: int = HexCoord.distance_v(from, h)
		if d < best_d:
			best_d = d
			best = h
	return best


func _stand_beside(m: Unit, building: Vector2i) -> Vector2i:
	var best: Vector2i = m.hex
	var best_d: int = 1000000
	for d: Vector2i in HexCoord.DIRECTIONS:
		var h: Vector2i = building + d
		if battle.board.cell(h) == Board.Cell.NONE or battle.board.is_solid(h):
			continue
		var dist: int = HexCoord.distance_v(m.hex, h)
		if dist < best_d:
			best_d = dist
			best = h
	return best


func _step_toward(m: Unit, goal: Vector2i, steps: int) -> Vector2i:
	if steps <= 0 or m.hex == goal:
		return m.hex
	var reach: Dictionary[Vector2i, int] = battle.board.reachable(m, steps, true)
	var best: Vector2i = m.hex
	var best_d: int = HexCoord.distance_v(m.hex, goal)
	for h: Vector2i in reach:
		var d: int = HexCoord.distance_v(h, goal)
		if d < best_d or (d == best_d and reach[h] < reach.get(best, 1000000)):
			best_d = d
			best = h
	return best
