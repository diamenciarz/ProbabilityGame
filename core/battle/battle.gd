class_name Battle
extends RefCounted
## One fight, as a pure deterministic simulation (core rules 1 to 13).
##
## Commands go in through submit(), stamped with the tick they resolve on.
## step() advances the master clock by one tick and appends BattleEvents to
## `events`. The same setup (including seed) and the same command list always
## give the same event log.

const T := BattleEvent.Type

var rules: RulesData
var setup: BattleSetup
var rng: SimRng
## The master clock. Pausing it freezes every timer in the fight.
var clock: SimClock
var board: Board
var units: Array[Unit] = []
var intents: Array[Intent] = []
var events: Array[BattleEvent] = []
var ended: bool = false
## "win", "loss" or "timeout" once ended.
var outcome: String = ""
var bell_index: int = -1
var next_bell_tick: int = 0
var half_bell_tick: int = -1
var last_bell_tick: int = 0
## Ticks the resume countdown still has to run (clock stays frozen meanwhile).
var resume_countdown: int = 0
## step() calls made while paused, for reporting.
var paused_steps: int = 0

## Fight-wide numbers after Fathom and modifiers.
var bell_ticks: int = 120
var half_ticks: int = 60
var face_life_ticks: int = 240
var backlash_damage: int = 1
var friendly_percent: int = 100
var no_harmful_ally_status: bool = false
var no_revive: bool = false
var revive_ticks: int = 60
var revive_hp: int = 6
var undamaged_heal: int = 0
var wellspring_count: int = 2
var intent_damage_bonus: int = 0
var max_ticks: int = 9000
var threat_budget: int = 0
var reward_percent: int = 100
var monster_damage_dealt: int = 0
var monsters_killed: int = 0
## Building hexes at the start, and how many have fallen.
var buildings_at_start: int = 0
var buildings_fallen: int = 0
## Canal-born adds that sank when a boss died. Not counted as killed.
var monsters_fled: int = 0
## Phase 3 of a boss: wellsprings no longer surface adds.
var wellsprings_sealed: bool = false
## Add-budget share per boss phase, parallel to EnemyData.phases.
var _add_shares: Array[int] = []
var combos_fired: int = 0
var combos_fizzled: int = 0
var skids: int = 0
var skid_collisions: int = 0

var tick: int:
	get:
		return clock.tick

var _by_id: Dictionary[int, Unit] = {}
var _pending: Array[BattleCommand] = []
var _seq: int = 0
var _next_id: int = 1
var _next_uid: int = 1
var _status_order: int = 0
var _order_counter: int = 0
var _spawn_queue: Array[Spawn] = []
var _bubbling: Array[Spawn] = []
var _ws_cursor: int = 0
var _butter_seq: int = 0
## Monster id -> (hero id, tick) of the last card hit, for Duet.
var _last_card_hit: Dictionary[int, Vector2i] = {}
var _vent_status: StatusData


## Card being resolved and its player's state, for per-card stats.
var _card_in_play: StringName = &""
var _card_hero: HeroState
## Card credited for everything that happens while an indirect cause
## resolves (a vent, a redirected intent, a summon's intent, a skid on
## butter). AUTO_CARD when none.
var _card_override: StringName = AUTO_CARD
## Set by _resolve_card: false when the card came from its own play.
var _resolved_indirect: bool = false
## True while Binding Contract passes damage on (no chains).
var _sharing: bool = false
## Stack sources of the primer a combo consumed, while its effects resolve.
var _combo_primer: Array[Array] = []

## Card argument meaning "work out the card from the context".
const AUTO_CARD: StringName = &"<auto>"


## Part of one hit credited to a hero and card other than the hit's own
## (an Exposed bonus, a gate's extra Bump damage).
class Share:
	var credit: int = -1
	var card: StringName = &""
	var amount: int = 0
	var indirect: bool = true

	func _init(p_credit: int, p_card: StringName, p_amount: int, p_indirect: bool = true) -> void:
		credit = p_credit
		card = p_card
		amount = p_amount
		indirect = p_indirect


class Spawn:
	var bell: int = 0
	var enemy: EnemyData
	var hex: Vector2i = Vector2i.ZERO


## A live monster intent that would hit a hero, as it was before a card resolved.
class ThreatSnapshot:
	var intent: Intent
	var due_bell: int = 0
	var facing: int = 0
	var heroes: Array[int] = []


## What one monster will do when it acts: the choice _monster_act executes,
## and the choice Fine Print shows for the next Bell.
class ActPlan:
	var moves: bool = false
	var move_to: Vector2i = Vector2i.ZERO
	var through_butter: bool = false
	var declare: bool = false
	var riposte: bool = false
	var data: IntentData
	var facing: int = 0
	var marked: Array[Vector2i] = []
	var snap: bool = false
	var flip_alternate: bool = false


class PlayContext:
	var damage_bonus: int = 0
	var push_bonus: int = 0
	var area_bonus: int = 0
	var bells_bonus: int = 0
	var summon_hp_bonus: int = 0
	## Element of the first filled Essence socket (Simmer's cauldron).
	var socket_element: StringName = &""
	## Element of every filled Essence socket, in socket order.
	var socket_elements: Array[StringName] = []
	## Chosen option of the card (Adjust the Odds).
	var option: int = 0
	## Extra coin tosses (Double or Nothing's Star).
	var tosses: int = 0
	## Extra stacks of a placed object's Bump status.
	var bump_stacks: int = 0
	var rotation_up_to: int = 0
	## Volley percent for this card's damage and healing (core rules 13).
	var volley_percent: int = 100
	var elements: Array[StringName] = []
	var extra: Array[EffectData] = []
	var self_extra: Array[EffectData] = []
	var rite_status: StatusData
	var direction: int = -1
	var hex: Vector2i = Vector2i.ZERO
	var hexes: Array[Vector2i] = []
	var lunge_to: Vector2i = Vector2i.ZERO
	var lunge: bool = false
	var error: String = ""


func _init(p_setup: BattleSetup) -> void:
	setup = p_setup
	rules = setup.rules
	rng = SimRng.new(setup.rng_seed)
	clock = SimClock.new(rules.tick_rate)
	for s: StatusData in _all_statuses():
		if s.vent_at_stacks > 0:
			_vent_status = s
			break
	_apply_party_settings()
	var n: int = setup.heroes.size()
	var arenas: Array[ArenaData] = setup.encounter.arenas
	board = Board.new(arenas[mini(n, arenas.size()) - 1])
	board.arm_buildings(rules.building_hp)
	buildings_at_start = board.building_hexes().size()
	for i: int in n:
		_spawn_hero(setup.heroes[i], i)
	_build_encounter()
	_emit(T.BATTLE_STARTED, -1, -1, n, setup.encounter.id)
	for u: Unit in heroes():
		_refill_hands(u)


# --- Public API -------------------------------------------------------------

## Queues a command. Pause and resume act at once; anything else is rejected
## while the clock is paused.
func submit(cmd: BattleCommand) -> void:
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		_handle_pause(cmd)
		return
	if clock.paused:
		_reject(cmd, "paused")
		return
	if ended:
		_reject(cmd, "ended")
		return
	cmd.seq = _seq
	_seq += 1
	if cmd.tick < tick:
		cmd.tick = tick
	_pending.append(cmd)


## Runs one tick. While paused only the resume countdown moves.
func step() -> void:
	if ended:
		return
	if clock.paused:
		paused_steps += 1
		if resume_countdown > 0:
			resume_countdown -= 1
			if resume_countdown == 0:
				clock.resume()
				_emit(T.RESUMED)
		return
	var t: int = tick
	_advance_clocks(t)
	_resolve_commands(t)
	_update_channels(t)
	if t == next_bell_tick:
		_ring_bell(t)
	elif t == half_bell_tick:
		_half_bell(t)
	_check_end(t)
	clock.step()


func run_ticks(count: int) -> void:
	for i: int in count:
		if ended:
			return
		step()


func unit(id: int) -> Unit:
	return _by_id.get(id, null)


func heroes() -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in units:
		if u.is_hero():
			out.append(u)
	return out


func monsters() -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in units:
		if u.kind == Unit.Kind.MONSTER and u.alive:
			out.append(u)
	return out


func live_intents_of(u: Unit) -> Array[Intent]:
	var out: Array[Intent] = []
	for it: Intent in intents:
		if it.owner_id == u.id:
			out.append(it)
	return out


## True for an intent that threatens heroes: a monster's or the canal's.
func hostile(it: Intent) -> bool:
	if it.canal:
		return true
	var owner: Unit = unit(it.owner_id)
	return owner != null and owner.team == Unit.Team.MONSTERS


## Live Dread intents covering hero `u` now.
func dread_on(u: Unit) -> Array[Intent]:
	var out: Array[Intent] = []
	for it: Intent in intents:
		if it.data.dread and hostile(it) and intent_hexes(it).has(u.hex):
			out.append(it)
	return out


## Tick an intent will resolve on, assuming no Early Bell.
func intent_due_tick(it: Intent) -> int:
	var bell_tick: int = next_bell_tick + (it.due_bell - bell_index - 1) * bell_ticks
	if it.snap:
		return bell_tick - bell_ticks + half_ticks
	return bell_tick


## Current hexes of an intent.
func intent_hexes(it: Intent) -> Array[Vector2i]:
	if it.canal:
		return it.marked_hexes.duplicate()
	var owner: Unit = unit(it.owner_id)
	var from: Vector2i = owner.hex if owner != null else Vector2i.ZERO
	var hexes: Array[Vector2i] = it.hexes(from)
	if it.data.anchor != IntentData.Anchor.AIMED:
		return hexes
	return _aimed_hexes(from, hexes)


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
				if board.is_building(mid) or board.blocks_line(mid):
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
	var saved: Dictionary[Vector2i, Vector2i] = board.copy_path_parents()
	for m: Unit in monsters():
		if m.enemy == null or HexCoord.distance_v(viewer.hex, m.hex) > range_hexes:
			continue
		var act: ActPlan = _preview_plan(m)
		if act == null or not act.declare:
			continue
		out.append(_to_planned(m, act))
	board.restore_path_parents(saved)
	return out


## Hexes a planned intent would show, with the same line blocking as
## intent_hexes(): a building stops the ray, a wall does not.
func planned_hexes(p: PlannedIntent) -> Array[Vector2i]:
	var hexes: Array[Vector2i] = p.hexes()
	if p.data == null or p.data.anchor != IntentData.Anchor.AIMED:
		return hexes
	return _aimed_hexes(p.stand_hex, hexes)


## Whether `u` could play `card` right now (cooldown, gauge, required sockets).
func can_play(u: Unit, card: CardData) -> bool:
	if u.hero == null or not u.active():
		return false
	if u.hero.hand.find_slot(card.id) < 0:
		return false
	if card.gauge_min > 0 and u.hero.gauge < card.gauge_min:
		return false
	var fills: Array[Face] = _fill_sockets(u, card, PackedInt32Array())
	for i: int in card.sockets.size():
		if card.sockets[i].required and fills[i] == null:
			return false
	return true


## Monsters still waiting to surface, in order.
func pending_spawns() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for s: Spawn in _bubbling:
		out.append(s.enemy)
	for s: Spawn in _spawn_queue:
		out.append(s.enemy)
	return out


## Places a monster directly (scripted encounters and tests).
func spawn_monster(e: EnemyData, h: Vector2i) -> Unit:
	return _spawn_monster(e, h)


## Places `owner`'s summon or object `s` on `h` as a Calls card would
## (scripted fights and tests).
func spawn_summon(owner: Unit, s: SummonData, h: Vector2i) -> Unit:
	var card: CardData = CardData.new()
	card.id = s.id
	card.summon = s
	var ctx: PlayContext = PlayContext.new()
	ctx.hex = h
	return _summon(owner, card, ctx)


## Puts a face straight into a hero's Tray (scripted fights and tests).
func give_face(u: Unit, kind: Face.Kind, pips: int = 0, element: StringName = &"") -> Face:
	var f: Face = Face.new()
	f.kind = kind
	f.pips = pips
	f.element = element
	_add_face(u, f)
	return f


# --- Queries for the view ---------------------------------------------------
# These read state and change none of it (no events, no RNG), so a view or a
# bot can call them at any time without changing what the fight does.

## Why `cmd` would be refused if it resolved now, or "" if it would be
## accepted. Same checks as the command handlers, in the same order.
func check_command(cmd: BattleCommand) -> String:
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		if cmd.player_id != setup.host_player_id:
			return "not host"
		if cmd.type == BattleCommand.Type.PAUSE:
			return "already paused" if clock.paused and resume_countdown == 0 else ""
		return "not paused" if not clock.paused or resume_countdown > 0 else ""
	if clock.paused:
		return "paused"
	if ended:
		return "ended"
	var u: Unit = unit(cmd.actor_id)
	if u == null or u.hero == null or not u.alive:
		return "no such hero"
	if u.hero.downed:
		return "downed"
	if u.hero.ghost and cmd.type != BattleCommand.Type.ROLL_DICE:
		return "ghost"
	match cmd.type:
		BattleCommand.Type.ROLL_DICE:
			return _check_roll(u, cmd)
		BattleCommand.Type.PLAY_CARD:
			return _check_play(u, cmd)
		BattleCommand.Type.STEP:
			if u.hero.class_data.move != null:
				return "class has its own Move"
			if not u.hero.group(&"move").is_ready():
				return "cooldown"
			return "" if _can_step_to(u, cmd.target_hex) else "blocked"
		BattleCommand.Type.MOVE:
			return _plan_move(u, cmd, null).error
		BattleCommand.Type.TAP_FACE:
			return _check_tap(u, cmd)
		BattleCommand.Type.REVIVE:
			var t: Unit = unit(cmd.target_id)
			if no_revive or t == null or t.hero == null or not t.hero.downed or HexCoord.distance_v(u.hex, t.hex) != 1:
				return "cannot revive"
	return ""


func _check_roll(u: Unit, cmd: BattleCommand) -> String:
	var h: HeroState = u.hero
	if not HeroState.DICE_GROUPS.has(cmd.group):
		return "not a dice group"
	if h.ghost and cmd.group != &"satchel":
		return "ghost"
	if not h.group(cmd.group).is_ready():
		return "cooldown"
	var dg: DiceGroupData = h.dice_group_data(cmd.group)
	if dg == null or dg.dice.is_empty():
		return "no dice"
	return ""


func _check_tap(u: Unit, cmd: BattleCommand) -> String:
	var f: Face = u.hero.find_face(cmd.face_uid)
	if f == null:
		return "no such face"
	var as_kind: Face.Kind = cmd.star_as if f.kind == Face.Kind.STAR else f.kind
	if as_kind == Face.Kind.MOTION and u.hero.class_data.move != null:
		return _plan_move(u, cmd, f).error
	if as_kind == Face.Kind.MOTION:
		return "" if _can_step_to(u, cmd.target_hex) else "blocked"
	if as_kind == Face.Kind.WARD:
		return ""
	return "face cannot be tapped"


func _check_play(u: Unit, cmd: BattleCommand) -> String:
	var h: HeroState = u.hero
	var hand: CardHand = h.hand
	var slot: int = cmd.slot if cmd.slot >= 0 else hand.find_slot(cmd.card_id)
	if slot < 0 or slot >= hand.slots.size() or hand.slots[slot] == null:
		return "no such card"
	if not hand.clocks[slot].is_ready():
		return "cooldown"
	var card: CardData = hand.slots[slot]
	if cmd.card_id != &"" and card.id != cmd.card_id:
		return "slot holds another card"
	if card.gauge_min > 0 and h.gauge < card.gauge_min:
		return "gauge"
	var fills: Array[Face] = _fill_sockets(u, card, cmd.face_uids)
	var ctx: PlayContext = PlayContext.new()
	for i: int in card.sockets.size():
		if fills[i] == null:
			if card.sockets[i].required:
				return "needs socket %d" % i
			continue
		ctx.area_bonus += card.sockets[i].bonus_area
	_card_targets(u, card, cmd, ctx, _line_blot(u, card))
	return ctx.error


## A status that turns the hero's next line card (Blot), or null.
func _line_blot(u: Unit, card: CardData) -> StatusInstance:
	if card.target != CardData.Target.LINE:
		return null
	for inst: StatusInstance in u.statuses.values():
		if inst.data.rotates_aimed_steps != 0:
			return inst
	return null


## The hero's Move as it stands now: the class Move from its MoveData, or the
## rules' Step for a class without one. With `face_uid`, the Move paid by
## tapping that Motion face (no cooldown, no other cost).
func move_option(u: Unit, face_uid: int = -1) -> MoveOption:
	var o: MoveOption = MoveOption.new()
	o.face_uid = face_uid
	if u == null or u.hero == null or not u.active():
		o.reason = "cannot act"
		return o
	var h: HeroState = u.hero
	var paid: Face = null
	if face_uid >= 0:
		paid = h.find_face(face_uid)
		if paid == null:
			o.reason = "no such face"
			return o
	var md: MoveData = h.class_data.move
	if md != null:
		o.id = md.id
		o.display_name = md.display_name
		o.description = md.description
		o.is_class_move = true
		o.cost_text = _move_cost_text(md)
		if paid == null and not h.group(&"move").is_ready():
			o.reason = "cooldown"
		elif _blocks_own_move(u):
			o.reason = "cannot move"
		var fills: Array[Face] = _fill_socket_list(u, md.sockets, PackedInt32Array(), paid, false)
		for i: int in md.sockets.size():
			if fills[i] == null and md.sockets[i].required and o.reason.is_empty():
				o.reason = "needs socket %d" % i
		for c: MoveChoice in _move_choices(u, md, _move_bonus(md, fills)):
			if not o.paths.has(c.dest):
				o.destinations.append(c.dest)
				o.paths[c.dest] = c.path
	else:
		o.id = &"step"
		o.display_name = "Step"
		o.description = "Step %d hex to a free hex." % rules.step_distance
		o.cost_text = "%s s cooldown" % str(rules.step_cooldown_seconds)
		if paid == null and not h.group(&"move").is_ready():
			o.reason = "cooldown"
		for c: Vector2i in board.hexes():
			if _can_step_to(u, c):
				o.destinations.append(c)
				o.paths[c] = [c]
	if o.reason.is_empty() and o.destinations.is_empty():
		o.reason = "nowhere to go"
	return o


