class_name RoutineRunner
extends RefCounted
## Picks and plays monster routines (core rules 6.6). A routine step is an
## ordinary intent: BattleIntents still declares it, and it still resolves on
## its speed. Timing uses RulesData bell counts and routine_tell_seconds,
## never a written-in second count.

var intents: BattleIntents
var battle: Battle


func _init(p_intents: BattleIntents) -> void:
	intents = p_intents
	battle = p_intents.battle


func has_routines(m: Unit) -> bool:
	return not _list(m).is_empty()


## The move and declaration for this Bell. Does not change the monster or the RNG
## beyond the one weighted roll, which the caller restores when previewing.
func plan(m: Unit, act_bell: int, targets: Array[Unit], riposte_due: bool) -> Battle.ActPlan:
	if m.routine == null and riposte_due and _after_snap(m):
		return _close_and_riposte(m, targets)
	if m.routine != null:
		if m.routine_step >= m.routine.steps.size():
			_end(m, "finished")
		else:
			return _plan_continue(m, act_bell, targets, riposte_due)
	var chosen: RoutineData = _choose(m, act_bell, targets)
	var act: Battle.ActPlan = _plan_step(m, chosen, 0, targets, false, act_bell)
	act.routine_starting = true
	if act.routine_miss and _unreached(m, chosen.steps[0]):
		return _close_and_riposte(m, targets)
	return act


## First routine of a phase, from the hex the boss already occupies.
## Returns the intent id that was declared, or empty when nothing was.
func begin_opening(m: Unit, phase: BossPhaseData) -> StringName:
	if phase.routines.is_empty():
		return &""
	var targets: Array[Unit] = _active_heroes()
	var routine: RoutineData = phase.routines[0]
	var act: Battle.ActPlan = _plan_step(m, routine, 0, targets, true, battle.bell_index)
	act.routine_starting = true
	act.routine_opening = true
	act.moves = false
	act.move_to = m.hex
	act.through_butter = false
	execute(m, act)
	if act.declare and act.data != null:
		return act.data.id
	return &""


func execute(m: Unit, act: Battle.ActPlan) -> void:
	var from_hex: Vector2i = m.hex
	var tracking: bool = m.routine != null or act.routine_starting
	_execute(m, act)
	_note_retreat(m, from_hex, tracking)


func _execute(m: Unit, act: Battle.ActPlan) -> void:
	if act.routine_hold:
		m.facing = act.facing
		battle._raise_riposte(m, battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE))
		return
	var wait_limit: int = battle._spawning.attention_wait_limit(m)
	if act.routine_wait and wait_limit <= 0:
		if act.routine_starting:
			_assign(m, act)
		_end(m, "waited")
		return
	if act.routine_starting:
		_assign(m, act)
	if act.routine_wait or act.routine_delay:
		if act.moves and m.on_board():
			intents._monster_move(m, act.move_to, act.through_butter)
		if act.routine_wait:
			m.routine_waits += 1
			if m.routine_waits >= wait_limit:
				_end(m, "waited")
		return
	if act.moves and m.on_board():
		intents._monster_move(m, act.move_to, act.through_butter)
	if not m.on_board():
		return
	if act.riposte:
		m.facing = act.facing
		battle._raise_riposte(m, battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE))
		_advance(m)
		return
	if not act.declare or act.data == null or m.routine == null:
		return
	if act.snap or act.data.speed == IntentData.Speed.SNAP:
		m.last_snap_bell = battle.bell_index
	battle._declare(m, act.data, act.facing, act.marked, act.snap)
	var it: Intent = battle.intents[battle.intents.size() - 1]
	if act.routine_opening and (battle.bell_index < 0 or battle.tick != battle.last_bell_tick):
		it.due_bell += 1
	if m.routine != null and act.routine_index >= 0 and act.routine_index < m.routine.steps.size():
		_apply_toll_warning(it, m.routine.steps[act.routine_index])
	_tag(m, it, act)
	_on_declare(m, it, act)


## The step's intent resolved. Leap lands after the hit, then the next step
## becomes current so this Bell's monster action can declare it.
func on_resolved(m: Unit, it: Intent) -> void:
	if m.routine == null or it.uid != m.routine_intent_uid:
		return
	if not it.data.leap:
		m.routine_facing = it.facing
	_advance(m)


