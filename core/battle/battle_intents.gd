class_name BattleIntents
extends RefCounted
## Telegraphs: declare, preview, rotate and resolve intents, and monster turns.
## Battle owns the fight state. This reads and changes it through `battle`.

const AUTO_CARD: StringName = Battle.AUTO_CARD

var battle: Battle
var runner: RoutineRunner
## Loud Bell (Early Bell): true from the Early Bell until the Bell it pulled
## forward has ticked statuses.
var loud_bell: bool = false


func _init(p_battle: Battle) -> void:
	battle = p_battle
	runner = RoutineRunner.new(self)


# --- Public API -------------------------------------------------------------

## Queues a command. Pause and resume act at once; anything else is rejected
## while the clock is paused.

## True for an intent that threatens heroes: a monster's or the canal's.
func hostile(it: Intent) -> bool:
	if it.canal:
		return true
	var owner: Unit = battle.unit(it.owner_id)
	return owner != null and owner.team == Unit.Team.MONSTERS


## Hostile intents on `u`: x is live, y were declared this Bell.
func attention_on(u: Unit) -> Vector2i:
	var live: int = 0
	var fresh: int = 0
	for it: Intent in battle.intents:
		if not battle.hostile(it) or not battle.intent_hexes(it).has(u.hex):
			continue
		live += 1
		if it.declared_bell == battle.bell_index:
			fresh += 1
	return Vector2i(live, fresh)


## Marks each live enemy telegraph that covers one of `hexes` as answered.
## The first time a telegraph is marked, the fight emits TELEGRAPH_ANSWERED
## once: `hero_id` and that telegraph. Later plays on it do not emit again.
func mark_answered(hexes: Array[Vector2i], hero_id: int) -> void:
	if hexes.is_empty():
		return
	for it: Intent in battle.intents:
		if it.answered or not hostile(it):
			continue
		var cover: Array[Vector2i] = battle.intent_hexes(it)
		var hit: bool = false
		for h: Vector2i in hexes:
			if cover.has(h):
				hit = true
				break
		if not hit:
			continue
		it.answered = true
		var key: StringName = it.data.id if it.data != null else &""
		battle._emit(battle.T.TELEGRAPH_ANSWERED, hero_id, -1, it.uid, key)


## Tick an intent will resolve on, assuming no Early Bell.
func intent_due_tick(it: Intent) -> int:
	if it.due_tick >= 0:
		return it.due_tick
	if battle._night5.rhythm_on():
		return battle._night5.due_tick_for_bell(it.due_bell, it.snap)
	var bell_tick: int = battle.next_bell_tick + (it.due_bell - battle.bell_index - 1) * battle.bell_ticks
	if it.snap:
		return bell_tick - battle.bell_ticks + battle.half_ticks
	return bell_tick


## Current hexes of an intent.
func intent_hexes(it: Intent) -> Array[Vector2i]:
	if it.canal:
		return it.marked_hexes.duplicate()
	var owner: Unit = battle.unit(it.owner_id)
	var from: Vector2i = owner.hex if owner != null else Vector2i.ZERO
	if battle._night3.uses_special_hexes(it):
		return battle._night3.intent_hexes(it, owner)
	var hexes: Array[Vector2i] = it.hexes(from)
	if it.data.anchor != IntentData.Anchor.AIMED:
		return hexes
	return battle._intents._aimed_hexes(from, hexes)


