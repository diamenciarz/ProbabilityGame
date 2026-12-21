class_name BattleNight5
extends RefCounted
## Night 5 fight rules: the Bell's rhythm, Tuning Weights, Detune, the
## Leviathan, Protect citizens, Destroy, and the Precentor's finale.
## Every entry point returns at once when the encounter is not a Night 5 fight,
## so other nights and the default simulation stay unchanged.

const STEP: float = 0.5
const LIMIT: float = 2.0
const FLOOR_SECONDS: float = 1.0
const FLOWER: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

var battle: Battle
## Offsets of the next `stave_notes` Bells, in seconds. Index 0 is the next Bell.
var offsets: Array[float] = []
## Offset of the Bell that rang most recently.
var rung_offset: float = 0.0
var slumber: int = 0
var badly_out_just: bool = false
## Offset already applied to the Bell that is about to ring, or that just rang.
var pending_offset: float = 0.0
var leviathan_bells: int = 0
var leviathan_attack: int = 0
var citizens_saved: int = 0
var citizens_fallen: int = 0
var spawn_denied: bool = false
var downbeat_hit_monster: bool = false
## Spawnlings called by each Acolyte, by caller id.
var called: Dictionary[int, int] = {}
var called_by: Dictionary[int, int] = {}
var phase_adds_done: int = -1
var finale_won: bool = false
var destroy_won: bool = false
var destroy_lost: bool = false
var protect_lost: bool = false
var _weight_summon: SummonData
var _citizen_summon: SummonData
var _fork_summon: SummonData
var _riposte: GuardData


func _init(p_battle: Battle) -> void:
	battle = p_battle


func rhythm_on() -> bool:
	var enc: EncounterData = battle.setup.encounter
	return enc != null and enc.rhythm


func goal() -> RhythmGoalData:
	var enc: EncounterData = battle.setup.encounter
	return enc.rhythm_goal if enc != null else null


## Places Weights, citizens, the Tuning Fork and the Leviathan, and starts the stave.
func setup() -> void:
	if not rhythm_on():
		return
	var notes: int = 4
	var g: RhythmGoalData = goal()
	if g != null:
		notes = maxi(g.stave_notes, 1)
		slumber = g.meter_start
	offsets.clear()
	for _i: int in notes:
		offsets.append(0.0)
	_draw_signs()
	_place_weights()
	_place_citizens()
	_place_fork()
	_place_leviathan()
	_queue_phase_adds(0)
	pending_offset = 0.0


## Tick the Bell `due_bell` rings on, walking the offset queue.
func due_tick_for_bell(due_bell: int, snap: bool) -> int:
	if due_bell <= battle.bell_index:
		var base: int = battle.last_bell_tick
		return base + battle.half_ticks if snap else base
	var tick_at: int = battle.next_bell_tick
	var bell: int = battle.bell_index + 1
	while bell < due_bell:
		bell += 1
		tick_at += battle.bell_ticks + _ticks(offset_of_note(bell - battle.bell_index))
	if snap:
		return tick_at - battle.bell_ticks + battle.half_ticks
	return tick_at


## Offset of the note `note` places ahead (1 = the next Bell).
func offset_of_note(note: int) -> float:
	var i: int = note - 1
	if i < 0 or i >= offsets.size():
		return 0.0
	return offsets[i]


## Called at the start of a Bell, before due intents resolve, so Detune still
## sees the note it targeted as note 2.
func before_resolve() -> void:
	if not rhythm_on():
		return
	rung_offset = pending_offset
	badly_out_just = absf(rung_offset) + 0.001 >= _badly()
	_update_meter()


## After the Bell's intents, surfacing and declarations.
func on_bell() -> void:
	if not rhythm_on():
		return
	_walk_citizens()
	_leviathan_act()
	_mooring_if_badly_out()
	_advance_queue()
	_apply_next_offset()
	_check_destroy_timer()
	_check_finale_win()