func land(m: Unit, it: Intent) -> void:
	var from: Vector2i = m.hex
	var dest: Vector2i = _landing_hex(m, it.leap_hex)
	if dest == from:
		return
	battle.board.place(m, dest)
	var moved: BattleEvent = battle._emit(battle.T.MOVED, m.id, -1, HexCoord.distance_v(from, dest))
	moved.hex = dest
	var dir: int = HexCoord.direction_between(from, m.hex)
	if m.routine != null and it.uid == m.routine_intent_uid:
		m.routine_facing = dir
	if battle.board.butter.has(m.hex):
		battle._movement._enter_butter(m, dir, -1)
	else:
		battle._movement._terrain_enter(m)


func break_routine(m: Unit, reason: String) -> void:
	if m == null or m.routine == null:
		return
	_end(m, reason)


func _plan_continue(m: Unit, act_bell: int, targets: Array[Unit], riposte_due: bool) -> Battle.ActPlan:
	var step: RoutineStepData = m.routine.steps[m.routine_step]
	if riposte_due and step.kind != RoutineStepData.Kind.GUARD:
		var hold: Battle.ActPlan = Battle.ActPlan.new()
		hold.routine_act = true
		hold.routine_hold = true
		hold.riposte = true
		hold.facing = m.facing
		return hold
	return _plan_step(m, m.routine, m.routine_step, targets, false, act_bell)


func _plan_step(m: Unit, routine: RoutineData, index: int, targets: Array[Unit], opening: bool, act_bell: int) -> Battle.ActPlan:
	var step: RoutineStepData = routine.steps[index]
	var act: Battle.ActPlan = Battle.ActPlan.new()
	act.routine_act = true
	act.routine_data = routine
	act.routine_index = index
	act.routine_replay = step.replay_tell
	act.move_to = m.hex
	act.facing = m.routine_facing if step.same_facing else m.facing
	if step.kind == RoutineStepData.Kind.GUARD:
		act.riposte = true
		return act
	var data: IntentData = step.intent
	if data == null:
		act.routine_wait = true
		return act
	if data.speed == IntentData.Speed.SNAP and act_bell - m.last_snap_bell < battle.rules.snap_every_bells:
		act.routine_delay = true
		act.moves = not step.rooted and not opening
		if act.moves:
			_fill_move(m, act, targets, step)
		return act
	if data.offsets.is_empty() or step.kind == RoutineStepData.Kind.QUIET:
		_plan_quiet(m, act, step, data, targets, opening)
		return act
	var avoid: Array[Unit] = _capped(targets)
	if data.anchor == IntentData.Anchor.MARKED and opening and data.dread and data.centre_on_hero:
		if _plan_highest_hp(m, act, step, data, targets, avoid):
			return act
		if step.fallback_intent != null:
			data = step.fallback_intent
		else:
			_as_wait(m, act, step, targets, opening)
			return act
	if data.anchor == IntentData.Anchor.AIMED:
		_plan_aimed(m, act, step, data, targets, avoid, opening)
	else:
		_plan_marked(m, act, step, data, targets, avoid, opening)
	if act.routine_wait and data.dread and step.fallback_intent != null and data == step.intent:
		var fallback: IntentData = step.fallback_intent
		act.routine_wait = false
		act.routine_miss = false
		act.marked.clear()
		if fallback.anchor == IntentData.Anchor.AIMED:
			_plan_aimed(m, act, step, fallback, targets, avoid, opening)
		else:
			_plan_marked(m, act, step, fallback, targets, avoid, opening)
	return act


func _plan_quiet(m: Unit, act: Battle.ActPlan, step: RoutineStepData, data: IntentData, targets: Array[Unit], opening: bool) -> void:
	act.declare = true
	act.data = data
	act.facing = m.facing
	if step.rooted or opening:
		return
	_fill_move(m, act, targets, step)
	act.moves = true