## Aimed hexes the attack actually reaches. A building is included and stops
## the ray. An object that blocks lines is included and stops the ray behind
## it. A wall does not stop the ray (core rules 1, 6.2).
func _aimed_hexes(from: Vector2i, hexes: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h: Vector2i in hexes:
		var d: int = Board.line_direction(from, h)
		var blocked: bool = false
		if d >= 0:
			var dist: int = HexCoord.distance_v(from, h)
			for k: int in range(1, dist):
				var mid: Vector2i = from + HexCoord.DIRECTIONS[d] * k
				if battle.board.is_building(mid) or battle.board.blocks_line(mid):
					blocked = true
					break
		if not blocked:
			out.append(h)
	return out


## Fine Print (class overview): the intent each monster within the viewer's
## `fine_print_range` plans to declare at the next Bell. Empty when the
## viewer cannot act, has no range, or no monster in range would declare.
## Reads the board as it stands: no events, no movement, no RNG.
func planned_intents(viewer: Unit) -> Array[PlannedIntent]:
	var out: Array[PlannedIntent] = []
	if viewer == null or viewer.hero == null or viewer.hero.class_data == null or not viewer.active():
		return out
	var range_hexes: int = viewer.hero.class_data.fine_print_range
	if range_hexes <= 0:
		return out
	var saved_rng: int = battle.rng.get_state()
	var saved: Dictionary[Vector2i, Vector2i] = battle.board.copy_path_parents()
	for m: Unit in battle.monsters():
		if m.enemy == null or HexCoord.distance_v(viewer.hex, m.hex) > range_hexes:
			continue
		var act: Battle.ActPlan = battle._intents._preview_plan(m)
		if act == null or not act.declare:
			continue
		out.append(battle._intents._to_planned(m, act))
	battle.board.restore_path_parents(saved)
	battle.rng.set_state(saved_rng)
	return out


## Hexes a planned intent would show, with the same line blocking as
## intent_hexes(): a building stops the ray, a wall does not.
func planned_hexes(p: PlannedIntent) -> Array[Vector2i]:
	var hexes: Array[Vector2i] = p.hexes()
	if p.data == null or p.data.anchor != IntentData.Anchor.AIMED:
		return hexes
	return battle._intents._aimed_hexes(p.stand_hex, hexes)


# --- Cards ------------------------------------------------------------------

## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).

func _heroes_in(hexes: Array[Vector2i]) -> Array[int]:
	var out: Array[int] = []
	for h: Vector2i in hexes:
		var v: Unit = battle.board.unit_at(h)
		if v != null and v.is_hero() and v.active():
			out.append(v.id)
	return out


func _threat_snapshot() -> Array[Battle.ThreatSnapshot]:
	var out: Array[Battle.ThreatSnapshot] = []
	for it: Intent in battle.intents:
		if not battle.hostile(it):
			continue
		var covered: Array[int] = battle._intents._heroes_in(battle.intent_hexes(it))
		if covered.is_empty():
			continue
		var snap: Battle.ThreatSnapshot = Battle.ThreatSnapshot.new()
		snap.intent = it
		snap.due_bell = it.due_bell
		snap.facing = it.facing
		snap.heroes = covered
		out.append(snap)
	return out


## Core rules 5.3: the play killed or cancelled, delayed, rotated, or moved
## a threat off a hero (or moved a hero out of it).
func _answered(threats: Array[Battle.ThreatSnapshot]) -> bool:
	for snap: Battle.ThreatSnapshot in threats:
		var it: Intent = snap.intent
		var owner: Unit = battle.unit(it.owner_id)
		if not battle.intents.has(it) or (not it.canal and (owner == null or not owner.alive)):
			return true
		if it.due_bell != snap.due_bell:
			return true
		var now: Array[int] = battle._intents._heroes_in(battle.intent_hexes(it))
		for id: int in snap.heroes:
			if not now.has(id):
				return true
	return false


# --- Elements and statuses --------------------------------------------------

func _rotate_intents(target: Unit, steps: int, source: Unit, max_steps: int = 0, card: StringName = AUTO_CARD) -> Array[Intent]:
	var out: Array[Intent] = []
	var rcard: StringName = battle._damage._resolve_card(battle.credit_of(source), source, card)
	for it: Intent in battle.live_intents_of(target):
		if it.data.anchor != IntentData.Anchor.AIMED:
			continue
		out.append(it)
		it.strike_facings.clear()
		if steps == 0:
			it.facing = battle._intents._best_redirect(target, it, max_steps)
		else:
			it.facing = posmod(it.facing + steps, 6)
		it.self_hit_percent = 0
		if source != null and source.is_hero() and source.hero.class_data != null:
			var pct: int = source.hero.class_data.redirect_self_percent
			if pct > 0 and not battle._intents._redirect_hits_other_monster(target, it):
				it.self_hit_percent = pct
		if source != null and source.is_hero():
			it.redirected_by = source.id
			it.redirect_card = rcard
		var e: BattleEvent = battle._emit(battle.T.TELEGRAPH_ROTATED, source.id if source != null else -1, target.id, it.uid)
		e.hexes = battle.intent_hexes(it)
	if not out.is_empty() and source != null and source.is_hero() and source.hero.class_data != null:
		var ward: int = source.hero.class_data.redirect_ward
		if ward > 0:
			battle._damage._gain_ward(source, ward)
	return out


## Facing that hits the most monsters and fewest heroes (Shadowplay). With
## max_steps > 0 only facings 1 to max_steps steps either way are allowed.
func _best_redirect(owner: Unit, it: Intent, max_steps: int = 0) -> int:
	var best: int = it.facing
	var best_score: int = -1000000
	var facings: Array[int] = []
	if max_steps <= 0:
		facings.assign(range(6))
	else:
		for k: int in range(1, mini(max_steps, 3) + 1):
			for f: int in [posmod(it.facing + k, 6), posmod(it.facing - k, 6)]:
				if not facings.has(f):
					facings.append(f)
	for f: int in facings:
		var score: int = 0
		for o: Vector2i in it.data.offsets:
			var v: Unit = battle.board.unit_at(owner.hex + HexCoord.rotate_v(o, f))
			if v != null and v != owner:
				score += 10 if v.team == Unit.Team.MONSTERS else -11
		if score > best_score:
			best_score = score
			best = f
	return best


## True when the aimed facing covers a monster other than the one that declared it.
func _redirect_hits_other_monster(owner: Unit, it: Intent) -> bool:
	for o: Vector2i in it.data.offsets:
		var v: Unit = battle.board.unit_at(owner.hex + HexCoord.rotate_v(o, it.facing))
		if v != null and v != owner and v.on_board() and v.team == Unit.Team.MONSTERS:
			return true
	return false


## Extra facings so one swing hits `clapper_hits` distinct heroes. Empty when one line is enough.
func _extra_swings(stand: Vector2i, data: IntentData, primary: int, targets: Array[Unit]) -> Array[int]:
	var extras: Array[int] = []
	var need: int = battle._spawning.clapper_hits(data)
	if need <= 1 or primary < 0:
		return extras
	var hit: Dictionary = {}
	_mark_line(stand, data, primary, targets, hit)
	while hit.size() < need:
		var best_face: int = -1
		var best_hp: int = 1000000
		var best_id: int = 1000000
		for f: int in 6:
			if f == primary or extras.has(f):
				continue
			var raw: Array[Vector2i] = []
			for o: Vector2i in data.offsets:
				raw.append(stand + HexCoord.rotate_v(o, f))
			for h: Vector2i in _aimed_hexes(stand, raw):
				var v: Unit = battle.board.unit_at(h)
				if v == null or not targets.has(v) or hit.has(v.id):
					continue
				if v.hp < best_hp or (v.hp == best_hp and v.id < best_id):
					best_hp = v.hp
					best_id = v.id
					best_face = f
		if best_face < 0:
			break
		extras.append(best_face)
		_mark_line(stand, data, best_face, targets, hit)
	return extras


func _mark_line(stand: Vector2i, data: IntentData, face: int, targets: Array[Unit], hit: Dictionary) -> void:
	var raw: Array[Vector2i] = []
	for o: Vector2i in data.offsets:
		raw.append(stand + HexCoord.rotate_v(o, face))
	for h: Vector2i in _aimed_hexes(stand, raw):
		var v: Unit = battle.board.unit_at(h)
		if v != null and targets.has(v):
			hit[v.id] = true


## Walks `owner` down the charge facing and hits the first unit it meets.
func _resolve_charge(owner: Unit, it: Intent, dmg: int) -> void:
	var dir: int = it.facing
	var at: Vector2i = owner.hex
	var met: Unit = null
	for _k: int in it.data.charge_range:
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[dir]
		if battle.board.cell(nxt) == Board.Cell.NONE or battle.board.is_solid(nxt) or battle.board.is_water(nxt):
			break
		var occ: Unit = battle.board.unit_at(nxt)
		if occ != null and occ.on_board():
			met = occ
			break
		at = nxt
	if at != owner.hex:
		var from: Vector2i = owner.hex
		battle.board.place(owner, at)
		var moved: BattleEvent = battle._emit(battle.T.MOVED, owner.id, -1, HexCoord.distance_v(from, at))
		moved.hex = at
		battle._movement._terrain_enter(owner)
	if met == null or not met.on_board():
		return
	var opened: bool = battle._damage.is_moulded(met)
	battle._damage.shatter_mould_from_body(owner, met, &"charge")
	var lost: int = battle._deal_damage(owner, met, dmg, owner.id, false, it.data.id)
	if opened:
		battle._damage.expose_after_mould(met)
	if owner.team == Unit.Team.MONSTERS and met.team == Unit.Team.MONSTERS and lost >= 0 and it.damage > 0:
		battle._damage._turnabout()
	if it.data.status != &"" and met.on_board():
		battle._apply_status(met, battle.rules.status(it.data.status), it.data.status_stacks, owner)
	if it.push > 0 and met.on_board():
		battle._push(met, dir, it.push, owner.id)


## Plates the neighbouring monster with the most HP. Ties keep the lowest id.
func _grant_guard(owner: Unit, it: Intent) -> void:
	var guard: GuardData = it.data.grant_guard
	if guard == null or guard.shell <= 0:
		return
	var best: Unit = null
	for d: Vector2i in HexCoord.DIRECTIONS:
		var v: Unit = battle.board.unit_at(owner.hex + d)
		if v == null or v == owner or not v.on_board() or v.team != Unit.Team.MONSTERS:
			continue
		if best == null or v.hp > best.hp or (v.hp == best.hp and v.id < best.id):
			best = v
	if best == null:
		return
	best.shell = guard.shell
	best.shell_guard = guard
	battle._emit(battle.T.SHELL_ABSORBED, owner.id, best.id, 0, guard.id, str(best.shell))


## Lays `lay_terrain` on every open hex of the intent.
func _lay_intent_terrain(owner: Unit, it: Intent, hexes: Array[Vector2i]) -> void:
	var td: StatusData = battle.rules.status(it.data.lay_terrain)
	if td == null:
		return
	var set_hexes: Array[Vector2i] = []
	var credit: int = owner.id if owner != null else -1
	for h: Vector2i in hexes:
		if battle.board.is_solid(h) or battle.board.cell(h) == Board.Cell.NONE:
			continue
		battle.board.terrain[h] = td
		battle.board.terrain_bells[h] = it.data.lay_terrain_bells
		battle.board.terrain_source[h] = [credit, it.data.id]
		set_hexes.append(h)
	if set_hexes.is_empty():
		return
	var te: BattleEvent = battle._emit(battle.T.TERRAIN_SET, credit, owner.id if owner != null else -1, it.data.lay_terrain_bells, it.data.lay_terrain)
	te.hexes = set_hexes


func _strike_dir(it: Intent, owner: Unit, victim: Unit) -> int:
	var faces: Array[int] = [it.facing]
	for f: int in it.strike_facings:
		if not faces.has(f):
			faces.append(f)
	for f: int in faces:
		for o: Vector2i in it.data.offsets:
			if owner.hex + HexCoord.rotate_v(o, f) == victim.hex:
				return f
	return it.facing


# --- The Bell ---------------------------------------------------------------

## Intents whose warning was shortened resolve on `due_tick`, between Bells.
func _resolve_scheduled(t: int) -> void:
	var due: Array[Intent] = []
	for it: Intent in battle.intents:
		if it.due_tick >= 0 and it.due_tick <= t:
			due.append(it)
	due.sort_custom(func(a: Intent, b: Intent) -> bool:
		return a.order < b.order if a.declared_tick == b.declared_tick else a.declared_tick < b.declared_tick)
	for it: Intent in due:
		if battle.intents.has(it):
			battle._intents._resolve_intent(it)


func _resolve_due(team: Unit.Team, half: bool) -> void:
	var due: Array[Intent] = []
	for it: Intent in battle.intents:
		var owner: Unit = battle.unit(it.owner_id)
		var it_team: Unit.Team = Unit.Team.MONSTERS if it.canal else (owner.team if owner != null else team)
		if (owner == null and not it.canal) or it_team != team:
			continue
		var ready: bool
		if half:
			ready = it.snap and it.due_bell == battle.bell_index
		else:
			ready = (not it.snap and it.due_bell <= battle.bell_index) or (it.snap and it.due_bell < battle.bell_index)
		if ready:
			due.append(it)
	due.sort_custom(func(a: Intent, b: Intent) -> bool:
		if battle._night5.rhythm_on():
			return battle._night5.empower_first(a, b)
		return a.order < b.order if a.declared_tick == b.declared_tick else a.declared_tick < b.declared_tick)
	for it: Intent in due:
		if battle.intents.has(it):
			battle._intents._resolve_intent(it)


func _resolve_intent(it: Intent) -> void:
	battle.intents.erase(it)
	var owner: Unit = battle.unit(it.owner_id)
	if not it.canal and (owner == null or not owner.alive):
		battle._emit(battle.T.TELEGRAPH_CANCELLED, it.owner_id, -1, it.uid, &"owner died")
		return
	var hexes: Array[Vector2i] = battle.intent_hexes(it)
	var enrage: int = 0
	var flock: StatusData = null
	if owner != null:
		enrage = owner.enrage
		owner.enrage = 0
		flock = battle._movement._flock(owner)
		if owner.hero != null and owner.hero.held_by == it.uid:
			battle._damage._release_hold(owner)
	var e: BattleEvent = battle._emit(battle.T.TELEGRAPH_RESOLVED, owner.id if owner != null else -1, -1, it.uid, it.data.id, "")
	e.hexes = hexes
	if it.data.projectile_range > 0 and owner != null and (owner.on_board() or it.data.from_edge):
		# A rolling shot (projectiles 4.5): its hit comes when it meets a unit.
		if it.data.from_edge:
			battle._projectiles.launch_from_edge(owner, it, it.damage + enrage)
		else:
			battle._projectiles.launch_monster(owner, it, it.damage + enrage)
		battle._intents.runner.on_resolved(owner, it)
		return
	if it.data.charge_range > 0 and owner != null and owner.on_board():
		battle._intents._resolve_charge(owner, it, it.damage + enrage)
		if it.data.lay_terrain != &"":
			battle._intents._lay_intent_terrain(owner, it, hexes)
		battle._intents.runner.on_resolved(owner, it)
		return
	if it.data.grant_guard != null and owner != null and owner.on_board():
		battle._intents._grant_guard(owner, it)
		if it.data.offsets.is_empty():
			battle._intents.runner.on_resolved(owner, it)
			return
	var victims: Array[Unit] = []
	if it.self_hit_percent > 0 and owner != null and owner.on_board():
		victims.append(owner)
	else:
		for h: Vector2i in hexes:
			var v: Unit = battle.board.unit_at(h)
			if v != null and v != owner and v.on_board() and not (it.data.spares_allies and v.team == owner.team):
				victims.append(v)
	var prev: StringName = battle._card_override
	for v: Unit in victims:
		var credit: int = owner.id if owner != null else -1
		battle._card_override = prev
		if owner != null and owner.kind == Unit.Kind.SUMMON:
			credit = owner.owner_id
			battle._card_override = owner.summon_card
		elif owner != null and owner.is_hero():
			# A hero's own intent (Half-Drowned take-hold) is that hero's hit.
			credit = owner.id
		elif v.team == Unit.Team.MONSTERS:
			credit = it.redirected_by
			if credit >= 0:
				battle._card_override = it.redirect_card
		var dmg: int = it.damage + enrage
		if flock != null and flock.flock_damage > 0:
			dmg = flock.flock_damage
		if loud_bell and owner != null and owner.kind == Unit.Kind.SUMMON and dmg > 0:
			dmg += battle.rules.loud_bell_summon_damage
		if v.team == Unit.Team.MONSTERS:
			dmg += it.bonus_vs_monsters
			if it.reward_faces > 0 and it.redirected_by >= 0:
				var rh: Unit = battle.unit(it.redirected_by)
				if rh != null and rh.hero != null and rh.alive:
					battle._dice.add_force_faces(rh, it.reward_faces, 2)
				it.reward_faces = 0
			if it.self_hit_percent > 0 and v == owner:
				dmg = dmg * it.self_hit_percent / 100
		var lost: int = battle._deal_damage(owner, v, dmg, credit, false, it.data.id)
		if owner != null and owner.team == Unit.Team.MONSTERS and v.team == Unit.Team.MONSTERS and lost >= 0 and it.damage > 0:
			battle._damage._turnabout()
		if it.data.status != &"" and v.on_board():
			var st: int = flock.flock_status_stacks if flock != null and flock.flock_status_stacks > 0 else it.data.status_stacks
			if owner != null:
				st = maxi(st, owner.nibble_stacks)
			battle._apply_status(v, battle.rules.status(it.data.status), st, battle.unit(credit) if credit >= 0 else owner)
		if it.push > 0 and it.data.push_turn == 0 and v.on_board() and owner != null and v != owner:
			var dir: int = battle._intents._strike_dir(it, owner, v) if it.data.anchor == IntentData.Anchor.AIMED else HexCoord.direction_between(owner.hex, v.hex)
			battle._push(v, dir, it.push, credit)
		if it.data.pull > 0 and v.on_board() and owner != null and owner.on_board():
			battle._intents._pull_hit(owner, v, it.data.pull)
		if it.data.exposes and v.is_hero() and v.on_board():
			battle._intents._expose_hit(owner, v)
	battle._card_override = prev
	if it.redirected_by >= 0 and owner != null:
		var redirector: Unit = battle.unit(it.redirected_by)
		if redirector != null and redirector.hero != null and redirector.alive and redirector.hero.class_data != null:
			var heal: int = redirector.hero.class_data.redirect_heal
			if heal > 0:
				battle._damage._heal(redirector, heal, redirector)
	var actor: int = owner.id if owner != null else -1
	if it.self_hit_percent <= 0:
		for h: Vector2i in hexes:
			if battle.board.is_building(h):
				battle._spawning._damage_building(h, it.damage + enrage, actor, it.data.id)
	if it.data.lay_terrain != &"":
		battle._intents._lay_intent_terrain(owner, it, hexes)
	if owner != null and owner.alive and owner.on_board():
		battle._spawning.clump_on_hit(owner, it, victims)
	if it.snap and owner != null and owner.alive and owner.enemy != null:
		var g: GuardData = battle._spawning._active_guard(owner, GuardData.Kind.RIPOSTE)
		if g != null and g.when == GuardData.When.AFTER_SNAP:
			owner.riposte_due = true
	if owner != null and owner.alive and owner.enemy != null and victims.is_empty():
		var miss: GuardData = battle._spawning._active_guard(owner, GuardData.Kind.RIPOSTE)
		if miss != null and miss.when == GuardData.When.AFTER_MISS:
			owner.riposte_due = true
	if owner != null and owner.alive and owner.on_board() and it.data.leap:
		battle._intents.runner.land(owner, it)
	if owner != null and owner.alive:
		battle._intents.runner.on_resolved(owner, it)
	battle._night3.after_intent(it, victims)
	battle._night5.after_resolve(it, owner, victims)


# --- Monster and summon behaviour (core rules 16.6) -------------------------

func _blocks_own_move(u: Unit) -> bool:
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_own_movement:
			return true
	return false


func _monster_act(m: Unit) -> void:
	battle._intents._execute_act(m, battle._intents._plan_act(m, battle.bell_index, not battle.live_intents_of(m).is_empty(), m.riposte_due))


## Fine Print's look at the next Bell: intents that resolve before monsters
## act are already gone, and a Snap that resolves first can owe Riposte.
func _preview_plan(m: Unit) -> Battle.ActPlan:
	var blocked: bool = false
	var due: bool = m.riposte_due
	var g: GuardData = battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE)
	for it: Intent in battle.live_intents_of(m):
		if battle._intents._still_live_at_next_act(it):
			blocked = true
		elif it.snap and g != null and g.when == GuardData.When.AFTER_SNAP:
			due = true
	return battle._intents._plan_act(m, battle.bell_index + 1, blocked, due)