## Support, spawn, shift, empower, edge shots and sideways pushes.
func after_resolve(it: Intent, owner: Unit, victims: Array[Unit]) -> void:
	if it.data == null or not rhythm_on():
		return
	if it.data.shift_bell != 0.0 or it.data.shift_away:
		_resolve_shift(it)
	if it.data.spawn_enemy != null:
		_resolve_spawn(it, owner)
	if it.data.empower_intent > 0:
		_resolve_empower(it)
	if _empowered.has(it.uid):
		for v: Unit in victims:
			if v.team == Unit.Team.MONSTERS and not v.destroy_target and v.tuning_shift == 0.0:
				downbeat_hit_monster = true
	if it.data.push_turn != 0 and owner != null:
		for v: Unit in victims:
			if v.on_board():
				var dir: int = posmod(HexCoord.direction_between(owner.hex, v.hex) + it.data.push_turn, 6)
				battle._push(v, dir, maxi(it.push, 1), owner.id)
	if it.data.id == &"leviathan_palm_slam":
		_push_outward(it, victims)
	if it.data.id == &"leviathan_tidal_drag":
		_pull_to_moat(it, victims)
	if it.data.from_edge and owner != null:
		battle._projectiles.launch_from_edge(owner, it, it.damage)


## A hit on a Tuning Weight. Returns true when `target` is a Weight.
func on_weight_hit(target: Unit) -> bool:
	if target == null or target.tuning_shift == 0.0:
		return false
	if battle.tick < target.tuning_settle_until:
		return true
	var settle: float = 1.0
	target.tuning_settle_until = battle.tick + battle.rules.seconds_to_ticks(settle)
	shift_note(1, target.tuning_shift, false)
	battle._emit(battle.T.BELL_MOVED, target.id, -1, battle.next_bell_tick, &"weight")
	return true


## Hero damage, a push, a pull or a Lull cancels an interruptible intent.
func interrupt(target: Unit, hero_id: int) -> void:
	if target == null or not rhythm_on():
		return
	var kept: Array[Intent] = []
	for it: Intent in battle.intents:
		if it.owner_id == target.id and it.data != null and it.data.interruptible:
			battle._emit(battle.T.TELEGRAPH_CANCELLED, target.id, -1, it.uid, &"interrupted")
			if hero_id >= 0 and not it.answered:
				it.answered = true
				battle._emit(battle.T.TELEGRAPH_ANSWERED, hero_id, -1, it.uid, it.data.id)
			continue
		kept.append(it)
	battle.intents = kept


## The Precentor kneels instead of dying. Returns true when the kill was replaced.
func try_kneel(u: Unit) -> bool:
	if u == null or u.enemy == null or u.enemy.id != &"precentor" or goal() == null:
		return false
	if u.kneeling:
		return true
	u.hp = 0
	u.kneeling = true
	for it: Intent in battle.live_intents_of(u):
		battle.intents.erase(it)
		battle._emit(battle.T.TELEGRAPH_CANCELLED, u.id, -1, it.uid, &"brought home")
	battle._intents.runner.break_routine(u, "died")
	battle._spawn_queue.clear()
	battle._bubbling.clear()
	battle._emit(battle.T.UNIT_DIED, -1, u.id, 0, u.name)
	return true


## 1 win, -1 loss, 0 keep fighting. Called before the generic clear-board win.
func check_end() -> int:
	if not rhythm_on():
		return 0
	if finale_won or destroy_won:
		return 1
	if destroy_lost or protect_lost:
		return -1
	var enc: EncounterData = battle.setup.encounter
	if enc.objective == EncounterData.Objective.PROTECT_CITIZENS:
		if citizens_saved <= 0 and _citizens_alive() <= 0 and citizens_fallen > 0:
			protect_lost = true
			return -1
	return 0