func _plan_aimed(m: Unit, act: Battle.ActPlan, step: RoutineStepData, data: IntentData, targets: Array[Unit], avoid: Array[Unit], opening: bool) -> void:
	var reach: Dictionary[Vector2i, int] = _step_reach(m, step, targets, opening)
	act.through_butter = _step_butter(m, step, targets, opening)
	var forced: int = m.routine_facing if step.same_facing and not must_close(m) else -1
	var pool: Array[Unit] = _target_pool(m, step, targets)
	if step.same_target and pool.is_empty():
		_as_wait(m, act, step, targets, opening)
		return
	var best: Array = _aim(m, data, reach, pool, avoid, forced)
	if best.is_empty() and not avoid.is_empty():
		var open: Array = _aim(m, data, reach, pool, [] as Array[Unit], forced)
		if not open.is_empty():
			_as_wait(m, act, step, targets, opening)
			return
	act.data = data
	act.snap = data.speed == IntentData.Speed.SNAP
	act.declare = true
	if best.is_empty():
		act.routine_miss = true
		act.facing = forced if forced >= 0 else _face_toward(act.move_to if act.moves else m.hex, targets)
		act.moves = not step.rooted and not opening and not step.same_facing
		if step.same_facing and not step.rooted and not opening:
			act.moves = true
			act.move_to = _forward_hex(m, reach, forced, data, pool)
		elif act.moves:
			_fill_move(m, act, targets, step)
		return
	act.move_to = best[0]
	act.facing = best[1]
	act.routine_target = best[2]
	act.moves = act.move_to != m.hex or not step.rooted
	if step.rooted or opening:
		act.moves = false
		act.move_to = m.hex
	act.strike_facings = intents._extra_swings(act.move_to, data, act.facing, pool)


func _plan_marked(m: Unit, act: Battle.ActPlan, step: RoutineStepData, data: IntentData, targets: Array[Unit], avoid: Array[Unit], opening: bool) -> void:
	act.data = data
	act.snap = data.speed == IntentData.Speed.SNAP
	if step.same_hexes and m.routine_has_centre:
		_plan_same_hexes(m, act, step, data, targets, avoid, opening)
		return
	var reach: Dictionary[Vector2i, int] = _step_reach(m, step, targets, opening)
	act.through_butter = _step_butter(m, step, targets, opening)
	var pool: Array[Unit] = _target_pool(m, step, targets)
	if step.same_target and pool.is_empty():
		_as_wait(m, act, step, targets, opening)
		return
	var placed: Array = intents._marked_plan(m, data, reach, pool, avoid)
	if placed.is_empty() and not avoid.is_empty():
		var open: Array = intents._marked_plan(m, data, reach, pool)
		if not open.is_empty():
			_as_wait(m, act, step, targets, opening)
			return
	if placed.is_empty() and data.marked_range == 0 and not data.centre_on_hero:
		placed = [m.hex, m.hex]
	if placed.is_empty():
		act.routine_miss = true
		act.declare = not data.dread
		act.moves = not step.rooted and not opening
		if act.moves:
			_fill_move(m, act, targets, step)
		if data.dread:
			act.routine_wait = true
			act.declare = false
		return
	_fill_marked(act, data, placed[0], placed[1], step, opening)


func _plan_same_hexes(m: Unit, act: Battle.ActPlan, step: RoutineStepData, data: IntentData, targets: Array[Unit], avoid: Array[Unit], opening: bool) -> void:
	var centre: Vector2i = m.routine_centre
	var hexes: Array[Vector2i] = []
	for o: Vector2i in battle._spawning.scaled_offsets(data):
		hexes.append(centre + o)
	if _covers(hexes, avoid):
		_as_wait(m, act, step, targets, opening)
		return
	act.declare = true
	act.routine_has_centre = true
	act.routine_centre = centre
	act.marked = hexes
	act.moves = not step.rooted and not opening
	if act.moves:
		_fill_move(m, act, targets, step)


func _plan_highest_hp(m: Unit, act: Battle.ActPlan, step: RoutineStepData, data: IntentData, targets: Array[Unit], avoid: Array[Unit]) -> bool:
	var best: Unit = null
	for u: Unit in targets:
		if avoid.has(u) or not battle.dread_on(u).is_empty():
			continue
		if best == null or u.hp > best.hp:
			best = u
	if best == null:
		return false
	var centre: Vector2i = battle._spawning._clamp_marked(m.hex, best.hex, data.marked_range)
	_fill_marked(act, data, m.hex, centre, step, true)
	act.routine_target = best.id
	act.moves = false
	act.move_to = m.hex
	return true