## True when `it` would still be live at the start of the next Bell's
## monster action (after that Bell resolves what is due, and after the
## half-Bell in between resolves a Snap).
func _still_live_at_next_act(it: Intent) -> bool:
	if it.due_tick >= 0:
		return it.due_tick > battle.next_bell_tick
	var next_bell: int = battle.bell_index + 1
	if it.snap:
		return it.due_bell >= next_bell
	return it.due_bell > next_bell


func _to_planned(m: Unit, act: Battle.ActPlan) -> PlannedIntent:
	var p: PlannedIntent = PlannedIntent.new()
	p.monster_id = m.id
	p.data = act.data
	p.facing = posmod(act.facing + m.status_sum(&"rotates_declared_steps"), 6)
	p.stand_hex = act.move_to
	p.damage = battle.monster_intent_damage(act.data.damage, m)
	p.push = act.data.push
	p.snap = act.snap
	for h: Vector2i in act.marked:
		p.marked_hexes.append(h)
	return p


func _execute_act(m: Unit, act: Battle.ActPlan) -> void:
	if act == null:
		return
	if act.routine_act:
		battle._intents.runner.execute(m, act)
		return
	if act.riposte and not act.moves:
		battle._raise_riposte(m, battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE))
		return
	if act.snap and act.declare and not act.moves:
		m.last_snap_bell = battle.bell_index
		battle._declare(m, act.data, act.facing, [], true)
		return
	if act.moves:
		battle._intents._monster_move(m, act.move_to, act.through_butter)
	if not m.on_board():
		return
	if act.riposte:
		m.facing = act.facing
		battle._raise_riposte(m, battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE))
		return
	if not act.declare:
		return
	battle._declare(m, act.data, act.facing, act.marked, act.snap)
	if act.flip_alternate:
		m.alternate_next = not m.alternate_next