## True when the generic "no monsters left" win must not fire.
func blocks_clear_win() -> bool:
	if not rhythm_on():
		return false
	var enc: EncounterData = battle.setup.encounter
	if goal() != null:
		return true
	if enc.objective == EncounterData.Objective.DESTROY:
		var fork: Unit = _fork()
		return fork != null and fork.alive
	if enc.objective == EncounterData.Objective.PROTECT_CITIZENS:
		return citizens_saved <= 0 and _citizens_alive() <= 0
	return false


## True when the clear-board state is a Protect win.
func protect_won() -> bool:
	if not rhythm_on():
		return false
	var enc: EncounterData = battle.setup.encounter
	if enc.objective != EncounterData.Objective.PROTECT_CITIZENS:
		return false
	return citizens_saved > 0 or _citizens_alive() > 0


func shift_note(note: int, amount: float, away: bool) -> void:
	var i: int = note - 1
	if i < 0 or i >= offsets.size():
		return
	var cur: float = offsets[i]
	var delta: float = amount
	if away:
		if cur > 0.0:
			delta = absf(amount)
		elif cur < 0.0:
			delta = -absf(amount)
		else:
			delta = absf(amount) if battle.rng.range_int(0, 1) == 0 else -absf(amount)
	var next: float = clampf(snappedf(cur + delta, STEP), -LIMIT, LIMIT)
	offsets[i] = next
	if i == 0:
		_apply_next_offset()


## Adds citizens to a monster's target list. Heroes stay first.
func add_targets(targets: Array[Unit]) -> void:
	if not rhythm_on():
		return
	for u: Unit in battle.units:
		if u.citizen and u.alive and u.on_board():
			targets.append(u)


## Whether this monster may declare `data` this Bell.
func may_declare(m: Unit, data: IntentData) -> bool:
	if data == null or not rhythm_on():
		return true
	if m.kneeling or m.off_board:
		return false
	if data.interruptible and _live_detunes() >= _detune_cap():
		return false
	if data.spawn_enemy != null and not _may_call(m):
		return false
	return true


## Marks for Call the Deep: two street hexes within 4 of the Acolyte.
func call_marks(m: Unit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var streets: Array[Vector2i] = []
	for h: Vector2i in battle.board.hexes():
		if battle.board.cell(h) != Board.Cell.STREET:
			continue
		if HexCoord.distance_v(h, m.hex) > 4 or HexCoord.distance_v(h, m.hex) == 0:
			continue
		streets.append(h)
	streets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = HexCoord.distance_v(a, m.hex)
		var db: int = HexCoord.distance_v(b, m.hex)
		if da != db:
			return da < db
		if a.x != b.x:
			return a.x < b.x
		return a.y < b.y)
	for h: Vector2i in streets:
		out.append(h)
		if out.size() >= 2:
			break
	return out


## Phase 2: Riposte while the Precentor sings a Detune.
func after_declare(owner: Unit, data: IntentData) -> void:
	if owner == null or data == null or not rhythm_on():
		return
	if owner.enemy == null or owner.enemy.id != &"precentor":
		return
	if owner.phase_index != 1 or not data.interruptible:
		return
	if _riposte == null:
		_riposte = load("res://data/guards/riposte_unreached.tres") as GuardData
	if _riposte != null:
		battle._raise_riposte(owner, _riposte)


## Boss phase break: queue that phase's authored adds, once.
func on_phase(phase_index: int) -> void:
	if not rhythm_on() or goal() == null:
		return
	_queue_phase_adds(phase_index)


## A called Spawnling died.
func note_death(u: Unit) -> void:
	if u == null:
		return
	if u.citizen:
		citizens_fallen += 1
	if called_by.has(u.id):
		var caller: int = called_by[u.id]
		called_by.erase(u.id)
		called[caller] = maxi(int(called.get(caller, 0)) - 1, 0)
	if u.destroy_target:
		destroy_won = true
		battle._finish("win")