func _fill_marked(act: Battle.ActPlan, data: IntentData, stand: Vector2i, centre: Vector2i, step: RoutineStepData, opening: bool) -> void:
	act.declare = true
	act.data = data
	act.routine_has_centre = true
	act.routine_centre = centre
	act.marked.clear()
	for o: Vector2i in battle._spawning.scaled_offsets(data):
		act.marked.append(centre + o)
	if step.rooted or opening:
		act.moves = false
		act.move_to = act.move_to
	else:
		act.moves = true
		act.move_to = stand


func _as_wait(m: Unit, act: Battle.ActPlan, step: RoutineStepData, targets: Array[Unit], opening: bool) -> void:
	act.routine_wait = true
	act.declare = false
	act.riposte = false
	act.marked.clear()
	act.moves = not step.rooted and not opening
	if act.moves:
		_fill_move(m, act, targets, step)


func _fill_move(m: Unit, act: Battle.ActPlan, targets: Array[Unit], step: RoutineStepData) -> void:
	if targets.is_empty() or step.rooted:
		act.move_to = m.hex
		act.moves = false
		return
	var reach: Dictionary[Vector2i, int] = _step_reach(m, step, targets, false)
	act.through_butter = _step_butter(m, step, targets, false)
	act.move_to = intents._toward(reach, targets)
	act.moves = true


func _assign(m: Unit, act: Battle.ActPlan) -> void:
	m.routine = act.routine_data
	m.routine_step = act.routine_index
	m.routine_waits = 0
	m.routine_target_id = -1
	m.routine_has_centre = false
	m.routine_intent_uid = -1
	m.routine_facing = m.facing
	if _fixed(m):
		var list: Array[RoutineData] = _list(m)
		var idx: int = list.find(act.routine_data)
		if idx >= 0:
			m.routine_order = (idx + 1) % list.size()


func _tag(m: Unit, it: Intent, act: Battle.ActPlan) -> void:
	it.routine_id = m.routine.id
	it.routine_step = act.routine_index + 1
	it.routine_steps = m.routine.steps.size()
	if act.routine_has_centre:
		it.leap_hex = act.routine_centre
		m.routine_centre = act.routine_centre
		m.routine_has_centre = true
	m.routine_intent_uid = it.uid


func _on_declare(m: Unit, it: Intent, act: Battle.ActPlan) -> void:
	m.routine_waits = 0
	if m.routine_target_id < 0 and act.routine_target >= 0:
		m.routine_target_id = act.routine_target
	elif m.routine_target_id < 0:
		var named: int = _hero_in(it)
		if named >= 0:
			m.routine_target_id = named
	var step: RoutineStepData = m.routine.steps[act.routine_index]
	if act.routine_index == 0 or step.replay_tell:
		_tell(m)
	if it.data.self_status != &"":
		_effect(EffectData.Kind.APPLY_STATUS, it.data.self_status_stacks, it.data.self_status, m, m)
	if it.data.ward_allies > 0:
		for other: Unit in battle.monsters():
			if other == m or not other.alive:
				continue
			if HexCoord.distance_v(m.hex, other.hex) <= it.data.ward_radius:
				_effect(EffectData.Kind.WARD, it.data.ward_allies, &"", m, other)


func _tell(m: Unit) -> void:
	var ticks: int = battle.rules.seconds_to_ticks(battle.rules.routine_tell_seconds)
	var caption: String = m.routine.display_name
	if not m.routine.tell_caption.is_empty():
		caption = "%s — %s" % [m.routine.display_name, m.routine.tell_caption]
	battle._emit(battle.T.ROUTINE_TELL, m.id, -1, ticks, m.routine.id, caption)


func _advance(m: Unit) -> void:
	if m.routine == null:
		return
	m.routine_waits = 0
	m.routine_step += 1
	m.routine_intent_uid = -1
	if m.routine_step >= m.routine.steps.size():
		_end(m, "finished")


func _end(m: Unit, reason: String) -> void:
	var id: StringName = m.routine.id if m.routine != null else &""
	if m.routine != null:
		m.last_routine_id = m.routine.id
	m.routine = null
	m.routine_step = 0
	m.routine_waits = 0
	m.routine_intent_uid = -1
	m.routine_target_id = -1
	m.routine_has_centre = false
	if id != &"":
		battle._emit(battle.T.ROUTINE_ENDED, m.id, -1, 0, id, reason)