## The move and declaration `m` would make on Bell `act_bell`. `blocked`
## means a live intent already stops it. Returns null when it would do nothing.
func _plan_act(m: Unit, act_bell: int, blocked: bool, riposte_due: bool) -> Battle.ActPlan:
	if blocked or m.enemy == null or m.kneeling or m.off_board:
		return null
	var targets: Array[Unit] = []
	for u: Unit in battle.heroes():
		if u.active():
			targets.append(u)
	battle._night5.add_targets(targets)
	if targets.is_empty():
		return null
	# Pungent Rind: a taunting hero nearby takes the aimed or single-target
	# intent when the monster can reach them; otherwise it declares as normal.
	var taunter: Unit = battle._effects.taunter_for(m)
	if taunter != null and targets.has(taunter):
		var only: Array[Unit] = [taunter]
		if battle._intents.runner.has_routines(m):
			return battle._intents._night5_plan(m, battle._night3.adjust_plan(m, battle._intents.runner.plan(m, act_bell, only, riposte_due)))
		var pulled: Battle.ActPlan = _plan_act_for(m, act_bell, riposte_due, only)
		if pulled != null and _plan_covers(m, pulled, taunter):
			return battle._intents._night5_plan(m, battle._night3.adjust_plan(m, pulled))
	var planned: Battle.ActPlan = null
	if battle._intents.runner.has_routines(m):
		planned = battle._night3.adjust_plan(m, battle._intents.runner.plan(m, act_bell, targets, riposte_due))
	else:
		planned = battle._night3.adjust_plan(m, _plan_act_for(m, act_bell, riposte_due, targets))
	return battle._intents._night5_plan(m, planned)