## Empowered intents resolve before the rest.
func empower_first(a: Intent, b: Intent) -> bool:
	var ae: bool = a.damage > 0 and a.data != null and _empowered.has(a.uid)
	var be: bool = b.damage > 0 and b.data != null and _empowered.has(b.uid)
	if ae != be:
		return ae
	return a.order < b.order if a.declared_tick == b.declared_tick else a.declared_tick < b.declared_tick


var _empowered: Dictionary[int, bool] = {}


func is_weight(u: Unit) -> bool:
	return u != null and u.tuning_shift != 0.0


# --- Setup helpers ----------------------------------------------------------

func _draw_signs() -> void:
	var enc: EncounterData = battle.setup.encounter
	var brass_early: bool = enc.brass_early
	var known: bool = enc.weight_signs_set or battle.setup.weight_signs_set
	if battle.setup.weight_signs_set:
		brass_early = battle.setup.brass_early
	if not known:
		brass_early = battle.rng.range_int(0, 1) == 0
	enc.brass_early = brass_early
	enc.weight_signs_set = true


func _place_weights() -> void:
	var arena: ArenaData = battle.board.arena
	if arena == null:
		return
	var brass_early: bool = battle.setup.encounter.brass_early
	for obj: TuningObjectData in arena.tuning_objects:
		if obj == null:
			continue
		var u: Unit = _object(obj.id, obj.display_name, obj.hex, 1, Unit.Team.MONSTERS)
		var sign: float = -1.0 if brass_early else 1.0
		if obj.id == &"iron_weight":
			sign = -sign
		if not obj.random_sign:
			sign = 1.0 if obj.amount >= 0.0 else -1.0
		u.tuning_shift = sign * absf(obj.amount)
		u.push_immune = true
		u.summon = _weights()


func _place_citizens() -> void:
	var enc: EncounterData = battle.setup.encounter
	if enc.objective != EncounterData.Objective.PROTECT_CITIZENS:
		return
	var arena: ArenaData = battle.board.arena
	var n: int = enc.citizen_count
	if n <= 0:
		n = arena.citizen_spawns.size()
	var hp: int = enc.citizen_hp
	hp = maxi(1, roundi(float(hp) * (1.0 + float(battle.setup.fathom * battle.rules.fathom_hp_percent) / 100.0)))
	for i: int in n:
		var hex: Vector2i = arena.citizen_spawns[i] if i < arena.citizen_spawns.size() else Vector2i.ZERO
		var u: Unit = _object(&"chorister", "Chorister", hex, hp, Unit.Team.HEROES)
		u.citizen = true
		u.summon = _citizens()
		u.move = 1


func _place_fork() -> void:
	var enc: EncounterData = battle.setup.encounter
	if enc.objective != EncounterData.Objective.DESTROY or enc.destroy_hp <= 0:
		return
	var hp: float = float(enc.destroy_hp)
	hp *= 1.0 + float(battle.setup.fathom * battle.rules.fathom_hp_percent) / 100.0
	if enc.destroy_elite:
		hp *= battle.rules.elite_hp_base + battle.rules.elite_hp_per_player * float(battle.setup.heroes.size())
	var u: Unit = _object(&"tuning_fork", "Tuning Fork", battle.board.arena.destroy_hex, maxi(1, roundi(hp)), Unit.Team.MONSTERS)
	u.destroy_target = true
	u.push_immune = true
	u.summon = _forks()


func _place_leviathan() -> void:
	var enc: EncounterData = battle.setup.encounter
	if enc.off_board == null and goal() == null and not enc.leviathan_surge:
		return
	var data: EnemyData = enc.off_board
	if data == null:
		data = load("res://data/enemies/leviathan.tres") as EnemyData
	if data == null:
		return
	var u: Unit = battle._spawning._spawn_monster(data, Vector2i.ZERO)
	u.off_board = true
	battle.board.remove(u)