func _choose(m: Unit, act_bell: int, targets: Array[Unit]) -> RoutineData:
	var list: Array[RoutineData] = _list(m)
	if _fixed(m):
		return list[m.routine_order % list.size()]
	var eligible: Array[RoutineData] = []
	for routine: RoutineData in list:
		if routine.weight > 0 and _matches(m, routine, act_bell, targets):
			eligible.append(routine)
	if eligible.size() > 1 and m.last_routine_id != &"":
		var kept: Array[RoutineData] = []
		for routine: RoutineData in eligible:
			if not routine.no_repeat or routine.id != m.last_routine_id:
				kept.append(routine)
		if not kept.is_empty():
			eligible = kept
	if eligible.is_empty():
		return list[0]
	var total: int = 0
	for routine: RoutineData in eligible:
		total += routine.weight
	var roll: int = battle.rng.range_int(1, total)
	var acc: int = 0
	for routine: RoutineData in eligible:
		acc += routine.weight
		if roll <= acc:
			return routine
	return eligible[0]


func _matches(m: Unit, routine: RoutineData, act_bell: int, targets: Array[Unit]) -> bool:
	var nearest: int = _nearest_dist(m.hex, targets)
	if routine.hero_within >= 0 and nearest > routine.hero_within:
		return false
	if routine.no_hero_within >= 0 and nearest <= routine.no_hero_within:
		return false
	if routine.heroes_within >= 0 and _count_within(m.hex, targets, routine.heroes_within) < routine.heroes_at_least:
		return false
	if routine.dread_free_within >= 0 and _dread_free_within(m.hex, targets, routine.dread_free_within) < 1:
		return false
	if routine.hp_below_percent > 0 and m.hp * 100 >= routine.hp_below_percent * m.max_hp:
		return false
	if routine.hp_at_least_percent > 0 and m.hp * 100 < routine.hp_at_least_percent * m.max_hp:
		return false
	if routine.allies_within >= 0 and _allies_within(m, routine.allies_within) < routine.allies_at_least:
		return false
	if routine.self_status != &"" and m.stacks(routine.self_status) < routine.self_status_at_least:
		return false
	if routine.units_in_area_at_least > 0 and _units_in_area(m, routine, targets) < routine.units_in_area_at_least:
		return false
	if routine.needs_snap and not _snap_in_time(m, routine, act_bell):
		return false
	return true


func _snap_in_time(m: Unit, routine: RoutineData, act_bell: int) -> bool:
	var bell: int = act_bell
	for step: RoutineStepData in routine.steps:
		var data: IntentData = step.intent
		var snap: bool = step.kind == RoutineStepData.Kind.ATTACK and data != null and data.speed == IntentData.Speed.SNAP
		if snap:
			return bell - m.last_snap_bell >= battle.rules.snap_every_bells
		if step.kind == RoutineStepData.Kind.GUARD or (data != null and data.speed == IntentData.Speed.SNAP):
			bell += 1
		elif data != null and data.speed == IntentData.Speed.SLOW:
			bell += battle.rules.slow_delay_bells
		else:
			bell += battle.rules.standard_delay_bells
	return true


func _units_in_area(m: Unit, routine: RoutineData, targets: Array[Unit]) -> int:
	var area: RoutineStepData = _first_area(routine)
	if area == null:
		return 0
	var stand: Vector2i = _stand_hex(m, routine, targets)
	var face: int = 0
	if not targets.is_empty():
		face = HexCoord.direction_between(stand, intents._nearest(stand, targets).hex)
	var origin: Vector2i = stand
	if area.intent.anchor == IntentData.Anchor.MARKED:
		origin = stand
		if area.intent.centre_on_hero and not targets.is_empty():
			origin = intents._nearest(stand, targets).hex
	var n: int = 0
	var area_offsets: Array[Vector2i] = battle._spawning.scaled_offsets(area.intent) if area.intent.anchor == IntentData.Anchor.MARKED else area.intent.offsets
	for o: Vector2i in area_offsets:
		var hex: Vector2i = origin + o if area.intent.anchor == IntentData.Anchor.MARKED else stand + HexCoord.rotate_v(o, face)
		var v: Unit = battle.board.unit_at(hex)
		if v != null and v != m and v.on_board():
			n += 1
	return n