## Whether `act` declares an aimed or single-target intent that covers `h`.
func _plan_covers(m: Unit, act: Battle.ActPlan, h: Unit) -> bool:
	if not act.declare or act.data == null:
		return false
	if act.data.anchor == IntentData.Anchor.AIMED:
		var raw: Array[Vector2i] = []
		for o: Vector2i in act.data.offsets:
			raw.append(act.move_to + HexCoord.rotate_v(o, act.facing))
		return battle._intents._aimed_hexes(act.move_to, raw).has(h.hex)
	return act.data.centre_on_hero and act.marked.has(h.hex)


func _plan_act_for(m: Unit, act_bell: int, riposte_due: bool, targets: Array[Unit]) -> Battle.ActPlan:
	var act: Battle.ActPlan = Battle.ActPlan.new()
	act.move_to = m.hex
	if riposte_due:
		act.riposte = true
		return act
	var snap: IntentData = battle._spawning._active_snap(m)
	if snap != null and act_bell - m.last_snap_bell >= battle.rules.snap_every_bells:
		var adj: Unit = null
		for u: Unit in targets:
			if HexCoord.distance_v(u.hex, m.hex) == 1 and (adj == null or u.hp < adj.hp):
				adj = u
		if adj != null:
			act.declare = true
			act.snap = true
			act.data = snap
			act.facing = HexCoord.direction_between(m.hex, adj.hex)
			return act
	var own_steps: int = 0 if battle._intents._blocks_own_move(m) else m.move
	var reach: Dictionary[Vector2i, int] = battle.board.reachable(m, own_steps, true)
	# Monsters avoid butter unless it is the only way to get closer to a hero.
	var through_butter: bool = false
	if not battle.board.butter.is_empty() and own_steps > 0:
		var now_d: int = HexCoord.distance_v(m.hex, battle._intents._nearest(m.hex, targets).hex)
		var safe_hex: Vector2i = battle._intents._toward(reach, targets)
		if HexCoord.distance_v(safe_hex, battle._intents._nearest(safe_hex, targets).hex) >= now_d:
			var full: Dictionary[Vector2i, int] = battle.board.reachable(m, own_steps)
			var bold_hex: Vector2i = battle._intents._toward(full, targets)
			if HexCoord.distance_v(bold_hex, battle._intents._nearest(bold_hex, targets).hex) < now_d:
				reach = full
				through_butter = true
	act.through_butter = through_butter
	reach = battle._intents.runner.limit_hexes(m, reach, targets)
	var main: IntentData = battle._spawning._active_intent(m)
	var alt: IntentData = battle._spawning._active_alternate(m)
	var data: IntentData = main
	var alternating: bool = alt != null
	if alternating and m.alternate_next:
		data = alt
	var marked_choice: Array = []
	if data.anchor == IntentData.Anchor.MARKED:
		marked_choice = battle._intents._marked_plan(m, data, reach, targets)
		if marked_choice.is_empty() and data != main:
			# No hero in range of the alternate: use the main intent this Bell.
			data = main
			alternating = false
	if data.anchor == IntentData.Anchor.AIMED:
		var best_hex: Vector2i = m.hex
		var best_face: int = -1
		var best_hp: int = 1000000
		var best_steps: int = 1000000
		for dest: Vector2i in reach:
			var steps: int = reach[dest]
			for f: int in 6:
				var raw: Array[Vector2i] = []
				for o: Vector2i in data.offsets:
					raw.append(dest + HexCoord.rotate_v(o, f))
				for h: Vector2i in battle._intents._aimed_hexes(dest, raw):
					var v: Unit = battle.board.unit_at(h)
					if v == null or v == m or not targets.has(v):
						continue
					if v.hp < best_hp or (v.hp == best_hp and steps < best_steps):
						best_hp = v.hp
						best_steps = steps
						best_hex = dest
						best_face = f
		act.moves = true
		var riposte: GuardData = battle._spawning._active_guard(m, GuardData.Kind.RIPOSTE)
		if best_face < 0:
			best_hex = battle._intents._toward(reach, targets)
			best_face = HexCoord.direction_between(best_hex, battle._intents._nearest(best_hex, targets).hex)
			if riposte != null and riposte.when == GuardData.When.NO_HERO_IN_REACH:
				# No hero in reach: close in and take Riposte instead of an intent.
				act.move_to = best_hex
				act.facing = best_face
				act.riposte = true
				return act
		act.move_to = best_hex
		act.declare = true
		act.data = data
		act.facing = best_face
		act.flip_alternate = alternating
		act.strike_facings = battle._intents._extra_swings(act.move_to, data, act.facing, targets)
		return act
	if marked_choice.is_empty():
		marked_choice = battle._intents._marked_plan(m, data, reach, targets)
	act.moves = true
	var best_hex_m: Vector2i = m.hex
	var best_center: Vector2i = m.hex
	if marked_choice.is_empty():
		best_hex_m = battle._intents._toward(reach, targets)
		var near: Unit = battle._intents._nearest(best_hex_m, targets)
		best_center = near.hex
		var guard_n: int = 0
		while HexCoord.distance_v(best_center, best_hex_m) > data.marked_range and guard_n < 32:
			best_center += HexCoord.DIRECTIONS[HexCoord.direction_between(best_center, best_hex_m)]
			guard_n += 1
	else:
		best_hex_m = marked_choice[0]
		best_center = marked_choice[1]
	act.move_to = best_hex_m
	act.declare = true
	act.data = data
	act.facing = 0
	for o: Vector2i in battle._spawning.scaled_offsets(data):
		act.marked.append(best_center + o)
	act.flip_alternate = alternating
	return act