func _object(id: StringName, title: String, hex: Vector2i, hp: int, team: Unit.Team) -> Unit:
	var u: Unit = battle._spawning._new_unit(Unit.Kind.SUMMON, team, id)
	u.name = id
	u.max_hp = hp
	u.hp = hp
	u.move = 0
	if battle.board.cell(hex) == Board.Cell.NONE or battle.board.unit_at(hex) != null:
		hex = battle.board.nearest_free(u, hex, false)
	battle.board.place(u, hex)
	battle._emit(battle.T.SUMMONED, -1, u.id, hp, id, title)
	return u


func _weights() -> SummonData:
	if _weight_summon == null:
		_weight_summon = SummonData.new()
		_weight_summon.id = &"tuning_weight"
		_weight_summon.display_name = "Tuning Weight"
		_weight_summon.blocks_lines = true
		_weight_summon.max_hp = 1
	return _weight_summon


func _citizens() -> SummonData:
	if _citizen_summon == null:
		_citizen_summon = SummonData.new()
		_citizen_summon.id = &"chorister"
		_citizen_summon.display_name = "Chorister"
		_citizen_summon.max_hp = 6
	return _citizen_summon


func _forks() -> SummonData:
	if _fork_summon == null:
		_fork_summon = SummonData.new()
		_fork_summon.id = &"tuning_fork"
		_fork_summon.display_name = "Tuning Fork"
		_fork_summon.blocks_lines = true
		_fork_summon.max_hp = 30
	return _fork_summon


# --- Bell -------------------------------------------------------------------

func _apply_next_offset() -> void:
	if offsets.is_empty():
		return
	var base: int = battle.last_bell_tick + battle.bell_ticks
	if battle.bell_index < 0:
		base = battle.bell_ticks
	var want: int = base + _ticks(offsets[0])
	var floor_tick: int = battle.tick + battle.rules.seconds_to_ticks(FLOOR_SECONDS)
	if battle.bell_index < 0:
		floor_tick = battle.rules.seconds_to_ticks(FLOOR_SECONDS)
	if want < floor_tick:
		want = floor_tick
		var room: float = float(want - base) / float(battle.rules.tick_rate)
		offsets[0] = clampf(snappedf(room, STEP), -LIMIT, LIMIT)
	pending_offset = offsets[0]
	if want != battle.next_bell_tick:
		battle.next_bell_tick = want
		if battle.bell_index >= 0:
			battle._emit(battle.T.BELL_MOVED, -1, -1, want, &"rhythm")


func _advance_queue() -> void:
	if offsets.is_empty():
		return
	offsets.remove_at(0)
	offsets.append(_fresh_note())


func _fresh_note() -> float:
	var g: RhythmGoalData = goal()
	if g == null:
		return 0.0
	var boss: Unit = _precentor()
	if boss == null or boss.kneeling or not boss.alive:
		return 0.0
	# The note just appended is for the Bell `stave` ahead. The opening
	# `clean_bells` stay in tune: bells 0 .. clean_bells-1.
	# After the advance, `offsets` holds the notes still ahead. The note
	# being appended is for Bell `bell_index + stave`.
	var upcoming: int = battle.bell_index + offsets.size() + 1
	if upcoming < g.clean_bells:
		return 0.0
	return _song_roll(g)


func _song_roll(g: RhythmGoalData) -> float:
	var total: int = 0
	for w: int in g.song_weights:
		total += w
	if total <= 0 or g.song_offsets.is_empty():
		return 0.0
	var roll: int = battle.rng.range_int(1, total)
	var acc: int = 0
	for i: int in g.song_offsets.size():
		acc += g.song_weights[i] if i < g.song_weights.size() else 0
		if roll <= acc:
			return g.song_offsets[i]
	return 0.0


func _update_meter() -> void:
	var g: RhythmGoalData = goal()
	if g == null or battle.bell_index < 0:
		return
	if absf(rung_offset) <= g.in_tune_seconds + 0.001:
		slumber = mini(slumber + 1, g.meter_size)
	elif absf(rung_offset) + 0.001 >= g.badly_out_seconds:
		slumber = maxi(slumber - 1, 0)