func _stand_hex(m: Unit, routine: RoutineData, targets: Array[Unit]) -> Vector2i:
	var step: RoutineStepData = routine.steps[0]
	if step.rooted or step.kind == RoutineStepData.Kind.GUARD or step.intent == null or step.intent.offsets.is_empty() or step.kind == RoutineStepData.Kind.QUIET:
		if step.rooted or step.kind == RoutineStepData.Kind.GUARD or targets.is_empty():
			return m.hex
		return intents._toward(_move_reach(m, targets).hexes, targets)
	var reach: Dictionary[Vector2i, int] = _move_reach(m, targets).hexes
	if step.intent.anchor == IntentData.Anchor.AIMED:
		var aim: Array = _aim(m, step.intent, reach, targets, [] as Array[Unit], -1)
		if aim.is_empty():
			return intents._toward(reach, targets)
		return aim[0]
	var placed: Array = intents._marked_plan(m, step.intent, reach, targets)
	if placed.is_empty():
		return m.hex
	return placed[0]


func _first_area(routine: RoutineData) -> RoutineStepData:
	for step: RoutineStepData in routine.steps:
		if step.intent != null and not step.intent.offsets.is_empty():
			return step
	return null


func _list(m: Unit) -> Array[RoutineData]:
	var phase: BossPhaseData = battle._spawning._phase(m)
	if phase != null and not phase.routines.is_empty():
		return phase.routines
	if m.enemy != null:
		return m.enemy.routines
	var empty: Array[RoutineData] = []
	return empty


func _fixed(m: Unit) -> bool:
	var phase: BossPhaseData = battle._spawning._phase(m)
	return phase != null and not phase.routines.is_empty()


func _after_snap(m: Unit) -> bool:
	var g: GuardData = battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE)
	return g != null and g.when == GuardData.When.AFTER_SNAP


func _unreached(m: Unit, step: RoutineStepData) -> bool:
	if step.kind != RoutineStepData.Kind.ATTACK or step.intent == null or step.intent.offsets.is_empty():
		return false
	if step.intent.anchor != IntentData.Anchor.AIMED:
		return false
	var g: GuardData = battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE)
	return g != null and g.when == GuardData.When.NO_HERO_IN_REACH


func _close_and_riposte(m: Unit, targets: Array[Unit]) -> Battle.ActPlan:
	var act: Battle.ActPlan = Battle.ActPlan.new()
	act.riposte = true
	act.moves = true
	if targets.is_empty():
		act.move_to = m.hex
		act.facing = m.facing
		return act
	var reach: Reach = _move_reach(m, targets)
	act.through_butter = reach.butter
	act.move_to = intents._toward(reach.hexes, targets)
	act.facing = HexCoord.direction_between(act.move_to, intents._nearest(act.move_to, targets).hex)
	return act


func _step_reach(m: Unit, step: RoutineStepData, targets: Array[Unit], opening: bool) -> Dictionary[Vector2i, int]:
	if step.rooted or opening:
		return _stay(m)
	var reach: Reach = _move_reach(m, targets)
	if step.same_facing and not must_close(m):
		return _along(m, m.routine_facing, reach).hexes
	return reach.hexes


func _step_butter(m: Unit, step: RoutineStepData, targets: Array[Unit], opening: bool) -> bool:
	if step.rooted or opening or step.same_facing:
		return false
	return _move_reach(m, targets).butter


func _stay(m: Unit) -> Dictionary[Vector2i, int]:
	var stay: Dictionary[Vector2i, int] = {}
	stay[m.hex] = 0
	return stay


func _move_reach(m: Unit, targets: Array[Unit]) -> Reach:
	var out: Reach = Reach.new()
	var steps: int = 0 if intents._blocks_own_move(m) else m.move
	out.hexes = battle.board.reachable(m, steps, true)
	if not battle.board.butter.is_empty() and steps > 0 and not targets.is_empty():
		var now_d: int = _nearest_dist(m.hex, targets)
		var safe_hex: Vector2i = intents._toward(out.hexes, targets)
		if _nearest_dist(safe_hex, targets) >= now_d:
			var full: Dictionary[Vector2i, int] = battle.board.reachable(m, steps)
			var bold_hex: Vector2i = intents._toward(full, targets)
			if _nearest_dist(bold_hex, targets) < now_d:
				out.hexes = full
				out.butter = true
	out.hexes = limit_hexes(m, out.hexes, targets)
	return out