## Best placement of a marked intent: [hex to move to, centre], or [] when it
## covers no hero. Ties break toward buildings (more building hexes, then
## fewer steps). `centre_on_hero` centres it on a hero.
func _marked_plan(m: Unit, data: IntentData, reach: Dictionary[Vector2i, int], targets: Array[Unit], avoid: Array[Unit] = []) -> Array:
	var taken: Array[Unit] = []
	for u: Unit in avoid:
		if not taken.has(u):
			taken.append(u)
	var centres: Array[Vector2i] = []
	if data.centre_on_hero:
		for u: Unit in targets:
			if not taken.has(u):
				centres.append(u.hex)
	else:
		centres = battle.board.hexes()
	var best_hex: Vector2i = m.hex
	var best_center: Vector2i = m.hex
	var best_count: int = 0
	var best_buildings: int = 0
	var best_steps: int = 1000000
	for dest: Vector2i in reach:
		var steps: int = reach[dest]
		for c: Vector2i in centres:
			if HexCoord.distance_v(c, dest) > data.marked_range:
				continue
			var count: int = 0
			var covered: int = 0
			for o: Vector2i in battle._spawning.scaled_offsets(data):
				var hex: Vector2i = c + o
				var v: Unit = battle.board.unit_at(hex)
				if v != null and targets.has(v):
					if taken.has(v):
						count = -1000
					count += 1
				elif battle.board.is_building(hex):
					covered += 1
			var better: bool = count > best_count
			if not better and count == best_count and count > 0:
				better = covered > best_buildings or (covered == best_buildings and steps < best_steps)
			if better:
				best_count = count
				best_buildings = covered
				best_steps = steps
				best_hex = dest
				best_center = c
	if best_count <= 0:
		return []
	return [best_hex, best_center]