func _move_cost_text(md: MoveData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if not md.cost_elements.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for el: StringName in md.cost_elements:
			names.append(String(el).capitalize())
		parts.append(" or ".join(names) + " face")
	if md.cost_any_face:
		parts.append("any face")
	if md.cost_star and (not md.cost_elements.is_empty() or md.cost_any_face):
		parts.append("a chosen Star")
	var text: String = ", or ".join(parts)
	var extra: PackedStringArray = PackedStringArray()
	if md.gauge_cost > 0:
		extra.append("%d gauge, or %d HP when short" % [md.gauge_cost, md.hp_cost_if_gauge_short])
	if md.anchor_hp_cost > 0:
		extra.append("the %s loses %d HP" % [String(md.anchor_summon).replace("_", " "), md.anchor_hp_cost])
	if md.anchor_bells_cost > 0:
		extra.append("the %s loses %d Bell" % [String(md.anchor_summon).replace("_", " "), md.anchor_bells_cost])
	if md.costs_satchel_roll:
		extra.append("the Satchel goes on cooldown")
	for d: DrawbackData in md.drawbacks:
		extra.append("%s %d" % [String(DrawbackData.Kind.keys()[d.kind]).capitalize(), d.amount])
	if not extra.is_empty():
		text = "; ".join(extra) if text.is_empty() else text + "; " + "; ".join(extra)
	for d: DrawbackData in md.fallback_drawbacks:
		text += "; else %s %d" % [String(DrawbackData.Kind.keys()[d.kind]).capitalize(), d.amount]
	return text.trim_prefix("; ") + "; %s s cooldown" % str(md.cooldown_seconds)


## The command that makes `u`'s Move to `hex` (class Move, Step, or a tapped
## Motion face).
func move_command(u: Unit, hex: Vector2i, face_uid: int = -1) -> BattleCommand:
	if face_uid >= 0:
		return BattleCommand.tap(tick, u.id, face_uid, hex, Face.Kind.MOTION)
	if u.hero.class_data.move != null:
		return BattleCommand.move(tick, u.id, hex)
	return BattleCommand.step_to(tick, u.id, hex)


## How the card in hand slot `slot` is aimed, and whether it can be played.
func card_targeting(u: Unit, slot: int) -> CardTargeting:
	var t: CardTargeting = CardTargeting.new()
	t.slot = slot
	if u == null or u.hero == null or not u.active():
		t.reason = "cannot act"
		return t
	var hand: CardHand = u.hero.hand
	if slot < 0 or slot >= hand.slots.size() or hand.slots[slot] == null:
		t.reason = "no such card"
		return t
	var card: CardData = hand.slots[slot]
	t.card = card
	if not hand.clocks[slot].is_ready():
		t.reason = "cooldown"
	elif card.gauge_min > 0 and u.hero.gauge < card.gauge_min:
		t.reason = "gauge"
	t.fills = _fill_sockets(u, card, PackedInt32Array())
	var bonus: int = 0
	for i: int in card.sockets.size():
		if t.fills[i] != null:
			bonus += card.sockets[i].bonus_area
		elif card.sockets[i].required and t.reason.is_empty():
			t.reason = "needs socket %d" % i
	var area: int = card.area + bonus
	match card.target:
		CardData.Target.SELF:
			t.pick = CardTargeting.Pick.NONE
			t.area = [[u.hex]]
		CardData.Target.RADIUS, CardData.Target.ADJACENT:
			t.pick = CardTargeting.Pick.NONE
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else area
			var hexes: Array[Vector2i] = []
			for c: Vector2i in board.hexes():
				if c != u.hex and HexCoord.distance_v(u.hex, c) <= rad:
					hexes.append(c)
			t.area = [hexes]
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			t.pick = CardTargeting.Pick.UNIT
			for v: Unit in units:
				if not v.on_board() or HexCoord.distance_v(u.hex, v.hex) > card.range_hexes:
					continue
				if card.target == CardData.Target.UNIT and v == u:
					continue
				if card.target == CardData.Target.ALLY_OR_SELF and v.team != u.team:
					continue
				t.valid_hexes.append(v.hex)
			t.area = [t.valid_hexes.duplicate()]
		CardData.Target.LINE:
			t.pick = CardTargeting.Pick.DIRECTION
			var blot: StatusInstance = _line_blot(u, card)
			for d: int in 6:
				var dir: int = posmod(d + blot.data.rotates_aimed_steps, 6) if blot != null else d
				var line: Array[Vector2i] = board.line(u.hex, dir, area)
				t.area.append(line)
				var first: Vector2i = u.hex + HexCoord.DIRECTIONS[d]
				if not board.is_solid(first):
					t.valid_hexes.append_array(board.line(u.hex, d, maxi(area, 1)))
		CardData.Target.EMPTY_HEX:
			t.pick = CardTargeting.Pick.HEX
			for c: Vector2i in board.hexes():
				if HexCoord.distance_v(u.hex, c) <= card.range_hexes and board.cell(c) == Board.Cell.STREET and board.unit_at(c) == null:
					t.valid_hexes.append(c)
			t.area = [t.valid_hexes.duplicate()]
	return t


## The command that plays slot `slot` aimed at `hex` (ignored when the card
## needs no pick): the unit there, that hex, or the direction towards it.
func play_command(u: Unit, slot: int, hex: Vector2i) -> BattleCommand:
	var card: CardData = u.hero.hand.slots[slot] if slot >= 0 and slot < u.hero.hand.slots.size() else null
	var c: BattleCommand = BattleCommand.play(tick, u.id, card.id if card != null else &"")
	c.slot = slot
	if card == null:
		return c
	match card.target:
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			var v: Unit = board.unit_at(hex)
			c.target_id = v.id if v != null and v.on_board() else -1
		CardData.Target.LINE:
			c.direction = HexCoord.direction_between(u.hex, hex)
		CardData.Target.EMPTY_HEX:
			c.target_hex = hex
	return c


## What playing slot `slot` aimed at `hex` would do right now, for the
## aiming preview (core rules 5.8): the hexes it would hit, the allies it
## would hurt, and what each drawback would cost. Uses the same targeting,
## socket and push code as the play itself. Pure.
func aim_preview(u: Unit, slot: int, hex: Vector2i) -> AimPreview:
	var p: AimPreview = AimPreview.new()
	p.slot = slot
	p.hex = hex
	var t: CardTargeting = card_targeting(u, slot)
	p.card = t.card
	if t.card == null:
		p.reason = t.reason
		return p
	var card: CardData = t.card
	var cmd: BattleCommand = play_command(u, slot, hex)
	p.reason = check_command(cmd)
	# An unlisted target (HEX) leaves the area empty: no hits and no
	# drawback costs, and no index into the area.
	if t.area.is_empty():
		return p
	match t.pick:
		CardTargeting.Pick.NONE:
			p.aimed = true
			p.hit_hexes.assign(t.area[0])
		CardTargeting.Pick.DIRECTION:
			var dir: int = HexCoord.direction_between(u.hex, hex)
			p.aimed = hex != u.hex and t.valid_hexes.has(hex) and dir < t.area.size()
			if p.aimed:
				p.hit_hexes.assign(t.area[dir])
		_:
			p.aimed = t.valid_hexes.has(hex)
			if p.aimed:
				p.hit_hexes.append(hex)
	var fills: Array[Face] = _fill_sockets(u, card, PackedInt32Array())
	var ctx: PlayContext = PlayContext.new()
	for i: int in card.sockets.size():
		if fills[i] != null:
			_apply_socket(u, card.sockets[i], fills[i], ctx)
	var targets: Array[Unit] = []
	var kick_dir: int = -1
	if p.aimed:
		targets = _card_targets(u, card, cmd, ctx, _line_blot(u, card))
		if ctx.error.is_empty():
			kick_dir = _kick_direction(u, card, ctx, targets)
		else:
			targets = []
	for v: Unit in targets:
		if v != u and v.team == u.team and _harms_ally(u, card, ctx, v):
			p.friendly_hexes.append(v.hex)
	for v: Unit in targets:
		var back: int = _reflected(u, card, ctx, v)
		if back > 0:
			p.guard_hexes.append(v.hex)
			p.reflected_damage += back
	for d: DrawbackData in card.drawbacks:
		p.drawbacks.append(_drawback_cost(u, card, slot, d, fills, ctx, targets, p.aimed, kick_dir))
	return p


## Damage a guard on `v` would deal `u` back if the card hit it (core rules
## 6.5): a Riposte parries any hit; a Barnacle shell reflects a hit it absorbs
## whole. Before Volley and status bonuses. Pure.
func _reflected(u: Unit, card: CardData, ctx: PlayContext, v: Unit) -> int:
	if parries(u, v):
		return v.riposte.parry_damage
	if v.shell <= 0 or v.team == u.team or v.shell_guard == null:
		return 0
	var dmg: int = _card_damage(u, card, ctx, v)
	if dmg <= 0 or dmg >= v.shell_guard.break_damage or dmg > v.shell:
		return 0
	return v.shell_guard.reflect_damage


## Whether the card would damage, push or pull ally `v`.
func _harms_ally(u: Unit, card: CardData, ctx: PlayContext, v: Unit) -> bool:
	if friendly_percent > 0 and _card_damage(u, card, ctx, v) > 0:
		return true
	var all: Array[EffectData] = card.effects.duplicate()
	all.append_array(ctx.extra)
	for e: EffectData in all:
		if e.on_self or e.monsters_only or e.allies_only:
			continue
		if e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL or e.kind == EffectData.Kind.DAMAGE_PER_STACK:
			return true
	return false


## Hexes covered by live intents of `u`'s enemies.
func _hostile_hexes(u: Unit) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for it: Intent in intents:
		var owner: Unit = unit(it.owner_id)
		if owner == null or owner.team == u.team:
			continue
		for h: Vector2i in intent_hexes(it):
			out[h] = true
	return out


## What drawback `d` would cost if the card in `slot` were played now
## (core rules 5.8, "Costs nothing when").
func _drawback_cost(u: Unit, card: CardData, slot: int, d: DrawbackData, fills: Array[Face], ctx: PlayContext, targets: Array[Unit], aimed: bool, kick_dir: int) -> AimPreview.DrawbackCost:
	var c: AimPreview.DrawbackCost = AimPreview.DrawbackCost.new()
	c.data = d
	var h: HeroState = u.hero
	match d.kind:
		DrawbackData.Kind.SPOIL:
			var soon: int = tick + rules.seconds_to_ticks(rules.spoil_free_seconds)
			c.free = true
			for f: Face in h.tray:
				if c.spoil_faces.size() >= d.amount:
					break
				if fills.has(f):
					continue
				c.spoil_faces.append(f.uid)
				if f.expires_tick > soon:
					c.free = false
			if c.spoil_faces.is_empty():
				c.text = "Spoil %d: nothing in the Tray to lose." % d.amount
			else:
				c.text = "Spoil %d: discards %d Tray face%s%s." % [d.amount, c.spoil_faces.size(), "" if c.spoil_faces.size() == 1 else "s", " about to expire anyway" if c.free else ""]
		DrawbackData.Kind.JAM:
			var n: int = h.hand.slots.size()
			if n > 0:
				c.jam_slot = (slot + 1) % n
				c.jam_seconds = float(d.amount)
				var need: int = rules.seconds_to_ticks(float(d.amount)) * GroupState.SCALE
				var have: int = h.hand.clocks[c.jam_slot].remaining
				if c.jam_slot == slot:
					have = roundi(card.cooldown_seconds * float(rules.tick_rate) * float(h.cooldown_percent) / 100.0) * GroupState.SCALE
				c.free = have >= need
				c.text = "Jam %d: slot %d %s." % [d.amount, c.jam_slot + 1, "is already locked that long" if c.free else "locks for %d s" % d.amount]
			else:
				c.free = true
				c.text = "Jam %d: no slot to lock." % d.amount
		DrawbackData.Kind.ENRAGE:
			var hit: int = 0
			for v: Unit in targets:
				if v.team != Unit.Team.MONSTERS or not v.on_board():
					continue
				hit += 1
				if v.hp + v.ward + v.rind > _card_damage(u, card, ctx, v):
					c.enraged_survivors.append(v.hex)
			c.free = aimed and c.enraged_survivors.is_empty()
			if not aimed or hit == 0:
				c.text = "Enrage: a target alive at the next Bell deals +%d with its next intent." % d.amount
			elif c.free:
				c.text = "Enrage: the target dies, so it costs nothing."
			else:
				c.text = "Enrage: the target survives; its next intent deals +%d." % d.amount
		DrawbackData.Kind.RECOIL:
			c.free = u.ward >= d.amount
			c.text = "Recoil %d: %s." % [d.amount, "your Ward takes it" if c.free else "you take %d damage" % d.amount]
		DrawbackData.Kind.EXHAUST:
			c.text = "Exhaust: your %s die sits out the next class roll." % String(d.element).capitalize()
		DrawbackData.Kind.CORRUPTION:
			var gd: GaugeData = h.class_data.gauge
			c.free = gd != null and h.gauge + d.amount < gd.max_value
			c.text = "Corruption +%d: %s." % [d.amount, "the gauge absorbs it" if c.free else "the gauge fills"]
		DrawbackData.Kind.KICK:
			if not aimed or kick_dir < 0:
				c.text = "Kick %d: pushed %d hex%s away from the target." % [d.amount, d.amount, "" if d.amount == 1 else "es"]
			else:
				var from: Vector2i = ctx.lunge_to if ctx.lunge else u.hex
				var pp: PushPlan = _plan_push(u, from, kick_dir, d.amount)
				c.kick_path = pp.path
				var hostile: Dictionary[Vector2i, bool] = _hostile_hexes(u)
				c.kick_danger = pp.bump > 0 or pp.water
				for kh: Vector2i in pp.path:
					if hostile.has(kh):
						c.kick_danger = true
				c.free = not c.kick_danger
				c.text = "Kick %d: %s." % [d.amount, "you land clear" if c.free else ("you land in the canal" if pp.water else ("you hit something behind you" if pp.bump > 0 else "you land in a telegraph"))]
	return c


static func category_name(card: CardData) -> String:
	return String(CardData.Group.keys()[card.group]).to_lower()


func event_log() -> Array:
	var out: Array = []
	for e: BattleEvent in events:
		out.append(e.to_dict())
	return out


## JSON-friendly summary of the fight.
func result() -> Dictionary:
	var seconds: float = float(tick) / float(rules.tick_rate)
	var hero_rows: Array = []
	for u: Unit in heroes():
		var h: HeroState = u.hero
		var idle: Dictionary = {}
		var idle_total: int = 0
		for gid: StringName in HeroState.DICE_GROUPS:
			var it: int = h.group(gid).total_idle(tick)
			idle[String(gid)] = _round2(float(it) / float(rules.tick_rate))
			idle_total += it
		var slot_idle: int = 0
		for g: GroupState in h.hand.clocks:
			slot_idle += g.total_idle(tick)
		idle["hand_slots"] = _round2(float(slot_idle) / float(rules.tick_rate))
		idle_total += slot_idle
		var draws: int = h.hand.draws
		hero_rows.append({
			"id": u.id,
			"player": h.player_id,
			"class": String(h.class_data.id),
			"damage_dealt": h.damage_dealt,
			"support_damage": h.support_damage,
			"dps": _round2(float(h.damage_dealt) / seconds) if seconds > 0.0 else 0.0,
			"damage_taken": h.damage_taken,
			"healing_done": h.healing_done,
			"cards_played": h.cards_played,
			"answers": h.answers,
			"volleys": h.volleys,
			"volley_bonus_cards": h.volley_bonus_cards,
			"volley_bonus_damage": h.volley_bonus_damage,
			"moves": h.moves,
			"faces_spoiled": h.spoiled,
			"jams": h.jams,
			"staggered": h.staggered,
			"braced": h.braced,
			"parried": h.parried,
			"guard_damage_taken": h.guard_damage_taken,
			"cards": _card_rows(h),
			"rolls": h.rolls,
			"faces_rolled": h.faces_rolled,
			"faces_expired": h.faces_expired,
			"times_downed": h.times_downed,
			"draws": draws,
			"cooldown_idle_seconds": _round2(float(idle_total) / float(rules.tick_rate)),
			"cooldown_idle_by_group": idle,
			"end_hp": u.hp,
			"max_hp": u.max_hp,
		})
	return {
		"outcome": outcome,
		"win": outcome == "win",
		"ticks": tick,
		"seconds": _round2(seconds),
		"bells": bell_index,
		"threat_budget": threat_budget,
		"reward_percent": reward_percent,
		"heroes": hero_rows,
		"monsters": {
			"spawned": _count_monsters_spawned(),
			"killed": monsters_killed,
			"fled": monsters_fled,
			"damage_dealt": monster_damage_dealt,
			"skids": skids,
			"skid_collisions": skid_collisions,
		},
		"combos": combos_fired,
		"combos_fizzled": combos_fizzled,
		"buildings": {
			"start": buildings_at_start,
			"standing": board.building_hexes().size(),
			"fallen": buildings_fallen,
			"saved": board.building_hexes().size() if outcome == "win" else 0,
		},
	}


## Per card id: plays, damage (including indirect damage), indirect damage,
## Volley bonus cards and Volley bonus damage.
static func _card_rows(h: HeroState) -> Dictionary:
	var ids: Array[StringName] = h.card_stats.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var out: Dictionary = {}
	for id: StringName in ids:
		var st: Array = h.card_stats[id]
		out[String(id)] = {"plays": st[0], "damage": st[1], "indirect_damage": st[4], "volleys": st[2], "volley_bonus_damage": st[3]}
	return out


# --- Setup ------------------------------------------------------------------

func _apply_party_settings() -> void:
	var bell_secs: float = rules.bell_seconds
	var life: float = rules.face_lifetime_seconds
	backlash_damage = rules.backlash_damage
	revive_hp = rules.revive_hp
	var revive_secs: float = rules.revive_seconds
	var extra_ws: int = 0
	reward_percent = 100 + setup.fathom * rules.fathom_reward_percent
	for m: ModifierData in setup.modifiers:
		reward_percent += m.reward_percent
		if m.bell_seconds > 0.0:
			bell_secs = m.bell_seconds
		if m.face_lifetime_seconds > 0.0:
			life = m.face_lifetime_seconds
		if m.backlash_damage >= 0:
			backlash_damage = m.backlash_damage
		if m.revive_seconds > 0.0:
			revive_secs = m.revive_seconds
		if m.revive_hp > 0:
			revive_hp = m.revive_hp
		friendly_percent = mini(friendly_percent, m.friendly_damage_percent)
		no_harmful_ally_status = no_harmful_ally_status or m.no_harmful_ally_status
		no_revive = no_revive or m.no_revive
		undamaged_heal = maxi(undamaged_heal, m.undamaged_monster_heal)
		extra_ws += m.extra_wellsprings
	bell_ticks = rules.seconds_to_ticks(bell_secs)
	half_ticks = roundi(float(bell_ticks) * rules.half_bell_seconds / rules.bell_seconds)
	face_life_ticks = rules.seconds_to_ticks(life)
	revive_ticks = rules.seconds_to_ticks(revive_secs)
	max_ticks = rules.seconds_to_ticks(setup.max_seconds)
	var n: int = setup.heroes.size()
	var ws: PackedInt32Array = rules.wellsprings_by_players
	wellspring_count = ws[clampi(n - 1, 0, ws.size() - 1)] + extra_ws
	if rules.fathom_damage_step > 0:
		intent_damage_bonus = setup.fathom / rules.fathom_damage_step


func _spawn_hero(hs: HeroSetup, index: int) -> void:
	var c: ClassData = hs.class_data
	var u: Unit = _new_unit(Unit.Kind.HERO, Unit.Team.HEROES, c.id)
	var h: HeroState = HeroState.new()
	u.hero = h
	h.class_data = c
	h.player_id = hs.player_id
	var hp_percent: int = 100
	if setup.heroes.size() == 1:
		hp_percent = rules.solo_hp_percent
		h.last_breath = rules.solo_last_breath
	for m: ModifierData in hs.modifiers:
		hp_percent = hp_percent * m.max_hp_percent / 100
		h.cooldown_percent = h.cooldown_percent * m.cooldown_percent / 100
		h.blanks_are_cracks = h.blanks_are_cracks or m.blanks_are_cracks
	u.max_hp = maxi(1, roundi(float(c.max_hp * hp_percent) / 100.0))
	u.hp = u.max_hp
	u.push_immune = c.push_immune
	u.canal_walker = c.canal_walker
	h.tray_size = c.tray_size if c.tray_size > 0 else rules.tray_size
	for gid: StringName in HeroState.GROUPS:
		h.groups[gid] = GroupState.new(gid)
	h.hand = CardHand.new(c, rng)
	var spawns: Array[Vector2i] = board.arena.hero_spawns
	var want: Vector2i = spawns[index] if index < spawns.size() else Vector2i.ZERO
	_place_new(u, want)


func _build_encounter() -> void:
	var enc: EncounterData = setup.encounter
	var n: int = setup.heroes.size()
	var mult: float = rules.threat_base + rules.threat_per_player * float(n)
	var fathom_mult: float = 1.0 + float(setup.fathom * rules.fathom_threat_percent) / 100.0
	threat_budget = floori(float(rules.base_threat) * mult * fathom_mult + 1e-6)
	if enc.boss != null:
		_build_boss_encounter(enc)
		return
	var mix_budget: int = threat_budget
	var roster: Array[EnemyData] = []
	if enc.elite != null and not enc.elites_by_players.is_empty():
		var elites: int = enc.elites_by_players[mini(n, enc.elites_by_players.size()) - 1]
		for k: int in elites:
			roster.append(enc.elite)
			if not enc.exact_mix:
				mix_budget -= enc.elite.threat
	if enc.exact_mix:
		# Authored counts, scaled for the party and Fathom. No filler.
		var party_scale: float = mult * fathom_mult
		for i: int in enc.enemies.size():
			var written: int = enc.counts[i] if i < enc.counts.size() else 0
			var count: int = maxi(0, floori(float(written) * party_scale + 1e-6))
			for k: int in count:
				roster.append(enc.enemies[i])
	else:
		var base: int = 0
		var cheapest: EnemyData = null
		for i: int in enc.enemies.size():
			base += enc.enemies[i].threat * enc.counts[i]
			if cheapest == null or enc.enemies[i].threat < cheapest.threat:
				cheapest = enc.enemies[i]
		var used: int = 0
		if base > 0:
			var scale: float = float(mix_budget) / float(base)
			for i: int in enc.enemies.size():
				var count: int = floori(float(enc.counts[i]) * scale + 1e-6)
				for k: int in count:
					roster.append(enc.enemies[i])
					used += enc.enemies[i].threat
		while cheapest != null and mix_budget - used >= cheapest.threat:
			roster.append(cheapest)
			used += cheapest.threat
	# Seeded shuffle so each fight surfaces in a different order.
	for i: int in range(roster.size() - 1, 0, -1):
		var j: int = rng.range_int(0, i)
		var tmp: EnemyData = roster[i]
		roster[i] = roster[j]
		roster[j] = tmp
	var total: int = 0
	for e: EnemyData in roster:
		total += e.threat
	var start_threat: int = ceili(float(total * rules.start_threat_percent) / 100.0)
	var present: int = 0
	var idx: int = 0
	var spawns: Array[Vector2i] = board.arena.monster_spawns
	var cap: int = monster_cap()
	while idx < roster.size() and present < start_threat and idx < cap:
		var want: Vector2i = spawns[idx] if idx < spawns.size() else Vector2i.ZERO
		_spawn_monster(roster[idx], want)
		present += roster[idx].threat
		idx += 1
	var rest: int = roster.size() - idx
	for k: int in rest:
		var s: Spawn = Spawn.new()
		s.enemy = roster[idx + k]
		s.bell = 1 + (k * rules.surfacing_bells) / maxi(rest, 1)
		_spawn_queue.append(s)


func _new_unit(kind: Unit.Kind, team: Unit.Team, unit_name: StringName) -> Unit:
	var u: Unit = Unit.new()
	u.id = _next_id
	_next_id += 1
	u.kind = kind
	u.team = team
	u.name = unit_name
	units.append(u)
	_by_id[u.id] = u
	return u


func _place_new(u: Unit, want: Vector2i) -> void:
	var h: Vector2i = want
	if not board.is_free(u, h):
		h = board.nearest_free(u, want, false)
	board.place(u, h)


func _spawn_monster(e: EnemyData, want: Vector2i) -> Unit:
	var u: Unit = _new_unit(Unit.Kind.MONSTER, Unit.Team.MONSTERS, e.id)
	u.enemy = e
	var hp: float = float(e.max_hp) * (1.0 + float(setup.fathom * rules.fathom_hp_percent) / 100.0)
	if e.elite:
		hp *= rules.elite_hp_base + rules.elite_hp_per_player * float(setup.heroes.size())
	u.max_hp = maxi(1, roundi(hp))
	u.hp = u.max_hp
	u.move = e.move
	u.canal_born = e.canal_born
	u.canal_bound = e.canal_bound
	var shell: GuardData = _active_guard(u, GuardData.Kind.BARNACLE)
	if shell != null and shell.shell > 0:
		u.shell = shell.shell
		u.shell_guard = shell
	_place_new(u, want)
	for i: int in e.start_statuses.size():
		var stacks: int = e.start_status_stacks[i] if i < e.start_status_stacks.size() else 1
		_apply_status(u, e.start_statuses[i], stacks, null)
	return u


func _count_monsters_spawned() -> int:
	var n: int = 0
	for u: Unit in units:
		if u.kind == Unit.Kind.MONSTER:
			n += 1
	return n


func _all_statuses() -> Array[StatusData]:
	var out: Array[StatusData] = []
	for e: ElementData in rules.elements:
		if e.status != null:
			out.append(e.status)
	out.append_array(rules.extra_statuses)
	return out


# --- Events and commands ----------------------------------------------------

func _emit(type: BattleEvent.Type, actor: int = -1, target: int = -1, amount: int = 0, key: StringName = &"", detail: String = "") -> BattleEvent:
	if type == T.COMBO:
		combos_fired += 1
	elif type == T.COMBO_FIZZLED:
		combos_fizzled += 1
	var e: BattleEvent = BattleEvent.new()
	e.type = type
	e.tick = tick
	e.actor = actor
	e.target = target
	e.amount = amount
	e.key = key
	e.detail = detail
	events.append(e)
	return e


func _reject(cmd: BattleCommand, reason: String) -> void:
	_emit(T.COMMAND_REJECTED, cmd.actor_id, cmd.target_id, 0, StringName(str(BattleCommand.Type.keys()[cmd.type]).to_lower()), reason)


func _handle_pause(cmd: BattleCommand) -> void:
	if cmd.player_id != setup.host_player_id:
		_reject(cmd, "not host")
		return
	if cmd.type == BattleCommand.Type.PAUSE:
		if clock.paused and resume_countdown == 0:
			_reject(cmd, "already paused")
			return
		clock.pause()
		resume_countdown = 0
		_emit(T.PAUSED, -1, -1, cmd.player_id)
		return
	if not clock.paused or resume_countdown > 0:
		_reject(cmd, "not paused")
		return
	resume_countdown = rules.seconds_to_ticks(rules.resume_countdown_seconds)
	_emit(T.RESUME_COUNTDOWN, -1, -1, resume_countdown)
	if resume_countdown == 0:
		clock.resume()
		_emit(T.RESUMED)


func _resolve_commands(t: int) -> void:
	if _pending.is_empty():
		return
	var due: Array[BattleCommand] = []
	var keep: Array[BattleCommand] = []
	for c: BattleCommand in _pending:
		if c.tick <= t:
			due.append(c)
		else:
			keep.append(c)
	_pending = keep
	due.sort_custom(func(a: BattleCommand, b: BattleCommand) -> bool:
		return a.seq < b.seq if a.tick == b.tick else a.tick < b.tick)
	for c: BattleCommand in due:
		if ended:
			return
		_execute(c)


func _execute(cmd: BattleCommand) -> void:
	var u: Unit = unit(cmd.actor_id)
	if u == null or u.hero == null or not u.alive:
		_reject(cmd, "no such hero")
		return
	var h: HeroState = u.hero
	if h.downed:
		_reject(cmd, "downed")
		return
	if h.ghost and cmd.type != BattleCommand.Type.ROLL_DICE:
		_reject(cmd, "ghost")
		return
	if h.held_by >= 0:
		_reject(cmd, "taken hold")
		return
	match cmd.type:
		BattleCommand.Type.ROLL_DICE:
			_cmd_roll(u, cmd)
		BattleCommand.Type.PLAY_CARD:
			_cmd_play(u, cmd)
		BattleCommand.Type.STEP:
			_cmd_step(u, cmd)
		BattleCommand.Type.MOVE:
			_cmd_move(u, cmd, null)
		BattleCommand.Type.TAP_FACE:
			_cmd_tap(u, cmd)
		BattleCommand.Type.REVIVE:
			_cmd_revive(u, cmd)


# --- Clocks -----------------------------------------------------------------

func _advance_clocks(t: int) -> void:
	for u: Unit in units:
		if u.hero == null or not u.alive or u.hero.downed:
			continue
		var h: HeroState = u.hero
		var speed: int = GroupState.SCALE + u.status_sum(&"cooldown_speed_percent")
		for gid: StringName in HeroState.GROUPS:
			if h.group(gid).advance(speed, t):
				_emit(T.COOLDOWN_READY, u.id, -1, 0, gid)
		for i: int in h.hand.clocks.size():
			if h.hand.clocks[i].advance(speed, t):
				_emit(T.COOLDOWN_READY, u.id, -1, i, h.hand.clocks[i].id)
				_fill_slot(u, i)
		var i: int = 0
		while i < h.tray.size():
			var f: Face = h.tray[i]
			if f.expires_tick <= t:
				h.tray.remove_at(i)
				h.faces_expired += 1
				_emit(T.FACE_EXPIRED, u.id, -1, f.uid, StringName(f.label()))
			else:
				i += 1


func _start_cooldown(u: Unit, g: GroupState, seconds: float) -> void:
	var ticks: int = roundi(seconds * float(rules.tick_rate) * float(u.hero.cooldown_percent) / 100.0)
	g.start(ticks, tick)
	_emit(T.COOLDOWN_STARTED, u.id, -1, ticks, g.id)


# --- Dice -------------------------------------------------------------------

func _cmd_roll(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	if not HeroState.DICE_GROUPS.has(cmd.group):
		_reject(cmd, "not a dice group")
		return
	if h.ghost and cmd.group != &"satchel":
		_reject(cmd, "ghost")
		return
	var g: GroupState = h.group(cmd.group)
	if not g.is_ready():
		_reject(cmd, "cooldown")
		return
	var dg: DiceGroupData = h.dice_group_data(cmd.group)
	if dg == null or dg.dice.is_empty():
		_reject(cmd, "no dice")
		return
	_interrupt_channel(u)
	var rolled: Array[Face] = []
	for i: int in dg.dice.size():
		var att: StringName = dg.attunement(i)
		if g.exhausted.has(att):
			g.exhausted.erase(att)
			continue
		rolled.append(_roll_die(dg.dice[i], att, g.load_next and i == 0))
	g.exhausted.clear()
	for i: int in g.extra_dice.size():
		rolled.append(_roll_die(g.extra_dice[i], g.extra_elements[i], false))
	g.extra_dice.clear()
	g.extra_elements.clear()
	g.load_next = false
	var secs: float = dg.cooldown_seconds
	if h.ghost:
		secs *= float(rules.ghost_satchel_cooldown_percent) / 100.0
	_start_cooldown(u, g, secs)
	h.rolls += 1
	h.faces_rolled += rolled.size()
	var labels: PackedStringArray = PackedStringArray()
	for f: Face in rolled:
		labels.append(f.label())
	_emit(T.DICE_ROLLED, u.id, -1, rolled.size(), cmd.group, ",".join(labels))
	var counts: Dictionary[String, int] = {}
	for f: Face in rolled:
		var k: String = f.match_key(rules.doubles_min_pips)
		if not k.is_empty():
			counts[k] = counts.get(k, 0) + 1
	for f: Face in rolled:
		if f.kind == Face.Kind.BLANK and h.blanks_are_cracks:
			f.kind = Face.Kind.CRACK
		match f.kind:
			Face.Kind.BLANK:
				_emit(T.FACE_DISCARDED, u.id, -1, 0, &"blank")
			Face.Kind.CRACK:
				_crack(u, g, f)
			_:
				_add_face(u, f)
	var best: int = 0
	for k: String in counts:
		best = maxi(best, counts[k])
	if best >= 3:
		_emit(T.JACKPOT, u.id, -1, rules.jackpot_stars, cmd.group)
		_add_stars(u, rules.jackpot_stars)
		g.reset(tick)
		_emit(T.COOLDOWN_READY, u.id, -1, 0, cmd.group)
	elif best == 2:
		_emit(T.DOUBLES, u.id, -1, rules.doubles_stars, cmd.group)
		_add_stars(u, rules.doubles_stars)


func _roll_die(die: DiceData, element: StringName, loaded: bool) -> Face:
	var f: Face = Face.from_token(die.faces[die.roll_index(rng)], element)
	if loaded:
		var second: Face = Face.from_token(die.faces[die.roll_index(rng)], element)
		if second.worth() > f.worth():
			f = second
	f.die = die
	f.die_element = element
	return f


func _crack(u: Unit, g: GroupState, f: Face) -> void:
	var gauge: GaugeData = u.hero.class_data.gauge
	if gauge != null and gauge.per_crack > 0:
		_gain_gauge(u, gauge.per_crack)
	if gauge != null and gauge.cracks_skip_backlash:
		if gauge.cracks_stay_in_tray:
			_add_face(u, f)
		else:
			_emit(T.FACE_DISCARDED, u.id, -1, 0, &"crack")
		return
	var extra: int = rules.seconds_to_ticks(rules.backlash_cooldown_seconds)
	g.add_ticks(extra, tick)
	_emit(T.BACKLASH, u.id, u.id, backlash_damage, g.id)
	_deal_damage(u, u, backlash_damage, -1, false, &"backlash")


func _add_face(u: Unit, f: Face) -> void:
	var h: HeroState = u.hero
	f.uid = _next_uid
	_next_uid += 1
	f.added_tick = tick
	f.expires_tick = tick + face_life_ticks
	while h.tray.size() >= h.tray_size:
		var old: Face = h.tray.pop_front()
		h.faces_expired += 1
		_emit(T.FACE_DISCARDED, u.id, -1, old.uid, &"overflow")
	h.tray.append(f)
	_emit(T.FACE_ADDED, u.id, -1, f.uid, StringName(f.label()))


func _add_stars(u: Unit, count: int) -> void:
	if u.hero == null or u.hero.downed or u.hero.ghost:
		return
	for i: int in count:
		var f: Face = Face.new()
		f.kind = Face.Kind.STAR
		_add_face(u, f)


func _spend_face(u: Unit, f: Face) -> void:
	u.hero.tray.erase(f)
	_emit(T.FACE_SPENT, u.id, -1, f.uid, StringName(f.label()))


func _cmd_tap(u: Unit, cmd: BattleCommand) -> void:
	var f: Face = u.hero.find_face(cmd.face_uid)
	if f == null:
		_reject(cmd, "no such face")
		return
	var as_kind: Face.Kind = f.kind
	if f.kind == Face.Kind.STAR:
		as_kind = cmd.star_as
	if as_kind == Face.Kind.MOTION and u.hero.class_data.move != null:
		_cmd_move(u, cmd, f)
	elif as_kind == Face.Kind.MOTION:
		if not _can_step_to(u, cmd.target_hex):
			_reject(cmd, "blocked")
			return
		_spend_face(u, f)
		_interrupt_channel(u)
		_move(u, cmd.target_hex)
	elif as_kind == Face.Kind.WARD:
		_spend_face(u, f)
		_gain_ward(u, rules.ward_tap)
	else:
		_reject(cmd, "face cannot be tapped")


# --- Movement ---------------------------------------------------------------

func _can_step_to(u: Unit, h: Vector2i) -> bool:
	if HexCoord.distance_v(u.hex, h) != rules.step_distance:
		return false
	if u.status_sum(&"blocks_own_movement") > 0:
		return false
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_own_movement:
			return false
	return board.is_free(u, h)


func _cmd_step(u: Unit, cmd: BattleCommand) -> void:
	if u.hero.class_data.move != null:
		_reject(cmd, "class has its own Move")
		return
	var g: GroupState = u.hero.group(&"move")
	if not g.is_ready():
		_reject(cmd, "cooldown")
		return
	if not _can_step_to(u, cmd.target_hex):
		_reject(cmd, "blocked")
		return
	_interrupt_channel(u)
	_move(u, cmd.target_hex)
	_start_cooldown(u, g, rules.step_cooldown_seconds)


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
					_emit(T.FACE_DISCARDED, u.id, -1, old.uid, &"spoil")
			DrawbackData.Kind.JAM:
				var n: int = h.hand.slots.size()
				if n == 0:
					continue
				var j: int = (slot + 1) % n
				var ticks: int = rules.seconds_to_ticks(float(d.amount))
				var gs: GroupState = h.hand.clocks[j]
				h.jams += 1
				if gs.lock_at_least(ticks, tick):
					_emit(T.SLOT_JAMMED, u.id, -1, j, gs.id, str(ticks))
			DrawbackData.Kind.ENRAGE:
				for t: Unit in targets:
					if t.team == Unit.Team.MONSTERS and t.on_board():
						t.enrage += d.amount
						_emit(T.ENRAGED, u.id, t.id, d.amount)
			DrawbackData.Kind.EXHAUST:
				h.group(&"class_dice").exhausted.append(d.element)
				_emit(T.DIE_EXHAUSTED, u.id, -1, 0, d.element)
			DrawbackData.Kind.CORRUPTION:
				_gain_gauge(u, d.amount)


## Recoil and Kick, paid once the card has resolved (core rules 5.8). Kick
## pushes the player along `kick_dir` (-1: nothing to be kicked away from).
func _apply_drawbacks_after(u: Unit, list: Array[DrawbackData], kick_dir: int) -> void:
	for d: DrawbackData in list:
		if not u.on_board():
			return
		match d.kind:
			DrawbackData.Kind.RECOIL:
				_deal_damage(null, u, d.amount, -1, false, &"recoil")
			DrawbackData.Kind.KICK:
				if kick_dir >= 0:
					_emit(T.KICKED, u.id, -1, d.amount)
					_push(u, kick_dir, d.amount, u.id)


## Direction a Kick pushes the player: straight back from a line card's
## direction, or away from the unit or hex it was aimed at. -1 for a card
## with nothing to be kicked away from (self, radius).
func _kick_direction(u: Unit, card: CardData, ctx: PlayContext, targets: Array[Unit]) -> int:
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


## One place a class Move can take the hero, worked out without changing state.
class MoveChoice:
	var dest: Vector2i = Vector2i.ZERO
	## Hexes passed over on the way, destination included (Butter Glide: the
	## whole buttered line; Ride the Wheel: the wheel's roll).
	var path: Array[Vector2i] = []
	## The verb's condition was not met (no anchor, off the beat, on the
	## street): fallback reach and fallback cost.
	var fallback: bool = false
	## Summon used (lamp, wheel, lamb) or unit swapped with; -1 = none.
	var other_id: int = -1
	## Ride the Wheel: where the wheel stops, how far it rolled, what it hits.
	var wheel_to: Vector2i = Vector2i.ZERO
	var travelled: int = 0
	var strike_id: int = -1


## Everything a class Move would do, worked out without changing any state.
class MovePlan:
	var error: String = ""
	var fills: Array[Face] = []
	var choice: MoveChoice
	var cost: Face
	## A filled socket skips the anchor cost and the always-paid drawbacks.
	var waived: bool = false


## Plans the class Move in `cmd` (core rules 3.1). Pure: changes no state.
## `paid_by` is a tapped Motion face.
func _plan_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> MovePlan:
	var p: MovePlan = MovePlan.new()
	var h: HeroState = u.hero
	var md: MoveData = h.class_data.move
	if md == null:
		p.error = "no class Move"
		return p
	if paid_by == null and not h.group(&"move").is_ready():
		p.error = "cooldown"
		return p
	if _blocks_own_move(u):
		p.error = "cannot move"
		return p
	p.fills = _fill_socket_list(u, md.sockets, cmd.face_uids, paid_by, false)
	for i: int in md.sockets.size():
		if p.fills[i] == null:
			if md.sockets[i].required:
				p.error = "needs socket %d" % i
				return p
		elif md.sockets[i].waives_move_cost:
			p.waived = true
	var bonus: int = _move_bonus(md, p.fills)
	if md.verb == MoveData.Verb.GLIDE and Board.line_direction(u.hex, cmd.target_hex) < 0:
		p.error = "not in a line"
		return p
	for c: MoveChoice in _move_choices(u, md, bonus):
		if c.dest == cmd.target_hex:
			p.choice = c
			break
	if p.choice == null:
		p.error = "out of range"
		if md.verb == MoveData.Verb.GLIDE and _move_line(u, md, Board.line_direction(u.hex, cmd.target_hex), bonus).has(cmd.target_hex):
			p.error = "blocked"
		return p
	# Cost: the tapped face, a chosen face, the oldest fitting face, or the fallback.
	p.cost = paid_by
	if p.cost == null and cmd.face_uid >= 0:
		p.cost = h.find_face(cmd.face_uid)
		if p.cost == null or p.fills.has(p.cost) or not _pays_move(p.cost, md, true):
			p.error = "face cannot pay"
			return p
	if p.cost == null and _has_face_cost(md):
		for f: Face in h.tray:
			if not p.fills.has(f) and _pays_move(f, md, false):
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
		return chosen and md.cost_star and _has_face_cost(md)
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
		if board.is_solid(c) or board.is_water(c):
			break
		line.append(c)
	return line


## Every place `u`'s class Move can take it now, by verb (core rules 16.9).
## `bonus` is the reach added by sockets.
func _move_choices(u: Unit, md: MoveData, bonus: int) -> Array[MoveChoice]:
	var out: Array[MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	match md.verb:
		MoveData.Verb.GLIDE:
			for dir: int in 6:
				var line: Array[Vector2i] = _move_line(u, md, dir, bonus)
				for k: int in line.size():
					if board.unit_at(line[k]) != null:
						break
					out.append(_choice(line[k], line))
		MoveData.Verb.DASH:
			for dir: int in 6:
				var path: Array[Vector2i] = []
				for k: int in range(1, reach + 1):
					var c: Vector2i = u.hex + HexCoord.DIRECTIONS[dir] * k
					if not board.can_stand(u, c):
						break
					path.append(c)
					if board.unit_at(c) == null:
						out.append(_choice(c, path.duplicate()))
		MoveData.Verb.JUMP:
			var lamps: Array[Unit] = _own_summons(u, md.anchor_summon, md.anchor_range + bonus)
			lamps.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp > b.hp or (a.hp == b.hp and a.id < b.id))
			var seen: Dictionary[Vector2i, bool] = {}
			for lamp: Unit in lamps:
				for d: int in 6:
					var n: Vector2i = lamp.hex + HexCoord.DIRECTIONS[d]
					if seen.has(n) or not board.is_free(u, n):
						continue
					seen[n] = true
					var c: MoveChoice = _choice(n, Board.hex_line(u.hex, n))
					c.other_id = lamp.id
					out.append(c)
			if lamps.is_empty():
				out = _fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.CROOK:
			for lamb: Unit in _own_summons(u, md.anchor_summon, md.anchor_range + bonus):
				if board.can_stand(u, lamb.hex) and board.can_stand(lamb, u.hex):
					var c: MoveChoice = _choice(lamb.hex, [lamb.hex])
					c.other_id = lamb.id
					out.append(c)
			if out.is_empty():
				out = _fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.SWAP:
			for v: Unit in units:
				if v == u or not v.on_board() or v.link_id >= 0:
					continue
				var r: int = (md.swap_monster_range if v.team == Unit.Team.MONSTERS else md.range_hexes) + bonus
				if HexCoord.distance_v(u.hex, v.hex) <= r and board.can_stand(u, v.hex) and board.can_stand(v, u.hex):
					var c: MoveChoice = _choice(v.hex, [v.hex])
					c.other_id = v.id
					out.append(c)
		MoveData.Verb.RIDE:
			for d: int in 6:
				var wheel: Unit = board.unit_at(u.hex + HexCoord.DIRECTIONS[d])
				if wheel == null or not wheel.alive or wheel.owner_id != u.id or wheel.summon == null or wheel.summon.id != md.anchor_summon:
					continue
				var c: MoveChoice = MoveChoice.new()
				c.other_id = wheel.id
				var pos: Vector2i = wheel.hex
				c.path.append(pos)
				for k: int in reach:
					var nxt: Vector2i = pos + HexCoord.DIRECTIONS[d]
					var hit: Unit = board.unit_at(nxt)
					if hit != null:
						c.strike_id = hit.id
						break
					if board.is_solid(nxt) or board.is_water(nxt):
						break
					pos = nxt
					c.path.append(pos)
				c.travelled = c.path.size() - 1
				c.wheel_to = pos
				c.dest = pos - HexCoord.DIRECTIONS[d]
				if c.travelled > 0:
					out.append(c)
			if out.is_empty() and _own_summons(u, md.anchor_summon, 1).is_empty():
				out = _fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.SWIM:
			if board.is_water(u.hex):
				var parent: Dictionary[Vector2i, Vector2i] = {u.hex: u.hex}
				var frontier: Array[Vector2i] = [u.hex]
				for step: int in reach:
					var nxt_frontier: Array[Vector2i] = []
					for h: Vector2i in frontier:
						for d: int in 6:
							var n: Vector2i = h + HexCoord.DIRECTIONS[d]
							var v: Unit = board.unit_at(n)
							if parent.has(n) or not board.is_water(n) or not board.can_stand(u, n) or (v != null and not v.canal_born):
								continue
							parent[n] = h
							nxt_frontier.append(n)
							if v == null:
								var path: Array[Vector2i] = [n]
								while parent[path[0]] != u.hex:
									path.push_front(parent[path[0]])
								out.append(_choice(n, path))
					frontier = nxt_frontier
			for c: MoveChoice in _fallback_choices(u, md.fallback_range_hexes):
				if not board.is_water(u.hex) or not board.is_water(c.dest):
					out.append(c)
		MoveData.Verb.BEAT:
			if tick - last_bell_tick <= rules.seconds_to_ticks(md.beat_window_seconds):
				var reachable: Dictionary[Vector2i, int] = board.reachable(u, reach)
				for h: Vector2i in reachable:
					if h != u.hex:
						out.append(_choice(h, board.path_to(h)))
			else:
				out = _fallback_choices(u, md.fallback_range_hexes)
		MoveData.Verb.LEAP:
			for h: Vector2i in board.hexes():
				var dist: int = HexCoord.distance_v(u.hex, h)
				if dist >= 1 and dist <= reach and board.is_free(u, h):
					out.append(_choice(h, [h]))
		MoveData.Verb.SINK:
			for h: Vector2i in board.hexes():
				var dist: int = HexCoord.distance_v(u.hex, h)
				if dist < 1 or dist > reach or not board.is_free(u, h):
					continue
				if board.is_water(h) or board.beside_canal(h) or not _beside_status(h, md.landing_status).is_empty():
					out.append(_choice(h, [h]))
	return out


func _choice(dest: Vector2i, path: Array[Vector2i]) -> MoveChoice:
	var c: MoveChoice = MoveChoice.new()
	c.dest = dest
	c.path = path
	return c


## Free hexes within `steps` by any free path: the verb's fallback.
func _fallback_choices(u: Unit, steps: int) -> Array[MoveChoice]:
	var out: Array[MoveChoice] = []
	var reachable: Dictionary[Vector2i, int] = board.reachable(u, steps)
	for h: Vector2i in reachable:
		if h != u.hex:
			var c: MoveChoice = _choice(h, board.path_to(h))
			c.fallback = true
			out.append(c)
	return out


## `u`'s living summons with id `summon_id` within `reach` hexes.
func _own_summons(u: Unit, summon_id: StringName, reach: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null and v.summon.id == summon_id and HexCoord.distance_v(u.hex, v.hex) <= reach:
			out.append(v)
	return out


## Units beside `h` that have status `status_id`.
func _beside_status(h: Vector2i, status_id: StringName) -> Array[Unit]:
	var out: Array[Unit] = []
	if status_id == &"":
		return out
	for d: int in 6:
		var v: Unit = board.unit_at(h + HexCoord.DIRECTIONS[d])
		if v != null and v.on_board() and v.has_status(status_id):
			out.append(v)
	return out


## The class Move (core rules 3.1). `paid_by` is a tapped Motion face: it
## pays the cost and the cooldown is ignored.
func _cmd_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> void:
	var h: HeroState = u.hero
	var md: MoveData = h.class_data.move
	var p: MovePlan = _plan_move(u, cmd, paid_by)
	if not p.error.is_empty():
		_reject(cmd, p.error)
		return
	var ctx: PlayContext = PlayContext.new()
	for i: int in md.sockets.size():
		if p.fills[i] != null:
			_apply_socket(u, md.sockets[i], p.fills[i], ctx)
	var c: MoveChoice = p.choice
	var pays_own_cost: bool = paid_by == null
	var toss: bool = md.verb == MoveData.Verb.LEAP and (p.cost == null or p.cost.kind != Face.Kind.STAR)
	# Commit.
	for f: Face in p.fills:
		if f != null:
			_spend_face(u, f)
	_gain_socket_ward(u, md.sockets, p.fills)
	if p.cost != null:
		_spend_face(u, p.cost)
	elif _has_face_cost(md) or c.fallback:
		_apply_drawbacks(u, md.fallback_drawbacks, -1)
		_apply_drawbacks_after(u, md.fallback_drawbacks, -1)
	if pays_own_cost:
		if not p.waived:
			_apply_drawbacks(u, md.drawbacks, -1)
			_apply_drawbacks_after(u, md.drawbacks, -1)
		if md.gauge_cost > 0:
			if h.gauge >= md.gauge_cost:
				h.gauge -= md.gauge_cost
				_emit(T.GAUGE_CHANGED, u.id, -1, h.gauge, h.class_data.gauge.id if h.class_data.gauge != null else &"")
			else:
				_deal_damage(null, u, md.hp_cost_if_gauge_short, -1, false, md.id)
		if md.costs_satchel_roll and h.class_data.satchel_dice != null:
			_start_cooldown(u, h.group(&"satchel"), h.class_data.satchel_dice.cooldown_seconds)
	_interrupt_channel(u)
	if pays_own_cost:
		_start_cooldown(u, h.group(&"move"), md.cooldown_seconds)
	h.moves += 1
	var ev: BattleEvent = _emit(T.CLASS_MOVE, u.id, c.other_id, c.path.size(), md.id, "fallback" if p.cost == null and (_has_face_cost(md) or c.fallback) else "paid")
	ev.hex = c.dest
	ev.hexes = c.path
	if not u.active():
		return
	var other: Unit = unit(c.other_id)
	match md.verb:
		MoveData.Verb.GLIDE:
			if md.lays_butter:
				lay_butter(u, c.path)
			board.place(u, c.dest)
			var e: BattleEvent = _emit(T.GLIDED, u.id, -1, c.path.find(c.dest) + 1)
			e.hex = u.hex
			_terrain_enter(u)
		MoveData.Verb.SWAP, MoveData.Verb.CROOK:
			if c.fallback:
				_move(u, c.dest)
			else:
				_swap(u, other)
		MoveData.Verb.RIDE:
			if c.fallback:
				_move(u, c.dest)
			else:
				board.place(other, c.wheel_to)
				var we: BattleEvent = _emit(T.MOVED, other.id, -1, c.travelled)
				we.hex = c.wheel_to
				_move(u, c.dest)
				var struck: Unit = unit(c.strike_id)
				if struck != null and struck.on_board():
					var dmg: int = (md.strike_damage + md.strike_damage_per_hex * c.travelled) * md.strike_damage_percent / 100
					_move_hit(u, md, struck, dmg, ctx)
					if md.strike_status != &"" and struck.on_board() and not parries(u, struck):
						_apply_status(struck, rules.status(md.strike_status), 1, u)
		_:
			var from: Vector2i = u.hex
			if md.melts_butter:
				_melt_butter(c.path)
			if not c.fallback:
				for hx: Vector2i in c.path:
					var v: Unit = board.unit_at(hx)
					if v == null or v == u or not v.on_board():
						continue
					if md.verb == MoveData.Verb.SWIM and v.canal_born:
						var travel: int = HexCoord.direction_between(from, hx)
						_push(v, travel + 1, 1, u.id)
					elif md.path_damage > 0 or md.path_status != &"":
						_move_hit(u, md, v, md.path_damage, ctx)
			var land: Vector2i = c.dest
			if toss:
				var heads: bool = rng.range_int(0, 1) == 1
				_emit(T.COIN_TOSSED, u.id, u.id, 1 if heads else 0, md.id)
				if not heads:
					var spots: Array[Vector2i] = []
					for d: int in 6:
						var n: Vector2i = c.dest + HexCoord.DIRECTIONS[d]
						if board.is_free(u, n):
							spots.append(n)
					if not spots.is_empty():
						land = spots[rng.pick_index(spots.size())]
			if u.active():
				_move(u, land)
				for v: Unit in _beside_status(land, md.landing_status):
					_apply_status(v, rules.status(md.landing_status), 1, u)
	# The anchor pays last, so a lamp or wheel at its last HP still carries you.
	if pays_own_cost and not p.waived and other != null and other.alive and not c.fallback:
		if md.anchor_hp_cost > 0:
			_deal_damage(null, other, md.anchor_hp_cost, -1, false, md.id)
		if md.anchor_bells_cost > 0 and other.bells_left > 0:
			other.bells_left = maxi(other.bells_left - md.anchor_bells_cost, 0)
			if other.bells_left == 0:
				_expire_summon(other)


## A Move that hits counts as a hero's card hit (core rules 3.1): Duet
## applies and allies take the friendly share.
func _move_hit(u: Unit, md: MoveData, v: Unit, dmg: int, ctx: PlayContext) -> void:
	if parries(u, v):
		# Riposte (core rules 6.5): a Move that hits it is parried too.
		_parry(u, v, md.id)
		return
	if dmg > 0:
		_deal_damage(u, v, dmg, u.id, true, md.id)
	if md.path_status != &"" and v.on_board():
		_apply_status(v, rules.status(md.path_status), md.path_status_stacks, u)
	for e: EffectData in ctx.extra:
		if v.on_board():
			_apply_effect(e, u, v, ctx)


## `u` and `v` trade hexes. Every telegraph on a hex now falls on whoever
## stands there; a monster swapped into another monster's intent is a
## redirect credited to `u` (a Turnabout when it lands).
func _swap(u: Unit, v: Unit) -> void:
	var a: Vector2i = u.hex
	var b: Vector2i = v.hex
	board.place(u, b)
	board.place(v, a)
	var e: BattleEvent = _emit(T.SWAPPED, u.id, v.id, HexCoord.distance_v(a, b))
	e.hex = b
	e.hexes = [a, b]
	if v.team == Unit.Team.MONSTERS:
		for it: Intent in intents:
			var owner: Unit = unit(it.owner_id)
			if owner != null and owner != v and owner.team == Unit.Team.MONSTERS and intent_hexes(it).has(a):
				it.redirected_by = u.id
	_terrain_enter(u)
	_terrain_enter(v)


# --- Butter (core rules 8.1) --------------------------------------------------

## Lays `owner`'s butter on `hexes` (walls and water excluded).
func lay_butter(owner: Unit, hexes: Array[Vector2i]) -> void:
	var laid: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if board.is_solid(h) or board.is_water(h):
			continue
		board.butter[h] = rules.butter_bells
		board.butter_owner[h] = owner.id
		board.butter_card[h] = _card_in_play if owner.hero != null and owner.hero == _card_hero else &""
		board.butter_order[h] = _butter_seq
		_butter_seq += 1
		laid.append(h)
	if laid.is_empty():
		return
	var e: BattleEvent = _emit(T.BUTTER_LAID, owner.id, -1, laid.size())
	e.hexes = laid
	var mine: Array[Vector2i] = []
	for h: Vector2i in board.butter_owner:
		if board.butter_owner[h] == owner.id:
			mine.append(h)
	if mine.size() <= rules.butter_max_hexes:
		return
	mine.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return board.butter_order[a] < board.butter_order[b])
	var old: Array[Vector2i] = mine.slice(0, mine.size() - rules.butter_max_hexes)
	_melt_butter(old)


func _melt_butter(hexes: Array[Vector2i]) -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if board.butter.has(h):
			board.butter.erase(h)
			board.butter_owner.erase(h)
			board.butter_card.erase(h)
			board.butter_order.erase(h)
			gone.append(h)
	if not gone.is_empty():
		var e: BattleEvent = _emit(T.BUTTER_MELTED, -1, -1, gone.size())
		e.hexes = gone


func _tick_flood() -> void:
	var dry: Array[Vector2i] = []
	for h: Vector2i in board.flood.keys():
		board.flood[h] -= 1
		if board.flood[h] <= 0:
			board.flood.erase(h)
			board.set_cell(h, Board.Cell.STREET)
			dry.append(h)
	if not dry.is_empty():
		var e: BattleEvent = _emit(T.TERRAIN_SET, -1, -1, 0, &"street")
		e.hexes = dry


func _flood(source: Unit, start: Vector2i, count: int, bells: int) -> void:
	var hexes: Array[Vector2i] = board.flood_hexes(start, count)
	if hexes.is_empty():
		return
	for h: Vector2i in hexes:
		board.flood[h] = bells
		board.set_cell(h, Board.Cell.CANAL)
	_melt_butter(hexes)
	var e: BattleEvent = _emit(T.TERRAIN_SET, source.id, -1, bells, &"canal")
	e.hexes = hexes
	for h: Vector2i in hexes:
		var v: Unit = board.unit_at(h)
		if v != null and v.on_board() and not v.canal_born and not v.canal_walker:
			_enter_canal(v, source.id)


func _tick_butter() -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in board.butter.keys():
		board.butter[h] -= 1
		if board.butter[h] <= 0:
			gone.append(h)
	_melt_butter(gone)


## Called when `u` enters a butter hex moving in `dir`. Monsters, and heroes
## that were pushed, skid; moving summons glide; other heroes stay (they glide
## with their own Move). Returns true if the unit's movement was taken over.
func _enter_butter(u: Unit, dir: int, credit: int, pushed: bool = false) -> bool:
	if not u.on_board() or not board.butter.has(u.hex):
		return false
	if _skids_on_butter(u, pushed):
		if credit >= 0:
			_skid(u, dir, credit)
		else:
			# A unit that walked onto butter: the butter's layer and card.
			var prev: StringName = _card_override
			_card_override = board.butter_card.get(u.hex, &"")
			_skid(u, dir, board.butter_owner.get(u.hex, -1))
			_card_override = prev
		return true
	if u.kind == Unit.Kind.SUMMON and u.move > 0:
		var foe: Unit = _nearest(u.hex, monsters())
		if foe == null:
			return false
		var best: Vector2i = u.hex
		var best_d: int = HexCoord.distance_v(u.hex, foe.hex)
		for h: Vector2i in board.butter_trail(u.hex):
			if board.is_free(u, h) and HexCoord.distance_v(h, foe.hex) < best_d:
				best = h
				best_d = HexCoord.distance_v(h, foe.hex)
		if best != u.hex:
			board.place(u, best)
			var e: BattleEvent = _emit(T.GLIDED, u.id, -1, 0)
			e.hex = best
			_terrain_enter(u)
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
		skids += 1
	for k: int in rules.skid_max_hexes:
		var nxt: Vector2i = m.hex + HexCoord.DIRECTIONS[dir]
		blocker = board.unit_at(nxt)
		if blocker != null or board.is_solid(nxt) or not (board.can_stand(m, nxt) or board.is_water(nxt)):
			collided = true
			break
		board.place(m, nxt)
		if board.is_water(nxt) and not (m.canal_born or m.canal_walker):
			var se: BattleEvent = _emit(T.SKIDDED, m.id, credit, HexCoord.distance_v(start, nxt))
			se.hex = nxt
			_enter_canal(m, credit)
			return
	var e: BattleEvent = _emit(T.SKIDDED, m.id, credit, HexCoord.distance_v(start, m.hex))
	e.hex = m.hex
	for it: Intent in live_intents_of(m):
		if it.data.anchor == IntentData.Anchor.AIMED and it.facing != dir:
			it.facing = dir
			_emit(T.TELEGRAPH_ROTATED, credit, m.id, it.uid, it.data.id)
	if collided:
		if counted:
			skid_collisions += 1
		_emit(T.BUMPED, m.id, blocker.id if blocker != null else -1, 0, &"skid")
		_bump(m, blocker, rules.skid_collision_damage, credit, &"skid")
	if m.on_board():
		_terrain_enter(m)


func _move(u: Unit, to: Vector2i) -> void:
	var from: Vector2i = u.hex
	board.place(u, to)
	var e: BattleEvent = _emit(T.MOVED, u.id, -1, HexCoord.distance_v(from, to))
	e.hex = to
	_terrain_enter(u)


func _terrain_enter(u: Unit) -> void:
	if not board.terrain.has(u.hex):
		return
	var applies: StringName = board.terrain[u.hex].terrain_applies_status
	if applies != &"":
		_apply_status(u, rules.status(applies), 1, null)


## `mover` ran into `blocker` (null for a wall): both take `dmg`. An object
## with Bump extras adds damage and a status to the mover; a flocked summon
## takes no Bump damage.
## The pusher's credit and card take the Bump; an object's extra damage
## and status are credited to the object's owner and card.
func _bump(mover: Unit, blocker: Unit, dmg: int, credit: int, cause: StringName) -> void:
	_break_shell(mover, cause)
	_break_shell(blocker, cause)
	var mover_dmg: int = dmg
	var extra: Array[Share] = []
	if blocker != null and blocker.summon != null and blocker.summon.bump_extra_damage > 0:
		mover_dmg += blocker.summon.bump_extra_damage
		extra.append(Share.new(blocker.owner_id, blocker.summon_card, blocker.summon.bump_extra_damage))
	if _flock(mover) == null or not _flock(mover).flock_no_bump:
		_deal_damage(null, mover, mover_dmg, credit, false, cause, true, AUTO_CARD, extra)
	if blocker != null and (_flock(blocker) == null or not _flock(blocker).flock_no_bump):
		_deal_damage(null, blocker, dmg, credit, false, cause)
	if blocker != null and blocker.summon != null and blocker.summon.bump_status != &"" and mover.on_board():
		_apply_status(mover, rules.status(blocker.summon.bump_status), maxi(blocker.bump_stacks, 1), unit(blocker.owner_id), -1, blocker.summon_card)


## Flocking (Scrap Shepherd): the owner's flock status if `v` is a summon
## beside enough summons of its own kind, else null.
func _flock(v: Unit) -> StatusData:
	if v == null or v.kind != Unit.Kind.SUMMON or v.summon == null:
		return null
	var owner: Unit = unit(v.owner_id)
	if owner == null:
		return null
	for inst: StatusInstance in owner.statuses.values():
		var d: StatusData = inst.data
		if d.flock_min_adjacent <= 0:
			continue
		var n: int = 0
		for i: int in 6:
			var w: Unit = board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if w != null and w.alive and w.summon == v.summon and w.owner_id == v.owner_id:
				n += 1
		if n >= d.flock_min_adjacent:
			return d
	return null


## Where a push of `n` hexes along `dir` from `from` would take `target`. Pure.
class PushPlan:
	## Hexes entered, in order (the last is where it ends).
	var path: Array[Vector2i] = []
	## Hexes of push left when it hit something (0 = no Bump).
	var bump: int = 0
	var blocker: Unit
	## True if it ends in the canal.
	var water: bool = false


func _plan_push(target: Unit, from: Vector2i, dir: int, n: int) -> PushPlan:
	var p: PushPlan = PushPlan.new()
	if n <= 0 or not target.on_board() or target.push_immune:
		return p
	var at: Vector2i = from
	for k: int in n:
		var nxt: Vector2i = at + HexCoord.DIRECTIONS[posmod(dir, 6)]
		var blocker: Unit = board.unit_at(nxt)
		if board.is_solid(nxt) or (blocker != null and blocker != target):
			p.bump = n - k
			p.blocker = blocker
			break
		at = nxt
		p.path.append(nxt)
		if board.is_water(nxt) and not target.canal_born:
			p.water = true
			break
		if board.butter.has(nxt) and _skids_on_butter(target, true):
			break
	return p


## Pushes and returns the hexes actually moved.
func _push(target: Unit, dir: int, n: int, credit: int) -> int:
	var p: PushPlan = _plan_push(target, target.hex, dir, n)
	var start: Vector2i = target.hex
	if not p.path.is_empty():
		board.place(target, p.path.back())
		_break_shell(target, &"push")
	if p.water:
		var pe: BattleEvent = _emit(T.PUSHED, target.id, credit, HexCoord.distance_v(start, target.hex))
		pe.hex = target.hex
		_enter_canal(target, credit)
		return HexCoord.distance_v(start, target.hex)
	if p.bump > 0:
		_emit(T.BUMPED, target.id, p.blocker.id if p.blocker != null else -1, p.bump)
		_bump(target, p.blocker, p.bump * rules.bump_damage_per_hex, credit, &"bump")
	var moved: int = HexCoord.distance_v(start, target.hex)
	if target.alive and moved > 0:
		var e: BattleEvent = _emit(T.PUSHED, target.id, credit, moved)
		e.hex = target.hex
		_terrain_enter(target)
		_enter_butter(target, posmod(dir, 6), credit, true)
	return moved


func _pull(target: Unit, toward: Unit, n: int) -> void:
	if n <= 0 or not target.on_board() or target.push_immune:
		return
	var start: Vector2i = target.hex
	var last_dir: int = -1
	for k: int in n:
		var dir: int = HexCoord.direction_between(target.hex, toward.hex)
		var nxt: Vector2i = target.hex + HexCoord.DIRECTIONS[dir]
		if not board.is_free(target, nxt):
			break
		board.place(target, nxt)
		_break_shell(target, &"pull")
		last_dir = dir
		if board.butter.has(nxt) and target.team == Unit.Team.MONSTERS:
			break
	if target.hex != start:
		var e: BattleEvent = _emit(T.PUSHED, target.id, toward.id, -HexCoord.distance_v(start, target.hex))
		e.hex = target.hex
		_enter_butter(target, last_dir, toward.id)


func _enter_canal(u: Unit, credit: int) -> void:
	if u.canal_walker:
		return
	if not u.is_hero() and u.max_hp <= rules.drown_max_hp:
		var de: BattleEvent = _emit(T.DROWNED, u.id, credit, u.hp)
		var dcard: StringName = _resolve_card(credit, null)
		var hero_u: Unit = unit(credit)
		if hero_u != null and hero_u.hero != null:
			de.source_hero = hero_u.id
			de.source_card = dcard
			if u.team == Unit.Team.MONSTERS:
				_credit_damage(credit, dcard, u.hp, _resolved_indirect)
		u.hp = 0
		_kill(u, credit)
		return
	_deal_damage(null, u, rules.canal_damage, credit, false, &"canal")
	if u.alive and board.unit_at(u.hex) == u:
		board.place(u, board.nearest_free(u, u.hex, true))


# --- Cards ------------------------------------------------------------------

## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).
func _refill_hands(u: Unit) -> void:
	if u.hero == null or u.hero.ghost:
		return
	for i: int in u.hero.hand.slots.size():
		_fill_slot(u, i)


func _fill_slot(u: Unit, i: int) -> void:
	var c: CardData = u.hero.hand.fill(i, rng)
	if c != null:
		_emit(T.CARD_DRAWN, u.id, -1, i, c.id, category_name(c))


func _cmd_play(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	var hand: CardHand = h.hand
	var slot: int = cmd.slot if cmd.slot >= 0 else hand.find_slot(cmd.card_id)
	if slot < 0 or slot >= hand.slots.size() or hand.slots[slot] == null:
		_reject(cmd, "no such card")
		return
	if not hand.clocks[slot].is_ready():
		_reject(cmd, "cooldown")
		return
	var card: CardData = hand.slots[slot]
	if cmd.card_id != &"" and card.id != cmd.card_id:
		_reject(cmd, "slot holds another card")
		return
	var g: GroupState = hand.clocks[slot]
	if card.gauge_min > 0 and h.gauge < card.gauge_min:
		_reject(cmd, "gauge")
		return
	if not card.options.is_empty() and (cmd.option < 0 or cmd.option >= card.options.size()):
		_reject(cmd, "no such option")
		return
	var fills: Array[Face] = _fill_sockets(u, card, cmd.face_uids)
	var ctx: PlayContext = PlayContext.new()
	ctx.option = cmd.option
	for i: int in card.sockets.size():
		var s: SocketData = card.sockets[i]
		if fills[i] == null:
			if s.required:
				_reject(cmd, "needs socket %d" % i)
				return
			continue
		_apply_socket(u, s, fills[i], ctx)
	var blot: StatusInstance = null
	if card.target == CardData.Target.LINE:
		for inst: StatusInstance in u.statuses.values():
			if inst.data.rotates_aimed_steps != 0:
				blot = inst
				break
	var targets: Array[Unit] = _card_targets(u, card, cmd, ctx, blot)
	if not ctx.error.is_empty():
		_reject(cmd, ctx.error)
		return
	var kick_dir: int = _kick_direction(u, card, ctx, targets)
	# Commit.
	for f: Face in fills:
		if f != null:
			_spend_face(u, f)
	_gain_socket_ward(u, card.sockets, fills)
	_interrupt_channel(u)
	var threats: Array[ThreatSnapshot] = _threat_snapshot()
	_start_cooldown(u, g, card.cooldown_seconds)
	hand.take(slot)
	_apply_drawbacks(u, card.drawbacks, slot, targets)
	_refill_hands(u)
	h.cards_played += 1
	h.card_stat(card.id)[0] += 1
	_card_in_play = card.id
	_card_hero = h
	var played: BattleEvent = _emit(T.CARD_PLAYED, u.id, cmd.target_id, slot, card.id, category_name(card))
	played.hex = ctx.hex
	played.hexes = ctx.hexes
	if blot != null:
		_remove_status(u, blot.data.id)
	if ctx.lunge:
		_move(u, ctx.lunge_to)
	var placed: Unit = null
	if card.summon != null:
		placed = _summon(u, card, ctx)
	if card.group == CardData.Group.RITES and (card.rite_status != null or ctx.rite_status != null or placed != null):
		_start_rite(u, card, ctx, targets, placed)
	_volley(u, card, targets, ctx)
	if card.target == CardData.Target.LINE and _effect_of(card, EffectData.Kind.PUSH) != null:
		# Push the far end of the line first so near units are not blocked by it.
		targets.reverse()
	for target: Unit in targets:
		_apply_card_to(u, card, ctx, target)
	for e: EffectData in card.effects:
		if e.on_self:
			_apply_effect(e, u, u, ctx)
	for e: EffectData in ctx.self_extra:
		_apply_effect(e, u, u, ctx)
	# A Kick's collision is still this card's.
	_apply_drawbacks_after(u, card.drawbacks, kick_dir)
	_card_in_play = &""
	_card_hero = null
	if _answered(threats):
		h.answers += 1
		var ticks: int = roundi(card.cooldown_seconds * float(rules.tick_rate) * float(h.cooldown_percent * rules.answer_cooldown_percent) / 10000.0)
		if not g.is_ready():
			g.remaining = maxi(ticks, 0) * GroupState.SCALE
		_emit(T.ANSWER, u.id, -1, ticks, card.id)


## Core rules 13: one hero's Arts or Calls cards within the Volley window
## of the Volley's first card, every one hitting a unit all the earlier
## cards hit. A card that shares no unit starts a new Volley.
func _volley(u: Unit, card: CardData, targets: Array[Unit], ctx: PlayContext) -> void:
	if card.group == CardData.Group.RITES:
		return
	var h: HeroState = u.hero
	var hits: Array[int] = []
	for v: Unit in targets:
		if v != u and v.on_board() and not hits.has(v.id):
			hits.append(v.id)
	var shared: Array[int] = []
	if h.volley_count > 0 and tick - h.volley_start <= rules.seconds_to_ticks(rules.volley_window_seconds):
		for id: int in h.volley_units:
			if hits.has(id):
				shared.append(id)
	if shared.is_empty():
		h.volley_start = tick
		h.volley_count = 0 if hits.is_empty() else 1
		h.volley_units = hits
		return
	h.volley_count += 1
	h.volley_units = shared
	var p: PackedInt32Array = rules.volley_percents
	ctx.volley_percent = p[mini(h.volley_count, p.size()) - 1] if not p.is_empty() else 100
	if h.volley_count == 2:
		h.volleys += 1
	h.volley_bonus_cards += 1
	h.card_stat(card.id)[2] += 1
	_emit(T.VOLLEY, u.id, shared[0], ctx.volley_percent, card.id, str(h.volley_count))


## Applies a card's Volley percent, rounding halves up, and records the bonus.
func _scaled(ctx: PlayContext, amount: int) -> int:
	if ctx == null or ctx.volley_percent == 100 or amount <= 0:
		return amount
	var out: int = (amount * ctx.volley_percent + 50) / 100
	if _card_hero != null:
		_card_hero.volley_bonus_damage += out - amount
		_card_hero.card_stat(_card_in_play)[3] += out - amount
	return out


func _heroes_in(hexes: Array[Vector2i]) -> Array[int]:
	var out: Array[int] = []
	for h: Vector2i in hexes:
		var v: Unit = board.unit_at(h)
		if v != null and v.is_hero() and v.active():
			out.append(v.id)
	return out


func _threat_snapshot() -> Array[ThreatSnapshot]:
	var out: Array[ThreatSnapshot] = []
	for it: Intent in intents:
		if not hostile(it):
			continue
		var covered: Array[int] = _heroes_in(intent_hexes(it))
		if covered.is_empty():
			continue
		var snap: ThreatSnapshot = ThreatSnapshot.new()
		snap.intent = it
		snap.due_bell = it.due_bell
		snap.facing = it.facing
		snap.heroes = covered
		out.append(snap)
	return out


## Core rules 5.3: the play killed or cancelled, delayed, rotated, or moved
## a threat off a hero (or moved a hero out of it).
func _answered(threats: Array[ThreatSnapshot]) -> bool:
	for snap: ThreatSnapshot in threats:
		var it: Intent = snap.intent
		var owner: Unit = unit(it.owner_id)
		if not intents.has(it) or (not it.canal and (owner == null or not owner.alive)):
			return true
		if it.due_bell != snap.due_bell:
			return true
		var now: Array[int] = _heroes_in(intent_hexes(it))
		for id: int in snap.heroes:
			if not now.has(id):
				return true
	return false


## What a filled socket adds to the play. Pure: a Ward socket's Ward is
## gained when the play commits (_gain_socket_ward).
func _apply_socket(u: Unit, s: SocketData, f: Face, ctx: PlayContext) -> void:
	if s.kind == SocketData.Kind.ESSENCE:
		var se: StringName = f.element if f.kind == Face.Kind.ESSENCE else (s.element if s.element != &"" else _default_element(u))
		ctx.socket_elements.append(se)
		if ctx.socket_element == &"":
			ctx.socket_element = se
	var pips: int = f.pips if f.kind == Face.Kind.PIPS else (rules.star_pips if f.kind == Face.Kind.STAR else 0)
	if s.add_pips_to_damage:
		ctx.damage_bonus += pips
	if s.apply_face_element:
		var el: StringName = f.element
		if f.kind != Face.Kind.ESSENCE:
			el = s.element if s.element != &"" else _default_element(u)
		if el != &"":
			ctx.elements.append(el)
	ctx.push_bonus += s.bonus_push
	ctx.area_bonus += s.bonus_area
	ctx.bells_bonus += s.bonus_bells
	ctx.summon_hp_bonus += s.bonus_summon_hp
	ctx.tosses += s.bonus_tosses
	ctx.bump_stacks += s.bonus_bump_stacks
	ctx.rotation_up_to = maxi(ctx.rotation_up_to, s.rotation_up_to)
	if s.rite_status_override != null:
		ctx.rite_status = s.rite_status_override
	for e: EffectData in s.effects:
		if e.on_self:
			ctx.self_extra.append(e)
		else:
			ctx.extra.append(e)


func _gain_socket_ward(u: Unit, sockets: Array[SocketData], fills: Array[Face]) -> void:
	for i: int in sockets.size():
		if fills[i] != null and sockets[i].kind == SocketData.Kind.WARD:
			_gain_ward(u, rules.socket_ward)


## Element a Star becomes in a generic [E] socket: the class's first attunement.
func _default_element(u: Unit) -> StringName:
	var dg: DiceGroupData = u.hero.class_data.class_dice
	if dg != null:
		for el: StringName in dg.attunements:
			if el != &"":
				return el
	return &""


func _face_fits(f: Face, s: SocketData) -> bool:
	match s.kind:
		SocketData.Kind.PIPS:
			if f.kind == Face.Kind.STAR:
				return rules.star_pips >= s.min_pips
			return f.kind == Face.Kind.PIPS and f.pips >= s.min_pips
		SocketData.Kind.ESSENCE:
			return f.kind == Face.Kind.STAR or (f.kind == Face.Kind.ESSENCE and (s.element == &"" or f.element == s.element))
		SocketData.Kind.MOTION:
			return f.kind == Face.Kind.MOTION or f.kind == Face.Kind.STAR
		SocketData.Kind.WARD:
			return f.kind == Face.Kind.WARD or f.kind == Face.Kind.STAR
		SocketData.Kind.ANY:
			return f.kind != Face.Kind.BLANK
		SocketData.Kind.STAR:
			return f.kind == Face.Kind.STAR
		SocketData.Kind.CRACK:
			return f.kind == Face.Kind.CRACK
	return false


## Auto-fill priority (core rules 5.3): needs sockets first; highest Pips;
## matching Essence; then the face nearest to expiring.
func _face_rank(f: Face, s: SocketData) -> int:
	var primary: int = 0
	match s.kind:
		SocketData.Kind.PIPS:
			primary = -1 if f.kind == Face.Kind.STAR else f.pips
		SocketData.Kind.ESSENCE, SocketData.Kind.MOTION, SocketData.Kind.WARD:
			primary = 0 if f.kind == Face.Kind.STAR else 1
		SocketData.Kind.ANY:
			primary = -f.worth()
	return primary * 100000 - f.expires_tick


func _fill_sockets(u: Unit, card: CardData, explicit: PackedInt32Array) -> Array[Face]:
	return _fill_socket_list(u, card.sockets, explicit, null, true)


## Faces for `sockets`: the explicit uids, or auto-filled. `reserved` is never
## used; `auto_stars` lets auto-fill spend Stars (Moves only spend chosen Stars).
func _fill_socket_list(u: Unit, sockets: Array[SocketData], explicit: PackedInt32Array, reserved: Face, auto_stars: bool) -> Array[Face]:
	var out: Array[Face] = []
	out.resize(sockets.size())
	var used: Array[Face] = []
	if reserved != null:
		used.append(reserved)
	if not explicit.is_empty():
		for i: int in sockets.size():
			var uid: int = explicit[i] if i < explicit.size() else -1
			if uid < 0:
				continue
			var f: Face = u.hero.find_face(uid)
			if f != null and not used.has(f) and _face_fits(f, sockets[i]):
				out[i] = f
				used.append(f)
		return out
	var order: Array[int] = []
	for i: int in sockets.size():
		if sockets[i].required:
			order.append(i)
	for i: int in sockets.size():
		if not sockets[i].required:
			order.append(i)
	for i: int in order:
		var s: SocketData = sockets[i]
		var best: Face = null
		var best_rank: int = 0
		for f: Face in u.hero.tray:
			if used.has(f) or not _face_fits(f, s) or (f.kind == Face.Kind.STAR and not auto_stars):
				continue
			var r: int = _face_rank(f, s)
			if best == null or r > best_rank:
				best = f
				best_rank = r
		if best != null:
			out[i] = best
			used.append(best)
	return out


func _card_targets(u: Unit, card: CardData, cmd: BattleCommand, ctx: PlayContext, blot: StatusInstance) -> Array[Unit]:
	var out: Array[Unit] = []
	var area: int = card.area + ctx.area_bonus
	match card.target:
		CardData.Target.SELF:
			ctx.direction = posmod(cmd.direction, 6)
			out.append(u)
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			var t: Unit = unit(cmd.target_id)
			if t == null or not t.on_board():
				ctx.error = "no target"
				return out
			if card.target == CardData.Target.UNIT and t == u:
				ctx.error = "cannot target self"
				return out
			if card.target == CardData.Target.ALLY_OR_SELF and t.team != u.team:
				ctx.error = "not an ally"
				return out
			if HexCoord.distance_v(u.hex, t.hex) > card.range_hexes:
				ctx.error = "out of range"
				return out
			var lunge: EffectData = _effect_of(card, EffectData.Kind.STEP_TO_TARGET)
			if lunge != null and HexCoord.distance_v(u.hex, t.hex) > 1:
				var reach: Dictionary[Vector2i, int] = board.reachable(u, lunge.amount)
				var found: bool = false
				for h: Vector2i in reach:
					if h != u.hex and HexCoord.distance_v(h, t.hex) == 1:
						ctx.lunge_to = h
						ctx.lunge = true
						found = true
						break
				if not found:
					ctx.error = "cannot reach"
					return out
			ctx.hex = t.hex
			out.append(t)
			if card.second_monster:
				var second: Unit = second_monster(u, card, t)
				if second == null:
					ctx.error = "needs a second monster"
					return out
				out.append(second)
		CardData.Target.LINE:
			var dir: int = posmod(cmd.direction, 6)
			if blot != null:
				dir = posmod(dir + blot.data.rotates_aimed_steps, 6)
			ctx.direction = dir
			ctx.hexes = board.line(u.hex, dir, area)
			for h: Vector2i in ctx.hexes:
				var v: Unit = board.unit_at(h)
				if v != null:
					out.append(v)
		CardData.Target.RADIUS, CardData.Target.ADJACENT:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else area
			for v: Unit in units:
				if v != u and v.on_board() and HexCoord.distance_v(u.hex, v.hex) <= rad:
					out.append(v)
		CardData.Target.EMPTY_HEX:
			var h: Vector2i = cmd.target_hex
			if HexCoord.distance_v(u.hex, h) > card.range_hexes or board.cell(h) != Board.Cell.STREET or board.unit_at(h) != null:
				ctx.error = "hex not free"
				return out
			ctx.hex = h
			if card.summon != null and card.summon.span >= 2:
				var second: Vector2i = _second_hex(u, h, posmod(cmd.direction, 6))
				if second == h:
					ctx.error = "no room"
					return out
				ctx.hexes = [h, second]
		CardData.Target.HEX:
			var hx: Vector2i = cmd.target_hex
			if HexCoord.distance_v(u.hex, hx) > card.range_hexes or board.cell(hx) == Board.Cell.NONE:
				ctx.error = "out of range"
				return out
			ctx.hex = hx
			var fl: EffectData = _effect_of(card, EffectData.Kind.FLOOD)
			if fl != null and board.flood_hexes(hx, 1).is_empty():
				ctx.error = "not beside the canal"
				return out
	if card.summon != null:
		var alive: int = 0
		for v: Unit in units:
			if v.alive and v.owner_id == u.id and v.summon == card.summon:
				alive += 1
		if alive >= card.summon.cap:
			ctx.error = "summon cap"
	return out


## Binding Contract's second target: the monster nearest `first` within
## the card's range of the player (lowest id on a tie), or null.
func second_monster(u: Unit, card: CardData, first: Unit) -> Unit:
	var best: Unit = null
	var best_d: int = 1000000
	for m: Unit in monsters():
		if m == first or HexCoord.distance_v(u.hex, m.hex) > card.range_hexes:
			continue
		var d: int = HexCoord.distance_v(first.hex, m.hex)
		if d < best_d or (d == best_d and m.id < best.id):
			best = m
			best_d = d
	return best


## Second hex of a 2-hex object: the chosen side of `first` if free, else the
## next free side clockwise, preferring hexes beside the player. `first` if none.
func _second_hex(u: Unit, first: Vector2i, dir: int) -> Vector2i:
	for pass_i: int in 2:
		for k: int in 6:
			var c: Vector2i = first + HexCoord.DIRECTIONS[(dir + k) % 6]
			if board.cell(c) != Board.Cell.STREET or board.unit_at(c) != null:
				continue
			if pass_i == 0 and HexCoord.distance_v(u.hex, c) != 1:
				continue
			return c
	return first


func _effect_of(card: CardData, kind: EffectData.Kind) -> EffectData:
	for e: EffectData in card.effects:
		if e.kind == kind:
			return e
	return null


## Damage the card's own damage effects deal `target` before the Volley
## percent, or -1 if they do not hit it. Pure.
func _card_damage(u: Unit, card: CardData, ctx: PlayContext, target: Unit) -> int:
	var dmg: int = 0
	var has_damage: bool = false
	for e: EffectData in card.effects:
		if e.on_self or (e.monsters_only and target.team == u.team) or (e.allies_only and target.team != u.team):
			continue
		if e.kind == EffectData.Kind.DAMAGE:
			dmg += e.amount
			has_damage = true
		elif e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
			dmg += u.hero.gauge
			has_damage = true
	if not has_damage:
		return -1
	dmg += ctx.damage_bonus + u.status_sum(&"damage_dealt_bonus")
	var gd: GaugeData = u.hero.class_data.gauge
	if card.group == CardData.Group.ARTS and gd != null and gd.arts_damage_per > 0:
		dmg += u.hero.gauge / gd.arts_damage_per
	return dmg


func _apply_card_to(u: Unit, card: CardData, ctx: PlayContext, target: Unit) -> void:
	if parries(u, target):
		# Riposte (core rules 6.5): no damage, no status; pushes and pulls still land.
		_parry(u, target, card.id)
		for e: EffectData in card.effects + ctx.extra:
			if (e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL) and not e.on_self and not e.allies_only and target.on_board():
				_apply_effect(e, u, target, ctx)
		return
	var dmg: int = _card_damage(u, card, ctx, target)
	if dmg >= 0:
		_deal_damage(u, target, _scaled(ctx, dmg), u.id, true, card.id)
		if target.on_board() and target.team != u.team:
			for inst: StatusInstance in u.statuses.values():
				if inst.data.hits_apply_status != &"":
					_apply_status(target, rules.status(inst.data.hits_apply_status), inst.data.hits_apply_stacks, u, -1, inst.source_card)
	if not target.on_board():
		return
	# Elements land in socket order: a primer then its detonator fires the
	# combo, the other order fizzles (elements.md).
	for k: int in ctx.elements.size():
		var el: StringName = ctx.elements[k]
		if k > 0 and target.team != u.team and target.on_board():
			var prev: StringName = ctx.elements[k - 1]
			if rules.combo_for(el, prev) != null and rules.combo_for(prev, el) == null and not _primed_by(target, prev):
				_emit(T.COMBO_FIZZLED, u.id, target.id, 0, rules.combo_for(el, prev).id)
		_apply_element(u, target, el, 1)
	for e: EffectData in ctx.extra:
		if target.on_board() and not (e.monsters_only and target.team == u.team) and not (e.allies_only and target.team != u.team):
			_apply_effect(e, u, target, ctx)
	for e: EffectData in card.effects:
		if e.on_self or e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE or e.kind == EffectData.Kind.STEP_TO_TARGET:
			continue
		if (e.monsters_only and target.team == u.team) or (e.allies_only and target.team != u.team):
			continue
		if target.on_board():
			_apply_effect(e, u, target, ctx)


func _start_rite(u: Unit, card: CardData, ctx: PlayContext, targets: Array[Unit], placed: Unit = null) -> void:
	var h: HeroState = u.hero
	var status: StatusData = ctx.rite_status if ctx.rite_status != null else card.rite_status
	# Replaying a running Rite refreshes it; a third Rite ends the oldest.
	for i: int in range(h.rites.size() - 1, -1, -1):
		if h.rites[i].card_id == card.id:
			_end_rite(u, h.rites[i])
			h.rites.remove_at(i)
	while h.rites.size() >= rules.max_rites_running:
		_end_rite(u, h.rites[0])
		h.rites.remove_at(0)
	var rec: HeroState.RiteRecord = HeroState.RiteRecord.new()
	rec.card_id = card.id
	rec.status_id = status.id if status != null else &""
	if status != null:
		if targets.is_empty():
			targets = [u]  # a Rite aimed at a hex (High Water) runs on its player
		for t: Unit in targets:
			_apply_status(t, status, 1, u, card.duration_bells + ctx.bells_bonus)
			rec.target_ids.append(t.id)
		if status.shares_damage and targets.size() == 2:
			for k: int in 2:
				var inst: StatusInstance = targets[k].statuses.get(status.id, null)
				if inst != null:
					inst.partner_id = targets[1 - k].id
	if placed != null:
		# A Rite that places an object lasts as long as the object.
		placed.bells_left = card.duration_bells + ctx.bells_bonus
		rec.summon_ids.append(placed.id)
	h.rites.append(rec)
	_emit(T.RITE_STARTED, u.id, -1, card.duration_bells + ctx.bells_bonus, card.id)


func _end_rite(u: Unit, rec: HeroState.RiteRecord) -> void:
	for id: int in rec.target_ids:
		var t: Unit = unit(id)
		if t != null and t.has_status(rec.status_id):
			_remove_status(t, rec.status_id)
	for id: int in rec.summon_ids:
		var v: Unit = unit(id)
		if v != null and v.alive:
			v.alive = false
			board.remove(v)
			_emit(T.SUMMON_EXPIRED, v.owner_id, v.id, 0, v.name)
	_emit(T.RITE_ENDED, u.id, -1, 0, rec.card_id)


func _summon(u: Unit, card: CardData, ctx: PlayContext) -> Unit:
	var s: SummonData = card.summon
	var v: Unit = _new_unit(Unit.Kind.SUMMON, u.team, s.id)
	v.summon = s
	v.owner_id = u.id
	v.summon_card = card.id
	v.summon_element = ctx.socket_element
	v.max_hp = s.max_hp + ctx.summon_hp_bonus
	v.hp = v.max_hp
	v.move = s.move
	v.bells_left = s.duration_bells
	v.bump_stacks = s.bump_status_stacks + ctx.bump_stacks
	board.place(v, ctx.hex)
	var e: BattleEvent = _emit(T.SUMMONED, u.id, v.id, v.max_hp, s.id)
	e.hex = ctx.hex
	if s.span >= 2 and ctx.hexes.size() >= 2:
		var w: Unit = _new_unit(Unit.Kind.SUMMON, u.team, s.id)
		w.summon = s
		w.owner_id = u.id
		w.summon_card = card.id
		w.max_hp = v.max_hp
		w.hp = v.hp
		w.bells_left = v.bells_left
		w.bump_stacks = v.bump_stacks
		w.link_id = v.id
		v.link_id = w.id
		board.place(w, ctx.hexes[1])
		var e2: BattleEvent = _emit(T.SUMMONED, u.id, w.id, w.max_hp, s.id)
		e2.hex = ctx.hexes[1]
	if s.land_damage_adjacent_monsters > 0:
		for i: int in 6:
			var m: Unit = board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if m != null and m.team != u.team:
				_deal_damage(v, m, s.land_damage_adjacent_monsters, u.id, false, s.id)
	_summon_declare(v)
	return v


## Each Bell: objects such as Simmer's cauldron heal and feed adjacent allies.
func _summons_tend() -> void:
	for v: Unit in units.duplicate():
		if v.kind != Unit.Kind.SUMMON or not v.alive or v.summon == null:
			continue
		var s: SummonData = v.summon
		var owner: Unit = unit(v.owner_id)
		if s.melts_butter_adjacent:
			var near: Array[Vector2i] = []
			for i: int in 6:
				near.append(v.hex + HexCoord.DIRECTIONS[i])
			_melt_butter(near)
		if s.bell_heal_adjacent_allies <= 0 and s.bell_faces_adjacent_heroes <= 0:
			continue
		for i: int in 6:
			var a: Unit = board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if a == null or a.team != v.team or not a.active():
				continue
			if s.bell_heal_adjacent_allies > 0:
				_heal(a, s.bell_heal_adjacent_allies, owner)
			if a.hero != null and v.summon_element != &"":
				for k: int in s.bell_faces_adjacent_heroes:
					give_face(a, Face.Kind.ESSENCE, 0, v.summon_element)


## Lamps act after statuses tick, so what they apply lasts until the next Bell.
func _lamps_tend() -> void:
	for v: Unit in units.duplicate():
		if v.kind == Unit.Kind.SUMMON and v.alive and v.summon != null and v.summon.bell_status_monsters != &"":
			_lamp_tend(v, unit(v.owner_id))


## A lamp's Bell (Lamp Network, Pilot Flame): monsters in range gain its
## status, plus any extra status from the owner's Rites.
func _lamp_tend(v: Unit, owner: Unit) -> void:
	var s: SummonData = v.summon
	var radius: int = s.bell_status_radius
	var extras: Array[StatusInstance] = []
	if owner != null:
		radius += owner.status_sum(&"summon_radius_bonus")
		for inst: StatusInstance in owner.statuses.values():
			if inst.data.summon_extra_status != &"":
				extras.append(inst)
	for m: Unit in monsters():
		if HexCoord.distance_v(m.hex, v.hex) > radius:
			continue
		# The lamp's status is the lamp card's; a Rite's extra is the Rite card's.
		_apply_status(m, rules.status(s.bell_status_monsters), 1, owner, -1, v.summon_card)
		for x: StatusInstance in extras:
			if m.on_board():
				_apply_status(m, rules.status(x.data.summon_extra_status), x.data.summon_extra_stacks, owner, -1, x.source_card)


# --- Damage, healing, protection --------------------------------------------

func _credit_hero(credit: int) -> HeroState:
	var c: Unit = unit(credit)
	if c == null:
		return null
	if c.hero != null:
		return c.hero
	if c.owner_id >= 0:
		var o: Unit = unit(c.owner_id)
		return o.hero if o != null else null
	return null


## Unit id of the hero credited through `credit` (a hero or its summon), or -1.
func _credit_unit(credit: int) -> int:
	var c: Unit = unit(credit)
	if c == null:
		return -1
	if c.hero != null:
		return c.id
	if c.owner_id >= 0:
		var o: Unit = unit(c.owner_id)
		return o.id if o != null and o.hero != null else -1
	return -1


## Card credited for what `source` does with hero credit `credit`. An
## explicit `card` wins, then the indirect cause being resolved, then the
## card the credited hero is playing, then the card that placed a summon.
## Sets _resolved_indirect.
func _resolve_card(credit: int, source: Unit, card: StringName = AUTO_CARD) -> StringName:
	_resolved_indirect = true
	if card != AUTO_CARD:
		return card
	if _card_override != AUTO_CARD:
		return _card_override
	var ch: HeroState = _credit_hero(credit)
	if ch != null and ch == _card_hero:
		_resolved_indirect = false
		return _card_in_play
	if source != null and source.summon_card != &"":
		return source.summon_card
	return &""


## Adds `amount` HP removed from a monster to the credited hero and card,
## as the hero's own damage or, with `support`, as support damage. False if
## `credit` leads to no hero.
func _credit_damage(credit: int, card: StringName, amount: int, indirect: bool, support: bool = false) -> bool:
	var ch: HeroState = _credit_hero(credit)
	if ch == null:
		return false
	if support:
		ch.support_damage += amount
	else:
		ch.damage_dealt += amount
	if card != &"":
		var st: Array = ch.card_stat(card)
		st[1] += amount
		if indirect:
			st[4] += amount
	return true


## Deals damage. `card` names the card credited for it (AUTO_CARD works it
## out from the context); `extra` lists parts of `amount` credited to other
## sources. Statuses on the target that add damage (Exposed, Corroded,
## Salted) credit their own source for what they add.
func _deal_damage(source: Unit, target: Unit, amount: int, credit: int, from_card: bool, cause: StringName, gauge_gain: bool = true, card: StringName = AUTO_CARD, extra: Array[Share] = []) -> int:
	if amount <= 0 or not target.on_board() or (target.hero != null and target.hero.downed):
		return 0
	var main_card: StringName = _resolve_card(credit, source, card)
	var main_indirect: bool = _resolved_indirect
	var parts: Array[Share] = []
	var base: int = amount
	for x: Share in extra:
		base -= x.amount
		parts.append(x)
	var dmg: int = amount
	if from_card and source != null and source.is_hero() and target.team == Unit.Team.MONSTERS:
		if _last_card_hit.has(target.id):
			var last: Vector2i = _last_card_hit[target.id]
			if last.x != source.id and tick - last.y <= rules.seconds_to_ticks(rules.duet_window_seconds):
				dmg += rules.duet_bonus
				base += rules.duet_bonus
				_emit(T.DUET, source.id, target.id, rules.duet_bonus)
		_last_card_hit[target.id] = Vector2i(source.id, tick)
	var spent: Array[StringName] = []
	for inst: StatusInstance in target.statuses.values():
		var per_stack: int = inst.data.extra_damage_taken_per_stack
		var added: int = 0
		if target.canal_born:
			added += inst.data.extra_damage_if_canal_born
		if inst.data.next_hit_bonus > 0:
			added += inst.data.next_hit_bonus
			spent.append(inst.data.id)
		dmg += added + per_stack * inst.stacks
		if per_stack > 0:
			# Each stack's bonus goes to the card that added that stack.
			for row: Array in inst.stack_sources():
				parts.append(Share.new(row[0], row[1], per_stack * int(row[2])))
		else:
			base += per_stack * inst.stacks
		if added > 0:
			parts.append(Share.new(inst.source_id, inst.source_card, added))
		else:
			base += added
	for id: StringName in spent:
		_remove_status(target, id)
	dmg -= target.status_sum(&"damage_taken_reduction")
	if from_card and source != null and source != target and source.team == target.team:
		dmg = dmg * friendly_percent / 100
	dmg = maxi(dmg, 0)
	var dealt: int = dmg
	dmg = _shell_hit(source, target, dmg, cause)
	var absorbed: int = 0
	var w: int = mini(target.ward, dmg)
	target.ward -= w
	dmg -= w
	absorbed += w
	var r: int = mini(target.rind, dmg)
	target.rind -= r
	dmg -= r
	absorbed += r
	var lost: int = mini(dmg, target.hp)
	target.hp -= dmg
	if target.link_id >= 0:
		var partner: Unit = unit(target.link_id)
		if partner != null and partner.alive:
			partner.hp = target.hp
	target.damaged_since_bell = true
	var ev: BattleEvent = _emit(T.DAMAGE, source.id if source != null else -1, target.id, lost, cause)
	if absorbed > 0:
		ev.detail = "absorbed=%d" % absorbed
	ev.source_hero = _credit_unit(credit)
	ev.source_card = main_card
	# The hit's own source takes the HP lost first, then each share in turn.
	var main_lost: int = mini(lost, maxi(base, 0))
	var left: int = lost - main_lost
	var credited: Array[Share] = []
	for x: Share in parts:
		var part: int = mini(left, x.amount)
		if part <= 0:
			continue
		left -= part
		if _credit_unit(x.credit) < 0:
			main_lost += part
		else:
			credited.append(Share.new(x.credit, x.card, part, x.indirect))
	main_lost += left
	if target.team == Unit.Team.MONSTERS:
		# Core rules 16.8: a share for another hero than the one who hit is
		# that hero's support; the hitter keeps the whole hit as their own.
		var main_hero: HeroState = _credit_hero(credit)
		var own: int = main_lost
		for x: Share in credited:
			var xh: HeroState = _credit_hero(x.credit)
			if main_hero == null or xh == main_hero:
				_credit_damage(x.credit, x.card, x.amount, x.indirect)
			else:
				own += x.amount
				_credit_damage(x.credit, x.card, x.amount, x.indirect, true)
		_credit_damage(credit, main_card, main_lost, main_indirect)
		if main_hero != null:
			main_hero.damage_dealt += own - main_lost
	if not credited.is_empty():
		ev.shares = _share_rows(credit, main_card, main_lost, credited)
	if target.hero != null:
		target.hero.damage_taken += lost
		if source != null and source.team == Unit.Team.MONSTERS:
			monster_damage_dealt += lost
		_interrupt_channel(target)
	if source != null and source != target:
		for inst: StatusInstance in target.statuses.values():
			if inst.data.attacker_status != &"":
				_apply_status(source, rules.status(inst.data.attacker_status), maxi(inst.data.attacker_stacks, 1), target)
	if target.hero != null and target.hero.class_data.gauge != null and gauge_gain:
		var gain: int = lost * target.hero.class_data.gauge.per_damage_taken + target.status_sum(&"gauge_per_hit_taken")
		if gain > 0:
			_gain_gauge(target, gain)
	var bond: StatusInstance = _bond_of(target)
	if target.hp <= 0 and target.alive and not (target.hero != null and target.hero.downed):
		_on_zero_hp(target, credit)
	elif target.alive and target.hp > 0:
		_check_boss_phase(target)
	if bond != null and dealt > 0 and not _sharing:
		var other: Unit = unit(bond.partner_id)
		if other != null and other.on_board():
			_sharing = true
			_deal_damage(null, other, dealt, bond.source_id, false, bond.data.id, true, bond.source_card)
			_sharing = false
	return lost


## Binding Contract on `u` that still has a partner, or null.
func _bond_of(u: Unit) -> StatusInstance:
	for inst: StatusInstance in u.statuses.values():
		if inst.partner_id >= 0 and inst.data.shares_damage:
			return inst
	return null


## DAMAGE event shares: the hit's own part, then each other credited part,
## merged by hero and card.
func _share_rows(credit: int, card: StringName, amount: int, others: Array[Share]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var all: Array[Share] = [Share.new(credit, card, amount)]
	all.append_array(others)
	for x: Share in all:
		var hero_id: int = _credit_unit(x.credit)
		var merged: bool = false
		for row: Dictionary in rows:
			if row["hero"] == hero_id and row["card"] == String(x.card):
				row["amount"] = int(row["amount"]) + x.amount
				merged = true
		if not merged and x.amount > 0:
			rows.append({"hero": hero_id, "card": String(x.card), "amount": x.amount})
	return rows


func _on_zero_hp(u: Unit, credit: int) -> void:
	if u.hero == null:
		_kill(u, credit)
		return
	var h: HeroState = u.hero
	if h.last_breath:
		h.last_breath = false
		u.hp = rules.last_breath_hp
		for gid: StringName in HeroState.GROUPS:
			h.group(gid).reset(tick)
		for g: GroupState in h.hand.clocks:
			g.reset(tick)
		_refill_hands(u)
		_emit(T.LAST_BREATH, u.id, -1, u.hp)
		for i: int in 6:
			var v: Unit = board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
			if v != null:
				_push(v, i, rules.last_breath_push, u.id)
		return
	u.hp = 0
	h.downed = true
	h.times_downed += 1
	h.tray.clear()
	h.bleed_bells = rules.bleed_out_bells
	h.channel_target = -1
	_emit(T.DOWNED, credit, u.id)
	if no_revive:
		_make_ghost(u)


func _make_ghost(u: Unit) -> void:
	u.hero.downed = false
	u.hero.ghost = true
	board.remove(u)
	_emit(T.GHOST, -1, u.id)


func _kill(u: Unit, credit: int, from_link: bool = false) -> void:
	u.alive = false
	board.remove(u)
	if u.link_id >= 0:
		var partner: Unit = unit(u.link_id)
		u.link_id = -1
		if partner != null and partner.alive:
			partner.link_id = -1
			partner.hp = 0
			_kill(partner, credit, true)
	if not from_link:
		_summon_death_face(u)
	_heal_on_death(u)
	if u.kind == Unit.Kind.MONSTER:
		monsters_killed += 1
	_emit(T.UNIT_DIED, credit, u.id, 0, u.name)
	for it: Intent in live_intents_of(u):
		intents.erase(it)
		_emit(T.TELEGRAPH_CANCELLED, u.id, -1, it.uid, &"owner died")
	for inst: StatusInstance in u.statuses.values():
		if inst.data.burst_on_death and inst.stacks > 0:
			_burst(u, inst.stacks, inst.source_id if inst.source_id >= 0 else credit, inst.source_card)
	if u.enemy != null and u.enemy.boss:
		_sink_canal_born(u)


## Flock: a killed summon drops `on_death_faces` into its owner's Tray.
## A downed or ghost owner gains none. Timer expiry does not come through here.
func _summon_death_face(dead: Unit) -> void:
	var s: SummonData = dead.summon
	if s == null or s.on_death_faces <= 0:
		return
	var owner: Unit = unit(dead.owner_id)
	if owner == null or owner.hero == null or owner.hero.downed or owner.hero.ghost:
		return
	var left: int = s.on_death_faces
	while left > 0:
		give_face(owner, s.on_death_face)
		left -= 1


## Let It In: heroes with a heal_on_death_of status heal when a unit carrying
## that status dies within the radius.
func _heal_on_death(dead: Unit) -> void:
	for h: Unit in heroes():
		if not h.active():
			continue
		for inst: StatusInstance in h.statuses.values():
			var d: StatusData = inst.data
			if d.heal_on_death_of != &"" and dead.has_status(d.heal_on_death_of) and HexCoord.distance_v(h.hex, dead.hex) <= d.heal_on_death_radius:
				_heal(h, d.heal_on_death_amount, h)


func _burst(u: Unit, stacks: int, credit: int, card: StringName = AUTO_CARD) -> void:
	_emit(T.BURST, credit, u.id, stacks)
	for i: int in 6:
		var v: Unit = board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
		if v != null and v != u:
			_deal_damage(null, v, stacks, credit, false, &"burst", true, card)


func _heal(u: Unit, amount: int, source: Unit) -> void:
	if amount <= 0 or not u.on_board():
		return
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_healing:
			return
	var healed: int = mini(amount, u.max_hp - u.hp)
	if healed <= 0:
		return
	u.hp += healed
	var ch: HeroState = _credit_hero(source.id) if source != null else null
	if ch != null and u.team == Unit.Team.HEROES:
		ch.healing_done += healed
	_emit(T.HEAL, source.id if source != null else -1, u.id, healed)


func _gain_ward(u: Unit, amount: int) -> void:
	u.ward += amount
	_emit(T.WARD_GAINED, u.id, u.id, amount)


func _gain_rind(u: Unit, amount: int) -> void:
	var before: int = u.rind
	u.rind = mini(u.rind + amount, rules.rind_max)
	_emit(T.RIND_GAINED, u.id, u.id, u.rind - before)


## At the Bell after a take-hold gauge maxes, the hero declares its intent
## towards the nearest unit and is held until it resolves.
func _declare_holds() -> void:
	for u: Unit in heroes():
		var h: HeroState = u.hero
		if h.held_by != 0 or not u.active():
			continue
		var gd: GaugeData = h.class_data.gauge
		var near: Unit = null
		for v: Unit in units:
			if gd.take_hold_intent.spares_allies and v.team == u.team:
				continue
			if v != u and v.on_board() and (near == null or HexCoord.distance_v(u.hex, v.hex) < HexCoord.distance_v(u.hex, near.hex)):
				near = v
		var facing: int = HexCoord.direction_between(u.hex, near.hex) if near != null else 0
		_declare(u, gd.take_hold_intent, facing, [], false)
		h.held_by = intents[intents.size() - 1].uid


func _release_hold(u: Unit) -> void:
	var h: HeroState = u.hero
	h.held_by = -1
	h.gauge = 0
	_emit(T.GAUGE_CHANGED, u.id, -1, 0, h.class_data.gauge.id)


func _gain_gauge(u: Unit, amount: int) -> void:
	var h: HeroState = u.hero
	var gd: GaugeData = h.class_data.gauge
	if gd == null:
		return
	if h.held_by >= 0:
		return
	h.gauge = mini(h.gauge + amount, gd.max_value)
	_emit(T.GAUGE_CHANGED, u.id, -1, h.gauge, gd.id)
	if h.gauge >= gd.max_value and gd.take_hold_intent != null:
		h.held_by = 0
		_emit(T.GAUGE_MAXED, u.id, -1, gd.max_value, gd.id)
	elif h.gauge >= gd.max_value:
		h.gauge = 0
		_emit(T.GAUGE_MAXED, u.id, -1, gd.max_value, gd.id)
		if gd.at_max_melts_butter:
			var heat: Array[Vector2i] = [u.hex]
			for i: int in 6:
				heat.append(u.hex + HexCoord.DIRECTIONS[i])
			_melt_butter(heat)
		for i: int in 6:
			var v: Unit = board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
			if v != null:
				_deal_damage(u, v, gd.at_max_adjacent_damage, u.id, false, gd.id)
		_deal_damage(u, u, gd.at_max_self_damage, -1, false, gd.id, false)


# --- Elements and statuses --------------------------------------------------

func _apply_element(source: Unit, target: Unit, element_id: StringName, stacks: int) -> void:
	if not target.on_board():
		return
	var el: ElementData = rules.element(element_id)
	if el == null:
		return
	if el.melts_butter and board.butter.has(target.hex):
		_melt_butter([target.hex])
	var ally: bool = source != null and source.team == target.team
	if ally and (el.ally_heal > 0 or el.ally_rind > 0):
		if el.ally_heal > 0:
			_heal(target, el.ally_heal, source)
		if el.ally_rind > 0:
			_gain_rind(target, el.ally_rind)
		return
	if ally and no_harmful_ally_status and el.status != null and el.status.harmful:
		return
	var best: StatusInstance = null
	var best_combo: ComboData = null
	for inst: StatusInstance in target.statuses.values():
		var other: StringName = inst.data.element
		if other == &"" or other == element_id:
			continue
		var c: ComboData = rules.combo_for(other, element_id)
		if c != null and (best == null or inst.order > best.order):
			best = inst
			best_combo = c
	if best_combo != null:
		_emit(T.COMBO, source.id if source != null else -1, target.id, 0, best_combo.id)
		# The primer's cards share the combo: half its detonation damage and
		# half of a forced vent, by stacks.
		var primer: Array[Array] = best.stack_sources()
		var ccredit: int = credit_of(source)
		var ccard: StringName = _resolve_card(ccredit, source)
		if not best_combo.keeps.has(best.data.id):
			_remove_status(target, best.data.id)
		var cdmg: int = rules.combo_detonation_damage
		_deal_damage(source, target, cdmg, ccredit, false, best_combo.id, true, AUTO_CARD, _split_by_stacks(cdmg / 2, primer, ccredit, ccard))
		if el.status != null and best_combo.keeps.has(el.status.id) and target.on_board():
			_apply_status(target, el.status, stacks, source)
		var prev_primer: Array[Array] = _combo_primer
		_combo_primer = primer
		for e: EffectData in best_combo.effects:
			if target.on_board():
				_apply_effect(e, source, target, null)
		_combo_primer = prev_primer
		return
	if el.status != null:
		# A primer landing after its detonator's lasting status fizzles.
		for inst: StatusInstance in target.statuses.values():
			var other: StringName = inst.data.element
			if other != &"" and other != element_id and rules.combo_for(element_id, other) != null:
				_emit(T.COMBO_FIZZLED, source.id if source != null else -1, target.id, 0, rules.combo_for(element_id, other).id)
				break
		_apply_status(target, el.status, stacks, source)


## Whether `u` carries the lasting status of `element_id`.
func _primed_by(u: Unit, element_id: StringName) -> bool:
	for inst: StatusInstance in u.statuses.values():
		if inst.data.element == element_id:
			return true
	return false


## Applies a status. `card` is the card credited for damage it causes
## later (AUTO_CARD works it out from the context).
func _apply_status(target: Unit, data: StatusData, stacks: int, source: Unit, bells: int = -1, card: StringName = AUTO_CARD) -> void:
	if data == null or not target.on_board():
		return
	if source != null and source != target and source.team == target.team and no_harmful_ally_status and data.harmful:
		return
	var sid: int = source.id if source != null else -1
	var scard: StringName = _resolve_card(sid, source, card)
	if data.delays_intents_bells > 0:
		for it: Intent in live_intents_of(target):
			if not it.lulled:
				it.lulled = true
				it.due_bell += data.delays_intents_bells
				_emit(T.TELEGRAPH_DELAYED, sid, target.id, it.uid, data.id)
		_emit(T.STATUS_APPLIED, sid, target.id, 1, data.id)
		return
	if data.rotates_aimed_steps != 0 and not target.is_hero():
		_emit(T.STATUS_APPLIED, sid, target.id, 1, data.id)
		_rotate_intents(target, data.rotates_aimed_steps, source, 0, scard)
		return
	if data.instant:
		_emit(T.STATUS_APPLIED, sid, target.id, 1, data.id)
		return
	var inst: StatusInstance = target.statuses.get(data.id, null)
	if inst == null:
		inst = StatusInstance.new()
		inst.data = data
		inst.stacks = 0
		target.statuses[data.id] = inst
	var before: int = inst.stacks
	inst.stacks = mini(inst.stacks + maxi(stacks, 1), maxi(data.max_stacks, 1))
	inst.bells_left = bells if bells >= 0 else data.duration_bells
	_status_order += 1
	inst.order = _status_order
	inst.source_id = sid
	inst.source_card = scard
	inst.partner_id = -1
	# At the cap, a new application still replaces the oldest stacks.
	inst.add_stacks(sid, scard, maxi(inst.stacks - before, mini(maxi(stacks, 1), inst.stacks)))
	_emit(T.STATUS_APPLIED, sid, target.id, inst.stacks, data.id)
	if data.vent_at_stacks > 0 and inst.stacks >= data.vent_at_stacks:
		_vent(target, data.vent_push, &"", sid, scard, inst.stack_sources())


func _remove_status(u: Unit, id: StringName) -> void:
	if u.statuses.erase(id):
		_emit(T.STATUS_REMOVED, -1, u.id, 0, id)


## Vents Pressure. `card` (AUTO_CARD = the card being played) is credited
## for the vent damage and everything its pushes cause.
##
## A vent from built-up stacks passes `sources` (StatusInstance.stack_sources):
## its damage is split between them by stacks, and `credit` and `card` (the
## last stack's) take the pushes. A forced vent (a card, or a combo whose
## primer was Pressure) gives half its damage to the cards that added the
## stacks, by stacks.
func _vent(u: Unit, push: int, pushed_status: StringName, credit: int, card: StringName = AUTO_CARD, sources: Array[Array] = []) -> void:
	if _vent_status == null:
		return
	var prev: StringName = _card_override
	if card != AUTO_CARD:
		_card_override = card
	var split: Array[Share] = []
	if not sources.is_empty():
		split = _split_by_stacks(_vent_status.vent_damage, sources, credit, card)
	else:
		# A forced vent (a card or combo): half goes to the cards that added
		# the Pressure, or the combo's primer.
		var stacked: Array[Array] = _combo_primer
		if u.statuses.has(_vent_status.id):
			stacked = u.statuses[_vent_status.id].stack_sources()
		var vcard: StringName = _resolve_card(credit, unit(credit), card)
		split = _split_by_stacks(_vent_status.vent_damage / 2, stacked, credit, vcard)
	_emit(T.VENT, credit, u.id, _vent_status.vent_damage)
	_remove_status(u, _vent_status.id)
	var center: Vector2i = u.hex
	var heat: Array[Vector2i] = [center]
	for i: int in 6:
		heat.append(center + HexCoord.DIRECTIONS[i])
	_melt_butter(heat)
	var around: Array[Unit] = []
	var dirs: Array[int] = []
	for i: int in 6:
		var v: Unit = board.unit_at(center + HexCoord.DIRECTIONS[i])
		if v != null:
			around.append(v)
			dirs.append(i)
	_deal_damage(null, u, _vent_status.vent_damage, credit, false, &"vent", true, AUTO_CARD, split)
	for k: int in around.size():
		_push(around[k], dirs[k], push, credit)
		if pushed_status != &"" and around[k].on_board():
			_apply_status(around[k], rules.status(pushed_status), 1, unit(credit))
	_card_override = prev


## Shares of `amount` for every stack source other than (`credit`, `card`),
## in proportion to their stacks (largest remainders, then order). The rest
## stays with the caller's own credit.
func _split_by_stacks(amount: int, sources: Array[Array], credit: int, card: StringName) -> Array[Share]:
	var out: Array[Share] = []
	var total: int = 0
	for row: Array in sources:
		total += int(row[2])
	if total <= 0 or amount <= 0:
		return out
	var parts: Array[int] = []
	var rems: Array[int] = []
	var given: int = 0
	for row: Array in sources:
		var p: int = amount * int(row[2]) / total
		parts.append(p)
		rems.append(amount * int(row[2]) % total)
		given += p
	while given < amount:
		var best: int = 0
		for i: int in rems.size():
			if rems[i] > rems[best]:
				best = i
		parts[best] += 1
		rems[best] = -1
		given += 1
	for i: int in sources.size():
		var row: Array = sources[i]
		if parts[i] > 0 and not (int(row[0]) == credit and StringName(row[1]) == card):
			out.append(Share.new(int(row[0]), StringName(row[1]), parts[i]))
	return out


func _rotate_intents(target: Unit, steps: int, source: Unit, max_steps: int = 0, card: StringName = AUTO_CARD) -> Array[Intent]:
	var out: Array[Intent] = []
	var rcard: StringName = _resolve_card(credit_of(source), source, card)
	for it: Intent in live_intents_of(target):
		if it.data.anchor != IntentData.Anchor.AIMED:
			continue
		out.append(it)
		if steps == 0:
			it.facing = _best_redirect(target, it, max_steps)
		else:
			it.facing = posmod(it.facing + steps, 6)
		if source != null and source.is_hero():
			it.redirected_by = source.id
			it.redirect_card = rcard
		var e: BattleEvent = _emit(T.TELEGRAPH_ROTATED, source.id if source != null else -1, target.id, it.uid)
		e.hexes = intent_hexes(it)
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
			var v: Unit = board.unit_at(owner.hex + HexCoord.rotate_v(o, f))
			if v != null and v != owner:
				score += 10 if v.team == Unit.Team.MONSTERS else -11
		if score > best_score:
			best_score = score
			best = f
	return best


func _apply_effect(e: EffectData, source: Unit, target: Unit, ctx: PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	if e.option >= 0 and (ctx == null or ctx.option != e.option):
		return
	if not e.requires_elements.is_empty():
		if ctx == null:
			return
		var found: bool = false
		for el: StringName in e.requires_elements:
			if ctx.elements.has(el) or ctx.socket_elements.has(el):
				found = true
		if not found:
			return
	match e.kind:
		EffectData.Kind.DAMAGE:
			_deal_damage(source, target, _scaled(ctx, e.amount), credit, false, &"effect")
		EffectData.Kind.DAMAGE_FROM_GAUGE:
			if source != null and source.hero != null:
				_deal_damage(source, target, _scaled(ctx, source.hero.gauge), credit, false, &"effect")
		EffectData.Kind.HEAL:
			_heal(target, _scaled(ctx, e.amount), source)
		EffectData.Kind.WARD:
			_gain_ward(target, e.amount)
		EffectData.Kind.RIND:
			_gain_rind(target, e.amount)
		EffectData.Kind.PUSH:
			var n: int = e.amount + (ctx.push_bonus if ctx != null else 0)
			var dir: int = ctx.direction if ctx != null and ctx.direction >= 0 else HexCoord.direction_between(source.hex, target.hex)
			var moved: int = _push(target, dir, n, credit)
			if e.per_hex_damage > 0 and moved > 0 and target.on_board():
				_deal_damage(source, target, _scaled(ctx, moved * e.per_hex_damage), credit, false, &"effect")
			if e.knockdown_min_hexes > 0 and moved >= e.knockdown_min_hexes and target.alive and not target.canal_born:
				for it: Intent in live_intents_of(target):
					intents.erase(it)
					_emit(T.TELEGRAPH_CANCELLED, credit, target.id, it.uid, &"knocked down")
		EffectData.Kind.PULL:
			_pull(target, source, e.amount)
		EffectData.Kind.APPLY_ELEMENT:
			_apply_element(source, target, e.element, maxi(e.amount, 1))
		EffectData.Kind.APPLY_STATUS:
			_apply_status(target, rules.status(e.status), maxi(e.amount, 1), source, e.value if e.value > 0 else -1)
		EffectData.Kind.EXTEND_STATUS:
			if target.statuses.has(e.status):
				target.statuses[e.status].bells_left += e.amount
		EffectData.Kind.REMOVE_STATUS:
			if e.status == &"":
				for id: StringName in target.statuses.keys():
					_remove_status(target, id)
			else:
				_remove_status(target, e.status)
		EffectData.Kind.GAUGE_SET:
			if target.hero != null and target.hero.class_data.gauge != null:
				target.hero.gauge = e.amount
				_emit(T.GAUGE_CHANGED, target.id, -1, e.amount, target.hero.class_data.gauge.id)
		EffectData.Kind.CANCEL_NEXT_INTENT:
			var its: Array[Intent] = live_intents_of(target)
			if not its.is_empty():
				its.sort_custom(func(a: Intent, b: Intent) -> bool: return a.due_bell < b.due_bell)
				intents.erase(its[0])
				_emit(T.TELEGRAPH_CANCELLED, credit, target.id, its[0].uid, &"cancelled")
				target.enrage = 0
		EffectData.Kind.VENT:
			_vent(target, e.amount, e.status, credit)
		EffectData.Kind.BURST_PROVING:
			for inst: StatusInstance in target.statuses.values():
				if inst.data.burst_on_death:
					var st: int = inst.stacks
					var id: StringName = inst.data.id
					_remove_status(target, id)
					_burst(target, st, credit)
					break
		EffectData.Kind.DAMAGE_PER_STACK:
			_deal_damage(source, target, _scaled(ctx, maxi(target.stacks(e.status), e.amount)), credit, false, &"effect")
		EffectData.Kind.ROTATE_INTENTS:
			var max_steps: int = maxi(e.max_rotation, ctx.rotation_up_to) if ctx != null and e.max_rotation > 0 else e.max_rotation
			for it: Intent in _rotate_intents(target, e.amount, source, max_steps):
				it.bonus_vs_monsters += e.bonus_vs_monsters
				it.reward_stars = maxi(it.reward_stars, e.reward_stars)
		EffectData.Kind.ADJACENT_MONSTERS_STATUS:
			for i: int in 6:
				var v: Unit = board.unit_at(target.hex + HexCoord.DIRECTIONS[i])
				if v != null and v.team == Unit.Team.MONSTERS:
					_apply_status(v, rules.status(e.status), 1, source)
		EffectData.Kind.TERRAIN:
			var td: StatusData = rules.status(e.status)
			var set_hexes: Array[Vector2i] = []
			for h: Vector2i in board.hexes():
				if HexCoord.distance_v(h, target.hex) <= e.radius:
					board.terrain[h] = td
					board.terrain_bells[h] = e.amount
					set_hexes.append(h)
			var te: BattleEvent = _emit(T.TERRAIN_SET, credit, target.id, e.amount, e.status)
			te.hexes = set_hexes
		EffectData.Kind.ADD_STARS:
			_add_stars(target, e.amount)
		EffectData.Kind.HASTEN:
			if target.hero != null:
				var cut: int = roundi(float(e.amount * rules.tick_rate) / 10.0)
				if e.group == &"hand":
					for i: int in target.hero.hand.clocks.size():
						if target.hero.hand.clocks[i].cut_ticks(cut, tick):
							_emit(T.COOLDOWN_READY, target.id, -1, i, target.hero.hand.clocks[i].id)
							_fill_slot(target, i)
				elif target.hero.group(e.group).cut_ticks(cut, tick):
					_emit(T.COOLDOWN_READY, target.id, -1, 0, e.group)
		EffectData.Kind.ADD_DIE:
			if target.hero != null:
				target.hero.group(e.group).extra_dice.append(e.die)
				target.hero.group(e.group).extra_elements.append(e.element)
		EffectData.Kind.LOAD_DIE:
			if target.hero != null:
				target.hero.group(e.group).load_next = true
		EffectData.Kind.REROLL_FACE, EffectData.Kind.FLIP_FACE, EffectData.Kind.SET_FACE, EffectData.Kind.ATTUNE_FACE:
			_change_faces(e, target, source)
		EffectData.Kind.GIFT_FACE:
			_gift_faces(source, target, e.amount)
		EffectData.Kind.STEP_TO_TARGET:
			pass
		EffectData.Kind.BUTTER:
			if source != null and target.on_board():
				lay_butter(source, [target.hex])
		EffectData.Kind.EARLY_BELL:
			var at: int = tick + roundi(float(e.amount) * float(rules.tick_rate) / 10.0)
			if at < next_bell_tick:
				next_bell_tick = at
				if half_bell_tick > at:
					half_bell_tick = -1
				_emit(T.BELL_MOVED, credit, -1, at)
		EffectData.Kind.DOUBLE_OR_NOTHING:
			_double_or_nothing(e, source, target, ctx)
		EffectData.Kind.FLOOD:
			if ctx != null:
				_flood(source, ctx.hex, e.amount + ctx.area_bonus, e.value + ctx.bells_bonus)
		EffectData.Kind.GAUGE_ADD:
			_gain_gauge(target, e.amount)
		EffectData.Kind.MOVE_SUMMONS:
			_move_summons(source, ctx.direction if ctx != null and ctx.direction >= 0 else 0, e.amount + (ctx.push_bonus if ctx != null else 0), e.value)


## Double or Nothing: toss (1 + extra) coins, keep the best. Heads doubles
## every Pips face of the target (max 6) and the Pips gained hit a monster
## within `radius` of the player; tails halves them (0 is discarded) and the
## player takes `value` (Recoil).
func _double_or_nothing(e: EffectData, source: Unit, target: Unit, ctx: PlayContext) -> void:
	if target.hero == null:
		return
	var heads: bool = false
	for k: int in 1 + (ctx.tosses if ctx != null else 0):
		if rng.range_int(0, 1) == 1:
			heads = true
	_emit(T.COIN_TOSSED, credit_of(source), target.id, 1 if heads else 0)
	var gained: int = 0
	for f: Face in target.hero.tray.duplicate():
		if f.kind != Face.Kind.PIPS:
			continue
		if heads:
			var np: int = mini(f.pips * 2, 6)
			gained += np - f.pips
			f.pips = np
			_emit(T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
		else:
			f.pips = f.pips / 2
			if f.pips <= 0:
				target.hero.tray.erase(f)
				_emit(T.FACE_DISCARDED, target.id, -1, f.uid, &"halved")
			else:
				_emit(T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
	if heads and gained > 0 and source != null:
		_collect_debt(source, gained, e.radius)
	elif not heads and e.value > 0 and source != null:
		_deal_damage(null, source, e.value, -1, false, &"recoil")


func credit_of(u: Unit) -> int:
	return u.id if u != null else -1


## Whistle: each of `owner`'s moving summons moves up to `n` hexes in `dir`,
## the farthest along first. One that runs into a unit or wall Bumps; water stops it.
## Each Bump into an enemy unit also deals it `bump_hit` damage from `owner`'s card.
func _move_summons(owner: Unit, dir: int, n: int, bump_hit: int = 0) -> void:
	if owner == null:
		return
	var flock: Array[Unit] = []
	for v: Unit in units:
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
			var blocker: Unit = board.unit_at(nxt)
			if board.is_solid(nxt) or blocker != null:
				_emit(T.BUMPED, v.id, blocker.id if blocker != null else -1, n - k)
				_bump(v, blocker, (n - k) * rules.bump_damage_per_hex, owner.id, &"bump")
				if bump_hit > 0 and blocker != null and blocker.team != owner.team:
					_deal_damage(owner, blocker, bump_hit, owner.id, true, &"whistle")
				break
			if not board.can_stand(v, nxt):
				break
			board.place(v, nxt)
		if v.on_board() and v.hex != start:
			var ev: BattleEvent = _emit(T.MOVED, v.id, owner.id, HexCoord.distance_v(start, v.hex))
			ev.hex = v.hex
			_terrain_enter(v)


## Card verbs on dice (core rules 5.5). Faces are picked automatically:
## the least valuable faces first (Attune picks Essence of another element).
func _change_faces(e: EffectData, target: Unit, source: Unit = null) -> void:
	if target.hero == null:
		return
	var pool: Array[Face] = []
	for f: Face in target.hero.tray:
		match e.kind:
			EffectData.Kind.REROLL_FACE:
				if f.die != null:
					pool.append(f)
			EffectData.Kind.ATTUNE_FACE:
				if f.kind == Face.Kind.ESSENCE and f.element != e.element:
					pool.append(f)
			EffectData.Kind.FLIP_FACE:
				# Essence and Star faces do not change when flipped.
				if f.kind != Face.Kind.ESSENCE and f.kind != Face.Kind.STAR:
					pool.append(f)
			_:
				pool.append(f)
	if e.kind == EffectData.Kind.FLIP_FACE:
		# Core rules 5.5: with no pick, a Crack first, then the lowest Pips.
		pool.sort_custom(func(a: Face, b: Face) -> bool:
			var ra: int = _flip_rank(a)
			var rb: int = _flip_rank(b)
			return a.uid < b.uid if ra == rb else ra < rb)
	else:
		pool.sort_custom(func(a: Face, b: Face) -> bool:
			return a.uid < b.uid if a.worth() == b.worth() else a.worth() < b.worth())
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		match e.kind:
			EffectData.Kind.REROLL_FACE:
				var nf: Face = Face.from_token(f.die.faces[f.die.roll_index(rng)], f.die_element)
				f.copy_from(nf)
			EffectData.Kind.FLIP_FACE:
				var was_crack: bool = f.kind == Face.Kind.CRACK
				_flip(f)
				if was_crack and e.value > 0 and source != null:
					_collect_debt(source, e.value, e.radius)
			EffectData.Kind.SET_FACE:
				f.kind = Face.Kind.PIPS
				f.pips = e.value
				f.element = &""
			EffectData.Kind.ATTUNE_FACE:
				f.element = e.element
		_emit(T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))


static func _flip_rank(f: Face) -> int:
	match f.kind:
		Face.Kind.CRACK:
			return 0
		Face.Kind.PIPS:
			return f.pips
	return 100


## Damage to the lowest-HP monster within range of the source.
func _collect_debt(source: Unit, amount: int, reach: int) -> void:
	var best: Unit = null
	for m: Unit in monsters():
		if HexCoord.distance_v(source.hex, m.hex) <= reach and (best == null or m.hp < best.hp):
			best = m
	if best != null:
		_deal_damage(source, best, amount, source.id, false, &"effect")


func _flip(f: Face) -> void:
	match f.kind:
		Face.Kind.PIPS:
			var pr: Vector2i = f.die.pip_range() if f.die != null else Vector2i(1, 6)
			f.pips = pr.x + pr.y - f.pips
		Face.Kind.CRACK:
			f.kind = Face.Kind.STAR
		Face.Kind.BLANK:
			f.kind = Face.Kind.ESSENCE
			f.element = f.die_element
		Face.Kind.MOTION:
			f.kind = Face.Kind.WARD
		Face.Kind.WARD:
			f.kind = Face.Kind.MOTION


func _gift_faces(source: Unit, target: Unit, count: int) -> void:
	if source == null or source.hero == null or target.hero == null or source == target:
		return
	var pool: Array[Face] = source.hero.tray.duplicate()
	pool.sort_custom(func(a: Face, b: Face) -> bool:
		return a.uid < b.uid if a.worth() == b.worth() else a.worth() > b.worth())
	for i: int in mini(maxi(count, 1), pool.size()):
		var f: Face = pool[i]
		source.hero.tray.erase(f)
		var expires: int = f.expires_tick
		_add_face(target, f)
		f.expires_tick = expires


# --- Revive -----------------------------------------------------------------

func _cmd_revive(u: Unit, cmd: BattleCommand) -> void:
	var t: Unit = unit(cmd.target_id)
	if no_revive or t == null or t.hero == null or not t.hero.downed or HexCoord.distance_v(u.hex, t.hex) != 1:
		_reject(cmd, "cannot revive")
		return
	u.hero.channel_target = t.id
	u.hero.channel_end = tick + revive_ticks
	_emit(T.REVIVE_STARTED, u.id, t.id, revive_ticks)


func _interrupt_channel(u: Unit) -> void:
	if u.hero != null and u.hero.channel_target >= 0:
		u.hero.channel_target = -1
		u.hero.channel_end = -1


func _update_channels(t: int) -> void:
	for u: Unit in units:
		if u.hero == null or u.hero.channel_target < 0 or t < u.hero.channel_end:
			continue
		var target: Unit = unit(u.hero.channel_target)
		u.hero.channel_target = -1
		if target != null and target.hero.downed and HexCoord.distance_v(u.hex, target.hex) == 1:
			target.hero.downed = false
			target.hp = mini(revive_hp, target.max_hp)
			_emit(T.REVIVED, u.id, target.id, target.hp)


# --- The Bell ---------------------------------------------------------------

func _ring_bell(t: int) -> void:
	bell_index += 1
	last_bell_tick = t
	next_bell_tick = t + bell_ticks
	half_bell_tick = t + half_ticks
	_emit(T.BELL, -1, -1, bell_index)
	# Resonance (core rules 3) lands with the ring, before due intents.
	_apply_resonance()
	_end_ripostes()
	for u: Unit in units:
		if u.hero != null:
			u.hero.turnabout_this_bell = 0
	# 1. Hero actions on this tick already resolved. 2-3. Due intents.
	_resolve_due(Unit.Team.HEROES, false)
	_resolve_due(Unit.Team.MONSTERS, false)
	if undamaged_heal > 0:
		for m: Unit in monsters():
			if not m.damaged_since_bell:
				_heal(m, undamaged_heal, null)
	for u: Unit in units:
		u.damaged_since_bell = false
	# 4. Ward is removed.
	for u: Unit in units:
		u.ward = 0
	# 5. Statuses, Rites, summons, bleed-out, terrain tick.
	_summons_tend()
	_tick_statuses()
	_lamps_tend()
	_tick_summons()
	_tick_rites()
	_tick_downed()
	_tick_terrain()
	_tick_butter()
	_tick_flood()
	# 6. Surfacing.
	_surface()
	# 7. Monsters move and declare; summons declare.
	_order_counter = 0
	for m: Unit in monsters():
		_monster_act(m)
	for v: Unit in units:
		if v.kind == Unit.Kind.SUMMON and v.alive:
			_summon_act(v)
	_leviathan_surge()
	_declare_holds()
	# 8. Wellsprings for the next Bell start bubbling.
	_bubble()


## Each Bell removes `resonance_seconds` from that hero's Satchel cooldown.
func _apply_resonance() -> void:
	for u: Unit in units:
		if u.hero == null or u.hero.class_data == null:
			continue
		var seconds: float = u.hero.class_data.resonance_seconds
		if seconds <= 0.0:
			continue
		var g: GroupState = u.hero.group(&"satchel")
		if g.cut_ticks(rules.seconds_to_ticks(seconds), tick):
			_emit(T.COOLDOWN_READY, u.id, -1, 0, &"satchel")


func _half_bell(_t: int) -> void:
	_emit(T.HALF_BELL, -1, -1, bell_index)
	_resolve_due(Unit.Team.MONSTERS, true)


func _resolve_due(team: Unit.Team, half: bool) -> void:
	var due: Array[Intent] = []
	for it: Intent in intents:
		var owner: Unit = unit(it.owner_id)
		var it_team: Unit.Team = Unit.Team.MONSTERS if it.canal else (owner.team if owner != null else team)
		if (owner == null and not it.canal) or it_team != team:
			continue
		var ready: bool
		if half:
			ready = it.snap and it.due_bell == bell_index
		else:
			ready = (not it.snap and it.due_bell <= bell_index) or (it.snap and it.due_bell < bell_index)
		if ready:
			due.append(it)
	due.sort_custom(func(a: Intent, b: Intent) -> bool:
		return a.order < b.order if a.declared_tick == b.declared_tick else a.declared_tick < b.declared_tick)
	for it: Intent in due:
		if intents.has(it):
			_resolve_intent(it)


func _resolve_intent(it: Intent) -> void:
	intents.erase(it)
	var owner: Unit = unit(it.owner_id)
	if not it.canal and (owner == null or not owner.alive):
		_emit(T.TELEGRAPH_CANCELLED, it.owner_id, -1, it.uid, &"owner died")
		return
	var hexes: Array[Vector2i] = intent_hexes(it)
	var enrage: int = 0
	var flock: StatusData = null
	if owner != null:
		enrage = owner.enrage
		owner.enrage = 0
		flock = _flock(owner)
		if owner.hero != null and owner.hero.held_by == it.uid:
			_release_hold(owner)
	var e: BattleEvent = _emit(T.TELEGRAPH_RESOLVED, owner.id if owner != null else -1, -1, it.uid, it.data.id, "dread" if it.data.dread else "")
	e.hexes = hexes
	var victims: Array[Unit] = []
	for h: Vector2i in hexes:
		var v: Unit = board.unit_at(h)
		if v != null and v != owner and v.on_board() and not (it.data.spares_allies and v.team == owner.team):
			victims.append(v)
	var prev: StringName = _card_override
	for v: Unit in victims:
		var credit: int = owner.id if owner != null else -1
		_card_override = prev
		if owner != null and owner.kind == Unit.Kind.SUMMON:
			credit = owner.owner_id
			_card_override = owner.summon_card
		elif v.team == Unit.Team.MONSTERS:
			credit = it.redirected_by
			if credit >= 0:
				_card_override = it.redirect_card
		var dmg: int = it.damage + enrage
		if flock != null and flock.flock_damage > 0:
			dmg = flock.flock_damage
		if v.team == Unit.Team.MONSTERS:
			dmg += it.bonus_vs_monsters
			if it.reward_stars > 0 and it.redirected_by >= 0:
				var rh: Unit = unit(it.redirected_by)
				if rh != null and rh.hero != null and rh.alive:
					_add_stars(rh, it.reward_stars)
				it.reward_stars = 0
		# Dread (core rules 6.4): 4+ Ward braces for half damage and no Stagger.
		var dread_hero: bool = it.data.dread and v.hero != null
		var braced: bool = dread_hero and v.ward >= rules.brace_ward
		if braced:
			dmg = dmg * rules.brace_damage_percent / 100
			v.hero.braced += 1
			_emit(T.BRACED, owner.id if owner != null else -1, v.id, dmg, it.data.id)
		var lost: int = _deal_damage(owner, v, dmg, credit, false, it.data.id)
		if dread_hero and not braced and v.on_board() and not v.hero.downed:
			_stagger(v, it)
		if owner != null and owner.team == Unit.Team.MONSTERS and v.team == Unit.Team.MONSTERS and lost >= 0 and it.damage > 0:
			_turnabout()
		if it.data.status != &"" and v.on_board():
			var st: int = flock.flock_status_stacks if flock != null and flock.flock_status_stacks > 0 else it.data.status_stacks
			_apply_status(v, rules.status(it.data.status), st, unit(credit) if credit >= 0 else owner)
		if it.push > 0 and v.on_board() and owner != null:
			var dir: int = it.facing if it.data.anchor == IntentData.Anchor.AIMED else HexCoord.direction_between(owner.hex, v.hex)
			_push(v, dir, it.push, credit)
	_card_override = prev
	var actor: int = owner.id if owner != null else -1
	for h: Vector2i in hexes:
		if board.is_building(h):
			_damage_building(h, it.damage + enrage, actor, it.data.id)
	if it.snap and owner != null and owner.alive and owner.enemy != null:
		var g: GuardData = _active_guard(owner, GuardData.Kind.RIPOSTE)
		if g != null and g.when == GuardData.When.AFTER_SNAP:
			owner.riposte_due = true


## Core rules 6.4: every locked hand slot and dice group on cooldown gains
## the Stagger time, and every ready slot locks for it (its card stays).
func _stagger(u: Unit, it: Intent) -> void:
	var h: HeroState = u.hero
	var ticks: int = rules.seconds_to_ticks(rules.stagger_seconds)
	for g: GroupState in h.hand.clocks:
		if g.is_ready():
			g.lock_at_least(ticks, tick)
		else:
			g.add_ticks(ticks, tick)
	for gid: StringName in HeroState.DICE_GROUPS:
		var dg: GroupState = h.group(gid)
		if not dg.is_ready():
			dg.add_ticks(ticks, tick)
	h.staggered += 1
	_emit(T.STAGGERED, it.owner_id, u.id, ticks, it.data.id)


# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.
func _raise_riposte(m: Unit, g: GuardData) -> void:
	m.riposte = g
	m.riposte_due = false
	_emit(T.RIPOSTE_RAISED, m.id, -1, g.parry_damage, g.id)


func _end_ripostes() -> void:
	for m: Unit in units:
		if m.riposte != null:
			m.riposte = null
			_emit(T.RIPOSTE_ENDED, m.id, -1, 0, &"riposte")


## True when a hero card or Move by `hero_u` hitting `target` is parried.
func parries(hero_u: Unit, target: Unit) -> bool:
	return target.riposte != null and hero_u != null and hero_u.is_hero() and target.team != hero_u.team and target.on_board()


## A parried hit: the target takes nothing and the hero takes the parry damage.
func _parry(hero_u: Unit, target: Unit, cause: StringName) -> void:
	var dmg: int = target.riposte.parry_damage
	_emit(T.PARRIED, target.id, hero_u.id, dmg, cause)
	hero_u.hero.parried += 1
	var lost: int = _deal_damage(target, hero_u, dmg, target.id, false, &"riposte")
	if hero_u.hero != null:
		hero_u.hero.guard_damage_taken += lost


## A push, pull, Bump or skid collision breaks the whole Barnacle shell.
func _break_shell(u: Unit, cause: StringName) -> void:
	if u == null or u.shell <= 0:
		return
	var had: int = u.shell
	u.shell = 0
	_emit(T.SHELL_BROKEN, -1, u.id, had, cause)


## Barnacle shell on `target` against a hit of `dmg` from `source`. Returns
## the damage left over for Ward and HP.
func _shell_hit(source: Unit, target: Unit, dmg: int, cause: StringName) -> int:
	if target.shell <= 0 or dmg <= 0:
		return dmg
	var g: GuardData = target.shell_guard
	if dmg >= g.break_damage:
		_break_shell(target, cause)
		return dmg
	var absorbed: int = mini(target.shell, dmg)
	target.shell -= absorbed
	_emit(T.SHELL_ABSORBED, source.id if source != null else -1, target.id, absorbed, cause, str(target.shell))
	if target.shell == 0:
		_emit(T.SHELL_BROKEN, -1, target.id, 0, cause)
	if absorbed == dmg and source != null and source != target and source.on_board() and g.reflect_damage > 0 and cause != &"barnacle" and cause != &"riposte":
		var lost: int = _deal_damage(target, source, g.reflect_damage, target.id, false, &"barnacle")
		if source.hero != null:
			source.hero.guard_damage_taken += lost
	return dmg - absorbed


func _turnabout() -> void:
	for u: Unit in heroes():
		if u.active() and u.hero.turnabout_this_bell < rules.turnabout_max_per_bell:
			u.hero.turnabout_this_bell += 1
			_emit(T.TURNABOUT, -1, u.id, rules.turnabout_stars)
			_add_stars(u, rules.turnabout_stars)


func _tick_statuses() -> void:
	for u: Unit in units:
		if not u.on_board():
			continue
		var heal: int = u.status_sum(&"heal_per_bell")
		if heal > 0:
			_heal(u, heal, u)
		for id: StringName in u.statuses.keys():
			if not u.statuses.has(id):
				continue
			var inst: StatusInstance = u.statuses[id]
			var frozen: bool = false
			for other: StatusInstance in u.statuses.values():
				if other.data.freezes_status == id:
					frozen = true
			if not frozen:
				inst.stacks = mini(inst.stacks - inst.data.decay_per_bell + inst.data.growth_per_bell, maxi(inst.data.max_stacks, 1))
				inst.sync_stacks()
			if inst.bells_left > 0:
				inst.bells_left -= 1
				if inst.bells_left == 0:
					_remove_status(u, id)
					continue
			if inst.stacks <= 0:
				_remove_status(u, id)
		for id: StringName in u.statuses.keys():
			var link: StringName = u.statuses[id].data.ends_with
			if link != &"" and not u.statuses.has(link):
				_remove_status(u, id)
		if board.terrain.has(u.hex):
			_terrain_enter(u)


func _tick_rites() -> void:
	for u: Unit in heroes():
		var h: HeroState = u.hero
		for i: int in range(h.rites.size() - 1, -1, -1):
			var rec: HeroState.RiteRecord = h.rites[i]
			var live: bool = false
			for id: int in rec.target_ids:
				var t: Unit = unit(id)
				if t != null and t.has_status(rec.status_id):
					live = true
			for id: int in rec.summon_ids:
				var v: Unit = unit(id)
				if v != null and v.alive:
					live = true
			if not live:
				h.rites.remove_at(i)
				_emit(T.RITE_ENDED, u.id, -1, 0, rec.card_id)


func _tick_summons() -> void:
	for v: Unit in units:
		if v.kind != Unit.Kind.SUMMON or not v.alive or v.bells_left <= 0:
			continue
		v.bells_left -= 1
		if v.bells_left == 0:
			_expire_summon(v)


func _expire_summon(v: Unit) -> void:
	v.alive = false
	board.remove(v)
	for it: Intent in live_intents_of(v):
		intents.erase(it)
	_emit(T.SUMMON_EXPIRED, v.owner_id, v.id, 0, v.name)


func _tick_downed() -> void:
	for u: Unit in heroes():
		if u.hero.downed:
			u.hero.bleed_bells -= 1
			if u.hero.bleed_bells <= 0:
				_make_ghost(u)


func _tick_terrain() -> void:
	for h: Vector2i in board.terrain_bells.keys():
		board.terrain_bells[h] -= 1
		if board.terrain_bells[h] <= 0:
			board.terrain_bells.erase(h)
			board.terrain.erase(h)


func _surface() -> void:
	if wellsprings_sealed:
		_bubbling.clear()
		return
	for s: Spawn in _bubbling:
		var occupant: Unit = board.unit_at(s.hex)
		if occupant != null:
			_deal_damage(null, occupant, rules.surfacing_damage, -1, false, &"surfacing")
		var m: Unit = _spawn_monster(s.enemy, s.hex)
		var e: BattleEvent = _emit(T.SURFACED, -1, m.id, m.hp, m.name)
		e.hex = m.hex
	_bubbling.clear()


## Most monsters on the board at once (core rules 11).
func monster_cap() -> int:
	return rules.monster_cap_base + rules.monster_cap_per_player * setup.heroes.size()


## Boss adds on the board at once. Further adds stay queued until one dies.
func add_alive_cap() -> int:
	return 4 + 2 * setup.heroes.size()


func _adds_alive() -> int:
	var n: int = 0
	for m: Unit in monsters():
		if m.enemy == null or not m.enemy.boss:
			n += 1
	return n


func _bubble() -> void:
	if wellsprings_sealed:
		return
	var room: int = monster_cap() - monsters().size() - _bubbling.size()
	if setup.encounter != null and setup.encounter.boss != null:
		room = mini(room, add_alive_cap() - _adds_alive() - _bubbling.size())
	var active: Array[Vector2i] = []
	for i: int in mini(wellspring_count, board.arena.wellsprings.size()):
		active.append(board.arena.wellsprings[i])
	if active.is_empty():
		return
	var used: int = 0
	for s: Spawn in _spawn_queue.duplicate():
		if s.bell > bell_index + 1:
			continue
		if used >= active.size() or used >= room:
			s.bell = bell_index + 2
			continue
		s.hex = active[_ws_cursor % active.size()]
		_ws_cursor += 1
		used += 1
		_spawn_queue.erase(s)
		_bubbling.append(s)
		var e: BattleEvent = _emit(T.WELLSPRING_BUBBLING, -1, -1, 0, s.enemy.id)
		e.hex = s.hex


# --- Boss phases (Night 1: Old Gloam) ---------------------------------------

func _build_boss_encounter(enc: EncounterData) -> void:
	var boss: EnemyData = enc.boss
	var spawns: Array[Vector2i] = board.arena.monster_spawns
	var want: Vector2i = spawns[0] if not spawns.is_empty() else Vector2i.ZERO
	_spawn_monster(boss, want)
	# 1-player add budget. The party threat curve is not applied; each phase's
	# list is repeated once per player in `_scaled_roster`.
	_add_shares = _add_shares_for(boss, _solo_add_threat(enc))
	for i: int in boss.phases.size():
		var adds: BossAddsData = boss.phases[i].adds
		if adds != null and adds.every_bells > 0:
			_queue_batched(adds, _add_shares[i])


## Add threat at 1 player. Fathom scales it; party size does not.
func _solo_add_threat(enc: EncounterData) -> int:
	var fathom_num: int = 100 + setup.fathom * rules.fathom_threat_percent
	return (rules.base_threat * fathom_num * enc.add_threat_percent) / 10000


## Share of the 1-player add threat for each phase. Earlier phases take their
## percent, floored. The last phase that has adds takes what is left.
func _add_shares_for(boss: EnemyData, add_threat: int) -> Array[int]:
	var shares: Array[int] = []
	shares.resize(boss.phases.size())
	shares.fill(0)
	var idxs: Array[int] = []
	for i: int in boss.phases.size():
		var adds: BossAddsData = boss.phases[i].adds
		if adds != null and adds.threat_percent > 0 and not adds.enemies.is_empty():
			idxs.append(i)
	var used: int = 0
	for k: int in idxs.size():
		var i: int = idxs[k]
		var share: int
		if k == idxs.size() - 1:
			share = maxi(add_threat - used, 0)
		else:
			share = (add_threat * boss.phases[i].adds.threat_percent) / 100
			used += share
		shares[i] = share
	return shares


## Monsters bought with `budget` threat. One enemy type spends as many as its
## threat divides. Several types each spend the same amount: the greatest
## total at most `budget / types` that every type's threat divides.
func _adds_roster(adds: BossAddsData, budget: int) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	if adds.enemies.is_empty() or budget <= 0:
		return out
	var counts: Array[int] = []
	counts.resize(adds.enemies.size())
	counts.fill(0)
	if adds.enemies.size() == 1:
		counts[0] = budget / maxi(adds.enemies[0].threat, 1)
	else:
		var spend: int = budget / adds.enemies.size()
		var changed: bool = true
		var guard: int = 0
		while changed and guard < 8:
			changed = false
			guard += 1
			for e: EnemyData in adds.enemies:
				var step: int = maxi(e.threat, 1)
				var snapped: int = (spend / step) * step
				if snapped != spend:
					spend = snapped
					changed = true
		for i: int in adds.enemies.size():
			counts[i] = spend / maxi(adds.enemies[i].threat, 1)
	var remaining: int = 0
	for n: int in counts:
		remaining += n
	var row: int = 0
	while remaining > 0:
		for i: int in adds.enemies.size():
			if row < counts[i]:
				out.append(adds.enemies[i])
				remaining -= 1
		row += 1
	var spent: int = 0
	for i: int in adds.enemies.size():
		spent += counts[i] * maxi(adds.enemies[i].threat, 1)
	# Indivisible threat rounds up to one Spawnling, not a Spawnling per point.
	if budget > spent:
		var extra: EnemyData = load("res://data/enemies/spawnling.tres") as EnemyData
		if extra != null:
			out.append(extra)
	return out


## The 1-player roster, repeated once per player.
func _scaled_roster(adds: BossAddsData, solo_share: int) -> Array[EnemyData]:
	var one: Array[EnemyData] = _adds_roster(adds, solo_share)
	var out: Array[EnemyData] = []
	var players: int = maxi(setup.heroes.size(), 1)
	for _n: int in players:
		for e: EnemyData in one:
			out.append(e)
	return out


func _queue_batched(adds: BossAddsData, budget: int) -> void:
	var roster: Array[EnemyData] = _scaled_roster(adds, budget)
	var idx: int = 0
	var bell: int = adds.first_bell
	var batch: int = maxi(adds.batch, 1)
	while idx < roster.size():
		var n: int = mini(batch, roster.size() - idx)
		for j: int in n:
			var s: Spawn = Spawn.new()
			s.enemy = roster[idx + j]
			s.bell = bell
			_spawn_queue.append(s)
		idx += n
		bell += adds.every_bells


func _queue_spread(adds: BossAddsData, budget: int) -> void:
	var roster: Array[EnemyData] = _scaled_roster(adds, budget)
	var span: int = maxi(adds.surface_bells, 1)
	# s.bell is the Bell the add surfaces on. Between Bells the next bubble
	# already passed, so the first one waits for the bubble after this one.
	var start: int = bell_index + 1
	if tick != last_bell_tick:
		start += 1
	for k: int in roster.size():
		var s: Spawn = Spawn.new()
		s.enemy = roster[k]
		s.bell = start + (k * span) / maxi(roster.size(), 1)
		_spawn_queue.append(s)


func _phase(m: Unit) -> BossPhaseData:
	if m.enemy == null or m.enemy.phases.is_empty():
		return null
	return m.enemy.phases[mini(m.phase_index, m.enemy.phases.size() - 1)]


func _active_intent(m: Unit) -> IntentData:
	var phase: BossPhaseData = _phase(m)
	if phase != null and phase.intent != null:
		return phase.intent
	return m.enemy.intent


func _active_alternate(m: Unit) -> IntentData:
	var phase: BossPhaseData = _phase(m)
	if phase != null:
		return phase.alternate_intent
	return m.enemy.alternate_intent


func _active_snap(m: Unit) -> IntentData:
	var phase: BossPhaseData = _phase(m)
	if phase != null:
		return phase.snap_intent
	return m.enemy.snap_intent


func _guard_in(guards: Array[GuardData], kind: GuardData.Kind) -> GuardData:
	for g: GuardData in guards:
		if g.kind == kind:
			return g
	return null


func _active_guard(m: Unit, kind: GuardData.Kind) -> GuardData:
	var phase: BossPhaseData = _phase(m)
	if phase != null:
		return _guard_in(phase.guards, kind)
	if m.enemy == null:
		return null
	return m.enemy.guard(kind)


func _check_boss_phase(m: Unit) -> void:
	if m.enemy == null or m.enemy.phases.is_empty():
		return
	while m.phase_index + 1 < m.enemy.phases.size():
		var nxt: BossPhaseData = m.enemy.phases[m.phase_index + 1]
		if m.hp * 100 >= nxt.hp_below_percent * m.max_hp:
			break
		m.phase_index += 1
		_enter_phase(m, nxt)


func _enter_phase(m: Unit, phase: BossPhaseData) -> void:
	for it: Intent in live_intents_of(m):
		intents.erase(it)
		_emit(T.TELEGRAPH_CANCELLED, m.id, -1, it.uid, &"phase")
	if m.riposte != null:
		m.riposte = null
		_emit(T.RIPOSTE_ENDED, m.id, -1, 0, &"phase")
	m.riposte_due = false
	var shell: GuardData = _guard_in(phase.guards, GuardData.Kind.BARNACLE)
	if shell != null and shell.shell > 0:
		m.shell = shell.shell
		m.shell_guard = shell
	else:
		m.shell = 0
		m.shell_guard = null
	if phase.adds != null and phase.adds.surface_bells > 0 and m.phase_index < _add_shares.size():
		_queue_spread(phase.adds, _add_shares[m.phase_index])
	if phase.seal_wellsprings:
		_seal_wellsprings()
	var detail: String = ""
	if phase.opening_intent != null:
		_declare_opening(m, phase.opening_intent)
		detail = String(phase.opening_intent.id)
		m.alternate_next = phase.opening_intent != phase.alternate_intent
	else:
		m.alternate_next = false
	if phase.seal_wellsprings:
		detail += ",sealed" if not detail.is_empty() else "sealed"
	_emit(T.PHASE_CHANGED, m.id, -1, m.phase_index, phase.id, detail)


## Opening telegraph from the boss's current hex, with no move. A Dread
## opening centres on the highest-HP hero who is not already under Dread.
## Between Bells the due Bell is one later, so the warning stays at least
## the intent's full Slow or Standard time.
func _declare_opening(m: Unit, data: IntentData) -> void:
	var targets: Array[Unit] = []
	for u: Unit in heroes():
		if u.active():
			targets.append(u)
	var facing: int = 0
	var marked: Array[Vector2i] = []
	if data.anchor == IntentData.Anchor.AIMED:
		if not targets.is_empty():
			facing = HexCoord.direction_between(m.hex, _nearest(m.hex, targets).hex)
	else:
		if data.dread:
			var free: Array[Unit] = []
			for u: Unit in targets:
				if dread_on(u).is_empty():
					free.append(u)
			if free.is_empty():
				return
			targets = free
		var centre: Vector2i = m.hex
		if data.centre_on_hero and not targets.is_empty():
			var best: Unit = targets[0]
			for u: Unit in targets:
				if u.hp > best.hp:
					best = u
			centre = _clamp_marked(m.hex, best.hex, data.marked_range)
		else:
			var reach: Dictionary[Vector2i, int] = {m.hex: 0}
			var plan: Array = _marked_plan(m, data, reach, targets)
			if plan.is_empty():
				if targets.is_empty():
					return
				centre = _clamp_marked(m.hex, _nearest(m.hex, targets).hex, data.marked_range)
			else:
				centre = plan[1]
		for o: Vector2i in data.offsets:
			marked.append(centre + o)
	_declare(m, data, facing, marked, false)
	if bell_index < 0 or tick != last_bell_tick:
		intents[intents.size() - 1].due_bell += 1


func _clamp_marked(from: Vector2i, target: Vector2i, range_hexes: int) -> Vector2i:
	var c: Vector2i = target
	var guard: int = 0
	while HexCoord.distance_v(c, from) > range_hexes and guard < 32:
		c += HexCoord.DIRECTIONS[HexCoord.direction_between(c, from)]
		guard += 1
	return c


func _seal_wellsprings() -> void:
	wellsprings_sealed = true
	_spawn_queue.clear()
	_bubbling.clear()


func _sink_canal_born(boss: Unit) -> void:
	for m: Unit in monsters():
		if not m.canal_born:
			continue
		m.hp = 0
		m.alive = false
		board.remove(m)
		for it: Intent in live_intents_of(m):
			intents.erase(it)
			_emit(T.TELEGRAPH_CANCELLED, m.id, -1, it.uid, &"fled")
		monsters_fled += 1
		_emit(T.FLED, boss.id, m.id, 0, m.name, "fled")


# --- Monster and summon behaviour (core rules 16.6) -------------------------

func _blocks_own_move(u: Unit) -> bool:
	for inst: StatusInstance in u.statuses.values():
		if inst.data.blocks_own_movement:
			return true
	return false


func _monster_act(m: Unit) -> void:
	_execute_act(m, _plan_act(m, bell_index, not live_intents_of(m).is_empty(), m.riposte_due))


## Fine Print's look at the next Bell: intents that resolve before monsters
## act are already gone, and a Snap that resolves first can owe Riposte.
func _preview_plan(m: Unit) -> ActPlan:
	var blocked: bool = false
	var due: bool = m.riposte_due
	var g: GuardData = _active_guard(m, GuardData.Kind.RIPOSTE)
	for it: Intent in live_intents_of(m):
		if _still_live_at_next_act(it):
			blocked = true
		elif it.snap and g != null and g.when == GuardData.When.AFTER_SNAP:
			due = true
	return _plan_act(m, bell_index + 1, blocked, due)


## True when `it` would still be live at the start of the next Bell's
## monster action (after that Bell resolves what is due, and after the
## half-Bell in between resolves a Snap).
func _still_live_at_next_act(it: Intent) -> bool:
	var next_bell: int = bell_index + 1
	if it.snap:
		return it.due_bell >= next_bell
	return it.due_bell > next_bell


func _to_planned(m: Unit, act: ActPlan) -> PlannedIntent:
	var p: PlannedIntent = PlannedIntent.new()
	p.monster_id = m.id
	p.data = act.data
	p.facing = posmod(act.facing + m.status_sum(&"rotates_declared_steps"), 6)
	p.stand_hex = act.move_to
	p.damage = act.data.damage + intent_damage_bonus
	p.push = act.data.push
	p.snap = act.snap
	for h: Vector2i in act.marked:
		p.marked_hexes.append(h)
	return p


func _execute_act(m: Unit, act: ActPlan) -> void:
	if act == null:
		return
	if act.riposte and not act.moves:
		_raise_riposte(m, _active_guard(m, GuardData.Kind.RIPOSTE))
		return
	if act.snap and act.declare and not act.moves:
		m.last_snap_bell = bell_index
		_declare(m, act.data, act.facing, [], true)
		return
	if act.moves:
		_monster_move(m, act.move_to, act.through_butter)
	if not m.on_board():
		return
	if act.riposte:
		m.facing = act.facing
		_raise_riposte(m, _active_guard(m, GuardData.Kind.RIPOSTE))
		return
	if not act.declare:
		return
	_declare(m, act.data, act.facing, act.marked, act.snap)
	if act.flip_alternate:
		m.alternate_next = not m.alternate_next


## The move and declaration `m` would make on Bell `act_bell`. `blocked`
## means a live intent already stops it. Returns null when it would do nothing.
func _plan_act(m: Unit, act_bell: int, blocked: bool, riposte_due: bool) -> ActPlan:
	if blocked or m.enemy == null:
		return null
	var targets: Array[Unit] = []
	for u: Unit in heroes():
		if u.active():
			targets.append(u)
	if targets.is_empty():
		return null
	var act: ActPlan = ActPlan.new()
	act.move_to = m.hex
	if riposte_due:
		act.riposte = true
		return act
	var snap: IntentData = _active_snap(m)
	if snap != null and act_bell - m.last_snap_bell >= rules.snap_every_bells:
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
	var own_steps: int = 0 if _blocks_own_move(m) else m.move
	var reach: Dictionary[Vector2i, int] = board.reachable(m, own_steps, true)
	# Monsters avoid butter unless it is the only way to get closer to a hero.
	var through_butter: bool = false
	if not board.butter.is_empty() and own_steps > 0:
		var now_d: int = HexCoord.distance_v(m.hex, _nearest(m.hex, targets).hex)
		var safe_hex: Vector2i = _toward(reach, targets)
		if HexCoord.distance_v(safe_hex, _nearest(safe_hex, targets).hex) >= now_d:
			var full: Dictionary[Vector2i, int] = board.reachable(m, own_steps)
			var bold_hex: Vector2i = _toward(full, targets)
			if HexCoord.distance_v(bold_hex, _nearest(bold_hex, targets).hex) < now_d:
				reach = full
				through_butter = true
	act.through_butter = through_butter
	var main: IntentData = _active_intent(m)
	var alt: IntentData = _active_alternate(m)
	var data: IntentData = main
	var alternating: bool = alt != null
	if alternating and m.alternate_next:
		data = alt
	var marked_choice: Array = []
	if data.anchor == IntentData.Anchor.MARKED:
		marked_choice = _marked_plan(m, data, reach, targets)
		if marked_choice.is_empty() and data != main:
			# No hero free of Dread in range: use the main intent this Bell.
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
				for h: Vector2i in _aimed_hexes(dest, raw):
					var v: Unit = board.unit_at(h)
					if v == null or v == m or not targets.has(v):
						continue
					if v.hp < best_hp or (v.hp == best_hp and steps < best_steps):
						best_hp = v.hp
						best_steps = steps
						best_hex = dest
						best_face = f
		act.moves = true
		var riposte: GuardData = _active_guard(m, GuardData.Kind.RIPOSTE)
		if best_face < 0:
			best_hex = _toward(reach, targets)
			best_face = HexCoord.direction_between(best_hex, _nearest(best_hex, targets).hex)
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
		return act
	if marked_choice.is_empty():
		marked_choice = _marked_plan(m, data, reach, targets)
	act.moves = true
	if marked_choice.is_empty() and data.dread:
		# Every hero in range is already under Dread: close in, declare nothing.
		act.move_to = _toward(reach, targets)
		return act
	var best_hex_m: Vector2i = m.hex
	var best_center: Vector2i = m.hex
	if marked_choice.is_empty():
		best_hex_m = _toward(reach, targets)
		var near: Unit = _nearest(best_hex_m, targets)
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
	for o: Vector2i in data.offsets:
		act.marked.append(best_center + o)
	act.flip_alternate = alternating
	return act


## Best placement of a marked intent: [hex to move to, centre], or [] when it
## covers no hero. Ties break toward buildings (more building hexes, then
## fewer steps). A Dread intent never covers a hero another Dread intent
## already targets (core rules 6.4); `centre_on_hero` centres it on a hero.
func _marked_plan(m: Unit, data: IntentData, reach: Dictionary[Vector2i, int], targets: Array[Unit]) -> Array:
	var taken: Array[Unit] = []
	if data.dread:
		for u: Unit in targets:
			if not dread_on(u).is_empty():
				taken.append(u)
	var centres: Array[Vector2i] = []
	if data.centre_on_hero:
		for u: Unit in targets:
			if not taken.has(u):
				centres.append(u.hex)
	else:
		centres = board.hexes()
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
			for o: Vector2i in data.offsets:
				var hex: Vector2i = c + o
				var v: Unit = board.unit_at(hex)
				if v != null and targets.has(v):
					if taken.has(v):
						count = -1000
					count += 1
				elif board.is_building(hex):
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
		var near: Unit = _nearest(h, candidates)
		var d: int = HexCoord.distance_v(h, near.hex)
		if d < best_d or (d == best_d and reach[h] < best_steps):
			best_d = d
			best_steps = reach[h]
			best = h
	return best


## Walks `m` to `to` hex by hex along a shortest path; entering butter hands
## the movement over to a skid (monsters) or glide (summons).
func _monster_move(m: Unit, to: Vector2i, through_butter: bool = false) -> void:
	if to == m.hex:
		return
	if board.butter.is_empty():
		_move(m, to)
		return
	board.reachable(m, maxi(m.move, HexCoord.distance_v(m.hex, to)), not through_butter and m.team == Unit.Team.MONSTERS)
	var path: Array[Vector2i] = board.path_to(to)
	if path.is_empty():
		_move(m, to)
		return
	var from: Vector2i = m.hex
	for h: Vector2i in path:
		var dir: int = HexCoord.direction_between(m.hex, h)
		board.place(m, h)
		if board.butter.has(h):
			var e: BattleEvent = _emit(T.MOVED, m.id, -1, HexCoord.distance_v(from, h))
			e.hex = h
			_enter_butter(m, dir, -1)
			return
	var e2: BattleEvent = _emit(T.MOVED, m.id, -1, HexCoord.distance_v(from, m.hex))
	e2.hex = m.hex
	_terrain_enter(m)


## `owner` null declares for the canal (Leviathan Surge).
func _declare(owner: Unit, data: IntentData, facing: int, marked: Array[Vector2i], snap: bool) -> void:
	var it: Intent = Intent.new()
	it.uid = _next_uid
	_next_uid += 1
	it.canal = owner == null
	it.owner_id = owner.id if owner != null else -1
	it.data = data
	_order_counter += 1
	it.order = _order_counter
	it.declared_tick = tick
	it.declared_bell = bell_index
	it.snap = snap or data.speed == IntentData.Speed.SNAP
	if it.snap:
		it.due_bell = bell_index
	elif data.speed == IntentData.Speed.SLOW:
		it.due_bell = bell_index + rules.slow_delay_bells
	else:
		it.due_bell = bell_index + rules.standard_delay_bells
	it.facing = posmod(facing + (owner.status_sum(&"rotates_declared_steps") if owner != null else 0), 6)
	it.marked_hexes = marked
	it.damage = data.damage + (intent_damage_bonus if owner == null or owner.team == Unit.Team.MONSTERS else 0)
	it.push = data.push
	intents.append(it)
	var detail: String = it.speed_name() + (",dread" if data.dread else "")
	var e: BattleEvent = _emit(T.TELEGRAPH_STARTED, it.owner_id, -1, it.damage, data.id, detail)
	e.hexes = it.hexes(owner.hex if owner != null else Vector2i.ZERO)


## Core rules 12.1: from the surge Fathom, every few Bells the canal
## declares a Dread intent centred on each hero not already under Dread.
func _leviathan_surge() -> void:
	var data: IntentData = rules.surge_intent
	if data == null or setup.fathom < rules.surge_from_fathom or rules.surge_every_bells <= 0:
		return
	if bell_index <= 0 or bell_index % rules.surge_every_bells != 0:
		return
	for u: Unit in heroes():
		if not u.active() or not dread_on(u).is_empty():
			continue
		var hexes: Array[Vector2i] = []
		for o: Vector2i in data.offsets:
			hexes.append(u.hex + o)
		_declare(null, data, 0, hexes, false)


func _summon_act(v: Unit) -> void:
	var foes: Array[Unit] = monsters()
	if foes.is_empty():
		return
	if v.move > 0 and live_intents_of(v).is_empty() and not _blocks_own_move(v):
		_monster_move(v, _toward(board.reachable(v, v.move), foes))
	_summon_declare(v)


func _summon_declare(v: Unit) -> void:
	var data: IntentData = v.summon.intent
	if data == null or not live_intents_of(v).is_empty():
		return
	var best_face: int = -1
	var best_hp: int = 1000000
	for f: int in 6:
		for o: Vector2i in data.offsets:
			var t: Unit = board.unit_at(v.hex + HexCoord.rotate_v(o, f))
			if t != null and t.team == Unit.Team.MONSTERS and t.alive and t.hp < best_hp:
				best_hp = t.hp
				best_face = f
	if best_face >= 0:
		_declare(v, data, best_face, [], false)


func _check_end(t: int) -> void:
	var any_hero: bool = false
	for u: Unit in heroes():
		if u.active():
			any_hero = true
	if not any_hero:
		_finish("loss")
	elif monsters().is_empty() and _spawn_queue.is_empty() and _bubbling.is_empty():
		_finish("win")
	elif t >= max_ticks:
		_finish("timeout")


func _finish(result_name: String) -> void:
	if result_name == "loss":
		_fall_buildings(board.building_hexes(), &"loss")
	ended = true
	outcome = result_name
	_emit(T.BATTLE_ENDED, -1, -1, tick, StringName(result_name))


## An intent's damage on one building hex. At 0 HP the building falls.
func _damage_building(h: Vector2i, amount: int, actor: int, cause: StringName) -> void:
	if amount <= 0 or not board.is_building(h):
		return
	var before: int = board.building_hp_of(h)
	var lost: int = mini(amount, before)
	if lost <= 0:
		return
	board.building_hp[h] = before - lost
	var hit: BattleEvent = _emit(T.BUILDING_DAMAGED, actor, -1, lost, cause)
	hit.hex = h
	if before - lost <= 0:
		var one: Array[Vector2i] = []
		one.append(h)
		_fall_buildings(one, &"damage")


## Standing buildings in `hexes` become street. `reason` is "damage" or "loss".
func _fall_buildings(hexes: Array[Vector2i], reason: StringName) -> void:
	var gone: Array[Vector2i] = []
	for h: Vector2i in hexes:
		if not board.is_building(h):
			continue
		board.fall_building(h)
		buildings_fallen += 1
		gone.append(h)
	if gone.is_empty():
		return
	var ev: BattleEvent = _emit(T.BUILDING_FELL, -1, -1, gone.size(), reason)
	ev.hexes = gone
	if gone.size() == 1:
		ev.hex = gone[0]


static func _round2(v: float) -> float:
	return roundf(v * 100.0) / 100.0