## Closest hexes when the monster is at or below close_hp_percent, and no
## hex farther from the nearest hero when the previous routine step retreated.
func limit_hexes(m: Unit, hexes: Dictionary[Vector2i, int], targets: Array[Unit]) -> Dictionary[Vector2i, int]:
	if targets.is_empty() or hexes.is_empty():
		return hexes
	var limited: Dictionary[Vector2i, int] = hexes
	if must_close(m):
		limited = _closest_hexes(limited, targets)
	if m.retreated_last_step:
		limited = _no_farther(m.hex, limited, targets)
	if limited.is_empty():
		var stay: Dictionary[Vector2i, int] = {}
		stay[m.hex] = 0
		return stay
	return limited


func must_close(m: Unit) -> bool:
	return m.max_hp > 0 and m.hp * 100 <= battle.rules.close_hp_percent * m.max_hp


func _closest_hexes(hexes: Dictionary[Vector2i, int], targets: Array[Unit]) -> Dictionary[Vector2i, int]:
	var best: int = 1000000
	for h: Vector2i in hexes:
		best = mini(best, _nearest_dist(h, targets))
	var out: Dictionary[Vector2i, int] = {}
	for h: Vector2i in hexes:
		if _nearest_dist(h, targets) == best:
			out[h] = hexes[h]
	return out


func _no_farther(from: Vector2i, hexes: Dictionary[Vector2i, int], targets: Array[Unit]) -> Dictionary[Vector2i, int]:
	var now: int = _nearest_dist(from, targets)
	var out: Dictionary[Vector2i, int] = {}
	for h: Vector2i in hexes:
		if _nearest_dist(h, targets) <= now:
			out[h] = hexes[h]
	return out


func _note_retreat(m: Unit, from_hex: Vector2i, tracking: bool) -> void:
	if not tracking:
		return
	var targets: Array[Unit] = _active_heroes()
	if targets.is_empty() or not m.on_board():
		m.retreated_last_step = false
		return
	m.retreated_last_step = _nearest_dist(m.hex, targets) > _nearest_dist(from_hex, targets)


func _along(m: Unit, face: int, reach: Reach) -> Reach:
	var out: Reach = Reach.new()
	out.hexes[m.hex] = 0
	var dir: Vector2i = HexCoord.DIRECTIONS[posmod(face, 6)]
	for h: Vector2i in reach.hexes:
		if h == m.hex:
			continue
		var dist: int = HexCoord.distance_v(m.hex, h)
		if m.hex + dir * dist == h:
			out.hexes[h] = reach.hexes[h]
	return out


func _aim(m: Unit, data: IntentData, reach: Dictionary[Vector2i, int], targets: Array[Unit], avoid: Array[Unit], forced_face: int) -> Array:
	var best_hex: Vector2i = m.hex
	var best_face: int = -1
	var best_id: int = -1
	var best_hp: int = 1000000
	var best_steps: int = 1000000
	for dest: Vector2i in reach:
		var steps: int = reach[dest]
		for f: int in 6:
			if forced_face >= 0 and f != posmod(forced_face, 6):
				continue
			var raw: Array[Vector2i] = []
			for o: Vector2i in data.offsets:
				raw.append(dest + HexCoord.rotate_v(o, f))
			var blocked: bool = false
			var hit: Unit = null
			for h: Vector2i in intents._aimed_hexes(dest, raw):
				var v: Unit = battle.board.unit_at(h)
				if v != null and avoid.has(v):
					blocked = true
					break
				if v != null and v != m and targets.has(v) and (hit == null or v.hp < hit.hp):
					hit = v
			if blocked or hit == null:
				continue
			if hit.hp < best_hp or (hit.hp == best_hp and steps < best_steps):
				best_hp = hit.hp
				best_steps = steps
				best_hex = dest
				best_face = f
				best_id = hit.id
	if best_face < 0:
		return []
	return [best_hex, best_face, best_id]


func _forward_hex(m: Unit, reach: Dictionary[Vector2i, int], face: int, data: IntentData, targets: Array[Unit]) -> Vector2i:
	var best: Array = _aim(m, data, reach, targets, [] as Array[Unit], face)
	if best.is_empty():
		return m.hex
	return best[0]


func _target_pool(m: Unit, step: RoutineStepData, targets: Array[Unit]) -> Array[Unit]:
	if not step.same_target:
		return targets
	var one: Unit = _same_target(m, targets)
	var pool: Array[Unit] = []
	if one != null:
		pool.append(one)
	return pool