func _nearest(from: Vector2i, candidates: Array[Unit]) -> Unit:
	var best: Unit = null
	var best_d: int = 1000000
	for u: Unit in candidates:
		var d: int = HexCoord.distance_v(from, u.hex)
		if d < best_d:
			best_d = d
			best = u
	return best


## Reachable hex closest to any candidate (ties: fewer steps, BFS order).
func _toward(reach: Dictionary[Vector2i, int], candidates: Array[Unit]) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var best_d: int = 1000000
	var best_steps: int = 1000000
	for h: Vector2i in reach:
		var near: Unit = battle._intents._nearest(h, candidates)
		var d: int = HexCoord.distance_v(h, near.hex)
		if d < best_d or (d == best_d and reach[h] < best_steps):
			best_d = d
			best_steps = reach[h]
			best = h
	return best


## Walks `m` to `to` hex by hex along a shortest path; entering butter hands
## the movement over to a skid (monsters) or glide (summons).
func _monster_move(m: Unit, to: Vector2i, through_butter: bool = false) -> void:
	battle._movement._reel_in(m)
	if not m.on_board() or to == m.hex:
		return
	if m.canal_bound and not battle.board.is_water(to):
		return
	if battle.board.butter.is_empty():
		battle._movement._move(m, to)
		return
	battle.board.reachable(m, maxi(m.move, HexCoord.distance_v(m.hex, to)), not through_butter and m.team == Unit.Team.MONSTERS)
	var path: Array[Vector2i] = battle.board.path_to(to)
	if path.is_empty():
		battle._movement._move(m, to)
		return
	var from: Vector2i = m.hex
	for h: Vector2i in path:
		if m.canal_bound and not battle.board.is_water(h):
			break
		var dir: int = HexCoord.direction_between(m.hex, h)
		battle.board.place(m, h)
		if battle.board.butter.has(h):
			var e: BattleEvent = battle._emit(battle.T.MOVED, m.id, -1, HexCoord.distance_v(from, h))
			e.hex = h
			battle._movement._enter_butter(m, dir, -1)
			battle._movement._reel_in(m)
			return
	if m.hex == from:
		battle._movement._reel_in(m)
		return
	var e2: BattleEvent = battle._emit(battle.T.MOVED, m.id, -1, HexCoord.distance_v(from, m.hex))
	e2.hex = m.hex
	battle._movement._terrain_enter(m)
	battle._movement._reel_in(m)


func _pull_hit(owner: Unit, target: Unit, hexes: int) -> void:
	var e: EffectData = EffectData.new()
	e.kind = EffectData.Kind.PULL
	e.amount = hexes
	EffectRegistry.apply(battle, e, owner, target, null)


func _expose_hit(owner: Unit, target: Unit) -> void:
	var e: EffectData = EffectData.new()
	e.kind = EffectData.Kind.APPLY_STATUS
	e.amount = 1
	e.status = &"exposed"
	EffectRegistry.apply(battle, e, owner, target, null)