func _check_finale_win() -> void:
	var g: RhythmGoalData = goal()
	if g == null:
		return
	var boss: Unit = _precentor()
	if boss != null and boss.kneeling and slumber >= g.meter_size:
		finale_won = true
		battle._finish("win")


func _check_destroy_timer() -> void:
	var enc: EncounterData = battle.setup.encounter
	if enc.objective != EncounterData.Objective.DESTROY or enc.destroy_bells <= 0:
		return
	var fork: Unit = _fork()
	if fork != null and fork.alive and battle.bell_index >= enc.destroy_bells:
		destroy_lost = true
		battle._finish("loss")


func _walk_citizens() -> void:
	var enc: EncounterData = battle.setup.encounter
	if enc.objective != EncounterData.Objective.PROTECT_CITIZENS:
		return
	var exit: Vector2i = battle.board.arena.citizen_exit
	for u: Unit in battle.units:
		if not u.citizen or not u.alive or not u.on_board():
			continue
		if u.hex == exit:
			_save_citizen(u)
			continue
		var step: Vector2i = _step_toward(u, exit)
		if step != u.hex and battle.board.is_free(u, step):
			battle.board.place(u, step)
		if u.hex == exit:
			_save_citizen(u)


func _save_citizen(u: Unit) -> void:
	u.alive = false
	battle.board.remove(u)
	citizens_saved += 1
	battle._emit(battle.T.FLED, u.id, u.id, 0, u.name, "brought home")


func _step_toward(u: Unit, dest: Vector2i) -> Vector2i:
	if u.hex == dest:
		return u.hex
	var best: Vector2i = u.hex
	var best_d: int = HexCoord.distance_v(u.hex, dest)
	for d: Vector2i in HexCoord.DIRECTIONS:
		var n: Vector2i = u.hex + d
		if not battle.board.is_free(u, n) and n != dest:
			continue
		var dist: int = HexCoord.distance_v(n, dest)
		if dist < best_d:
			best_d = dist
			best = n
	return best


# --- Leviathan --------------------------------------------------------------

func _leviathan_act() -> void:
	var g: RhythmGoalData = goal()
	if g == null:
		return
	if slumber >= g.meter_size:
		return
	var every: int = 2 if slumber >= 5 and not badly_out_just else 1
	leviathan_bells += 1
	if leviathan_bells % every != 0:
		return
	var lev: Unit = _leviathan()
	if lev == null:
		return
	var which: int = leviathan_attack % 3
	leviathan_attack += 1
	if which == 0:
		_declare_mooring(lev)
	elif which == 1:
		_declare_palm(lev)
	else:
		_declare_drag(lev)


func _mooring_if_badly_out() -> void:
	var enc: EncounterData = battle.setup.encounter
	if not enc.leviathan_surge or goal() != null:
		return
	if not badly_out_just:
		return
	var lev: Unit = _leviathan()
	if lev == null:
		return
	_declare_mooring(lev)


func _declare_mooring(lev: Unit) -> void:
	var data: IntentData = _lev_intent(&"leviathan_mooring_throw")
	if data == null:
		return
	var hero: Unit = _highest_hp_hero()
	if hero == null:
		return
	var edge: Vector2i = _edge_toward(hero.hex)
	var facing: int = HexCoord.direction_between(edge, hero.hex)
	# Stand the shot's origin logic on the edge hex: the Leviathan borrows it
	# for the declaration, then leaves the board again.
	lev.hex = edge
	battle._declare(lev, data, facing, [], false)
	battle.board.remove(lev)
	lev.off_board = true


func _declare_palm(lev: Unit) -> void:
	var data: IntentData = _lev_intent(&"leviathan_palm_slam")
	if data == null:
		return
	var centre: Vector2i = _busiest_hex()
	var marked: Array[Vector2i] = []
	for o: Vector2i in FLOWER:
		marked.append(centre + o)
	battle._declare(lev, data, 0, marked, false)