func _same_target(m: Unit, targets: Array[Unit]) -> Unit:
	if m.routine_target_id >= 0:
		var u: Unit = battle.unit(m.routine_target_id)
		if u != null and u.active():
			return u
	if targets.is_empty():
		return null
	return intents._nearest(m.hex, targets)


func _capped(targets: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	var live_lim: int = battle.rules.attention_live
	var new_lim: int = battle.rules.attention_new_per_bell
	for u: Unit in targets:
		var live: int = 0
		var fresh: int = 0
		for it: Intent in battle.intents:
			if not battle.hostile(it) or not battle.intent_hexes(it).has(u.hex):
				continue
			live += 1
			if it.declared_bell == battle.bell_index:
				fresh += 1
		if live >= live_lim or fresh >= new_lim:
			out.append(u)
	return out


func _covers(hexes: Array[Vector2i], avoid: Array[Unit]) -> bool:
	for h: Vector2i in hexes:
		var v: Unit = battle.board.unit_at(h)
		if v != null and avoid.has(v):
			return true
	return false


func _hero_in(it: Intent) -> int:
	var owner: Unit = battle.unit(it.owner_id)
	var from: Vector2i = owner.hex if owner != null else Vector2i.ZERO
	var best: Unit = null
	for h: Vector2i in it.hexes(from):
		var v: Unit = battle.board.unit_at(h)
		if v != null and v.is_hero() and v.active() and (best == null or v.hp < best.hp):
			best = v
	if it.data.centre_on_hero and owner != null and owner.routine_has_centre:
		var on_centre: Unit = battle.board.unit_at(owner.routine_centre)
		if on_centre != null and on_centre.is_hero() and on_centre.active():
			return on_centre.id
	return best.id if best != null else -1


func _landing_hex(m: Unit, centre: Vector2i) -> Vector2i:
	if battle.board.is_free(m, centre):
		return centre
	for i: int in 6:
		var h: Vector2i = centre + HexCoord.DIRECTIONS[i]
		if battle.board.is_free(m, h):
			return h
	return m.hex


func _active_heroes() -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in battle.heroes():
		if u.active():
			out.append(u)
	return out


func _nearest_dist(from: Vector2i, targets: Array[Unit]) -> int:
	if targets.is_empty():
		return 1000000
	return HexCoord.distance_v(from, intents._nearest(from, targets).hex)


## A toll big hit keeps `gloam_toll_warning_percent` of its normal warning.
func _apply_toll_warning(it: Intent, step: RoutineStepData) -> void:
	if step == null or not step.toll_big_hit or it.data != step.intent:
		return
	var percent: int = battle.rules.gloam_toll_warning_percent
	if percent <= 0 or percent >= 100:
		return
	var full: int = battle.intent_due_tick(it) - it.declared_tick
	if full <= 0:
		return
	it.due_tick = it.declared_tick + maxi(1, (full * percent) / 100)


func _count_within(from: Vector2i, targets: Array[Unit], dist: int) -> int:
	var n: int = 0
	for u: Unit in targets:
		if HexCoord.distance_v(from, u.hex) <= dist:
			n += 1
	return n


func _dread_free_within(from: Vector2i, targets: Array[Unit], dist: int) -> int:
	var n: int = 0
	for u: Unit in targets:
		if HexCoord.distance_v(from, u.hex) <= dist and battle.dread_on(u).is_empty():
			n += 1
	return n


func _allies_within(m: Unit, dist: int) -> int:
	var n: int = 0
	for other: Unit in battle.monsters():
		if other != m and other.alive and HexCoord.distance_v(m.hex, other.hex) <= dist:
			n += 1
	return n


func _face_toward(from: Vector2i, targets: Array[Unit]) -> int:
	if targets.is_empty():
		return 0
	return HexCoord.direction_between(from, intents._nearest(from, targets).hex)


func _effect(kind: EffectData.Kind, amount: int, status: StringName, source: Unit, target: Unit) -> void:
	var e: EffectData = EffectData.new()
	e.kind = kind
	e.amount = amount
	e.status = status
	EffectRegistry.apply(battle, e, source, target, null)


class Reach:
	var hexes: Dictionary[Vector2i, int] = {}
	var butter: bool = false