## `owner` null declares for the canal (Leviathan Surge).
func _declare(owner: Unit, data: IntentData, facing: int, marked: Array[Vector2i], snap: bool) -> void:
	var it: Intent = Intent.new()
	it.uid = battle._next_uid
	battle._next_uid += 1
	it.canal = owner == null
	it.owner_id = owner.id if owner != null else -1
	it.data = data
	battle._order_counter += 1
	it.order = battle._order_counter
	it.declared_tick = battle.tick
	it.declared_bell = battle.bell_index
	it.snap = snap or data.speed == IntentData.Speed.SNAP
	if it.snap:
		it.due_bell = battle.bell_index
	elif data.speed == IntentData.Speed.SLOW:
		it.due_bell = battle.bell_index + battle.rules.slow_delay_bells
	else:
		it.due_bell = battle.bell_index + battle.rules.standard_delay_bells
	it.facing = posmod(facing + (owner.status_sum(&"rotates_declared_steps") if owner != null else 0), 6)
	it.marked_hexes = marked
	if owner != null and owner.enemy != null and owner.enemy.ink_aim and data.anchor == IntentData.Anchor.AIMED:
		it.facing = _ink_facing(owner, it)
	if owner != null and data.anchor == IntentData.Anchor.AIMED:
		var pool: Array[Unit] = []
		var foes: Array[Unit] = battle.monsters()
		if owner.team == Unit.Team.MONSTERS:
			foes = battle.heroes()
		for foe: Unit in foes:
			if foe.active() and foe.on_board() and foe != owner:
				pool.append(foe)
		it.strike_facings = _extra_swings(owner.hex, data, it.facing, pool)
	it.damage = battle.monster_intent_damage(data.damage, owner)
	it.push = data.push
	battle.intents.append(it)
	battle._night5.after_declare(owner, data)
	var detail: String = it.speed_name()
	if data.leap:
		detail += ",leap"
	if owner != null and owner.routine != null and not owner.routine.steps.is_empty():
		detail += ",step %d/%d" % [owner.routine_step + 1, owner.routine.steps.size()]
	var e: BattleEvent = battle._emit(battle.T.TELEGRAPH_STARTED, it.owner_id, -1, it.damage, data.id, detail)
	e.hexes = it.hexes(owner.hex if owner != null else Vector2i.ZERO)


## Inked: if the aimed intent covers no hero, rotate it once to a facing that does.
func _ink_facing(owner: Unit, it: Intent) -> int:
	if _covers_hero(owner, it):
		return it.facing
	var start: int = it.facing
	for step: int in range(1, 6):
		it.facing = posmod(start + step, 6)
		if _covers_hero(owner, it):
			return it.facing
	it.facing = start
	return start


func _covers_hero(_owner: Unit, it: Intent) -> bool:
	var hexes: Array[Vector2i] = intent_hexes(it)
	for h: Unit in battle.heroes():
		if h.active() and h.on_board() and hexes.has(h.hex):
			return true
	return false



## declares its Surge intent centred on each hero.
func _leviathan_surge() -> void:
	var data: IntentData = battle.rules.surge_intent
	var enc: EncounterData = battle.setup.encounter
	if enc == null or not enc.leviathan_surge:
		return
	if data == null or battle.rules.surge_every_bells <= 0:
		return
	if battle.bell_index <= 0 or battle.bell_index % battle.rules.surge_every_bells != 0:
		return
	for u: Unit in battle.heroes():
		if not u.active():
			continue
		var hexes: Array[Vector2i] = []
		for o: Vector2i in data.offsets:
			hexes.append(u.hex + o)
		battle._declare(null, data, 0, hexes, false)


func _summon_act(v: Unit) -> void:
	if v.citizen or v.destroy_target or v.tuning_shift != 0.0:
		return
	var foes: Array[Unit] = battle.monsters()
	if foes.is_empty():
		return
	if v.move > 0 and battle.live_intents_of(v).is_empty() and not battle._intents._blocks_own_move(v):
		var lead: Array[Unit] = _flock_leader(v)
		battle._intents._monster_move(v, battle._intents._toward(battle.board.reachable(v, v.move), foes if lead.is_empty() else lead))
	battle._intents._summon_declare(v)


## Night 5: support intents declare with no target, Call the Deep marks two
## street hexes, and a singer over the Detune cap waits.
func _night5_plan(m: Unit, act: Battle.ActPlan) -> Battle.ActPlan:
	if act == null or not battle._night5.rhythm_on():
		return act
	var data: IntentData = act.data
	if data == null:
		var main: IntentData = battle._spawning._active_intent(m)
		var alt: IntentData = battle._spawning._active_alternate(m)
		data = alt if alt != null and m.alternate_next else main
	if data != null and data.support and not act.declare and battle.live_intents_of(m).is_empty():
		act.declare = true
		act.data = data
	if act.declare and act.data != null and not battle._night5.may_declare(m, act.data):
		act.declare = false
	if act.declare and act.data != null and act.data.spawn_enemy != null:
		act.marked = battle._night5.call_marks(m)
		if act.marked.is_empty():
			act.declare = false
	return act


## Bellwether: another summon of the same owner and kind carrying a status
## that leads the flock, as a one-unit list; empty when there is none.
func _flock_leader(v: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for w: Unit in battle.units:
		if w == v or not w.alive or w.kind != Unit.Kind.SUMMON or w.owner_id != v.owner_id or w.summon != v.summon:
			continue
		for inst: StatusInstance in w.statuses.values():
			if inst.data.leads_flock:
				out.append(w)
				return out
	return out


func _summon_declare(v: Unit) -> void:
	var data: IntentData = v.summon.intent
	if data == null or not battle.live_intents_of(v).is_empty():
		return
	var best_face: int = -1
	var best_hp: int = 1000000
	for f: int in 6:
		for o: Vector2i in data.offsets:
			var t: Unit = battle.board.unit_at(v.hex + HexCoord.rotate_v(o, f))
			if t != null and t.team == Unit.Team.MONSTERS and t.alive and t.hp < best_hp:
				best_hp = t.hp
				best_face = f
	if best_face >= 0:
		battle._declare(v, data, best_face, [], false)