func _declare_drag(lev: Unit) -> void:
	var data: IntentData = _lev_intent(&"leviathan_tidal_drag")
	if data == null:
		return
	battle._declare(lev, data, 0, _drag_row(), false)


func _lev_intent(id: StringName) -> IntentData:
	var lev: Unit = _leviathan()
	if lev == null or lev.enemy == null:
		return null
	for data: IntentData in lev.enemy.listed_intents():
		if data.id == id:
			return data
	return null


func _edge_toward(target: Vector2i) -> Vector2i:
	var best: Vector2i = target
	var best_d: int = -1
	for h: Vector2i in battle.board.hexes():
		if not battle.board.is_water(h):
			continue
		var d: int = HexCoord.distance_v(h, target)
		# Prefer the moat hex closest to the target so the shot crosses the square.
		if best_d < 0 or d < best_d:
			best_d = d
			best = h
	return best


func _busiest_hex() -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var best_n: int = -1
	for h: Vector2i in battle.board.hexes():
		if battle.board.cell(h) == Board.Cell.NONE:
			continue
		var n: int = 0
		for o: Vector2i in FLOWER:
			var v: Unit = battle.board.unit_at(h + o)
			if v != null and v.on_board():
				n += 1
		if n > best_n:
			best_n = n
			best = h
	return best


func _drag_row() -> Array[Vector2i]:
	var marked: Array[Vector2i] = []
	var radius: int = battle.board.arena.radius
	for q: int in range(-radius, radius + 1):
		for width: int in [0, 1]:
			var h: Vector2i = Vector2i(q, width)
			if battle.board.cell(h) != Board.Cell.NONE:
				marked.append(h)
	return marked


func _highest_hp_hero() -> Unit:
	var best: Unit = null
	for u: Unit in battle.heroes():
		if not u.active() or not u.on_board():
			continue
		if best == null or u.hp > best.hp:
			best = u
	return best


# --- Resolve ----------------------------------------------------------------

func _resolve_shift(it: Intent) -> void:
	var amount: float = it.data.shift_bell
	if it.data.id == &"precentor_double_detune":
		shift_note(2, amount, true)
		shift_note(3, amount, true)
		return
	shift_note(maxi(it.data.target_note, 1), amount, it.data.shift_away)


func _resolve_spawn(it: Intent, owner: Unit) -> void:
	spawn_denied = false
	var hexes: Array[Vector2i] = battle.intent_hexes(it)
	for h: Vector2i in hexes:
		var occupant: Unit = battle.board.unit_at(h)
		if occupant != null and occupant.on_board():
			if it.data.spawn_damage > 0:
				battle._deal_damage(owner, occupant, it.data.spawn_damage, owner.id if owner != null else -1, false, it.data.id)
			if occupant.is_hero():
				spawn_denied = true
			continue
		if battle.board.cell(h) != Board.Cell.STREET:
			continue
		if battle.monsters().size() >= battle.monster_cap():
			continue
		if owner != null and not _may_call(owner):
			continue
		var spawned: Unit = battle._spawning._spawn_monster(it.data.spawn_enemy, h)
		if owner != null:
			called_by[spawned.id] = owner.id
			called[owner.id] = int(called.get(owner.id, 0)) + 1


func _resolve_empower(it: Intent) -> void:
	var best: Intent = null
	var best_n: int = 0
	for other: Intent in battle.intents:
		if other == it or other.data == null or other.data.support:
			continue
		var owner: Unit = battle.unit(other.owner_id)
		if owner == null or owner.team != Unit.Team.MONSTERS or owner.kneeling:
			continue
		var n: int = 0
		var cover: Array[Vector2i] = battle.intent_hexes(other)
		for h: Unit in battle.heroes():
			if h.active() and cover.has(h.hex):
				n += 1
		if n > best_n:
			best_n = n
			best = other
	if best == null:
		return
	best.damage *= maxi(it.data.empower_intent, 1)
	_empowered[best.uid] = true


func _push_outward(it: Intent, victims: Array[Unit]) -> void:
	var centre: Vector2i = it.marked_hexes[0] if not it.marked_hexes.is_empty() else Vector2i.ZERO
	for v: Unit in victims:
		if not v.on_board() or v.hex == centre:
			continue
		battle._push(v, HexCoord.direction_between(centre, v.hex), 1, -1)


func _pull_to_moat(it: Intent, victims: Array[Unit]) -> void:
	var moat: Vector2i = _edge_toward(it.marked_hexes[0] if not it.marked_hexes.is_empty() else Vector2i.ZERO)
	for v: Unit in victims:
		if not v.on_board():
			continue
		if v.tuning_shift != 0.0:
			on_weight_hit(v)
			continue
		if v.immovable():
			continue
		var moved: bool = false
		var dir: int = HexCoord.direction_between(v.hex, moat)
		for _k: int in 2:
			var nxt: Vector2i = v.hex + HexCoord.DIRECTIONS[dir]
			if battle.board.is_water(nxt) or not battle.board.is_free(v, nxt):
				break
			battle.board.place(v, nxt)
			moved = true
			dir = HexCoord.direction_between(v.hex, moat)
		if moved:
			interrupt(v, -1)


# --- Adds -------------------------------------------------------------------

func _queue_phase_adds(phase_index: int) -> void:
	if goal() == null or phase_adds_done >= phase_index:
		return
	var boss: Unit = _precentor()
	if boss != null and boss.kneeling:
		return
	phase_adds_done = phase_index
	var players: int = maxi(battle.setup.heroes.size(), 1)
	if phase_index == 0:
		for _p: int in players:
			_queue_add(&"choir_singer", 2)
			_queue_add(&"hush_acolyte", 4)
	elif phase_index == 1:
		var start: int = battle.bell_index + 1
		var ids: Array[StringName] = [&"leviathan_tendril", &"hush_acolyte", &"spawnling", &"spawnling"]
		for p: int in players:
			for k: int in ids.size():
				_queue_add(ids[k], start + k)


func _queue_add(id: StringName, bell: int) -> void:
	var data: EnemyData = load("res://data/enemies/%s.tres" % String(id)) as EnemyData
	if data == null:
		return
	var s: Battle.Spawn = Battle.Spawn.new()
	s.enemy = data
	s.bell = bell
	battle._spawn_queue.append(s)


# --- Queries ----------------------------------------------------------------

func _live_detunes() -> int:
	var n: int = 0
	for it: Intent in battle.intents:
		if it.data != null and it.data.interruptible:
			n += 1
	return n


func _detune_cap() -> int:
	var heroes: int = 0
	for u: Unit in battle.heroes():
		if u.active():
			heroes += 1
	return maxi(1, ceili(float(heroes) / 2.0))


func _may_call(m: Unit) -> bool:
	if battle.monsters().size() >= battle.monster_cap():
		return false
	return int(called.get(m.id, 0)) < 4


func _citizens_alive() -> int:
	var n: int = 0
	for u: Unit in battle.units:
		if u.citizen and u.alive:
			n += 1
	return n


func _fork() -> Unit:
	for u: Unit in battle.units:
		if u.destroy_target:
			return u
	return null


func _precentor() -> Unit:
	for u: Unit in battle.units:
		if u.enemy != null and u.enemy.id == &"precentor":
			return u
	return null


func _leviathan() -> Unit:
	for u: Unit in battle.units:
		if u.off_board and u.enemy != null and u.enemy.id == &"leviathan":
			return u
	return null


func _badly() -> float:
	var g: RhythmGoalData = goal()
	return g.badly_out_seconds if g != null else 1.5


func _ticks(seconds: float) -> int:
	return battle.rules.seconds_to_ticks(seconds)
