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

var _effects: BattleEffects
var _movement: BattleMovement
var _damage: BattleDamage
var _intents: BattleIntents
var _spawning: BattleSpawning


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
	_effects = BattleEffects.new(self)
	_movement = BattleMovement.new(self)
	_damage = BattleDamage.new(self)
	_intents = BattleIntents.new(self)
	_spawning = BattleSpawning.new(self)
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
	return _intents.hostile(it)


## Live Dread intents covering hero `u` now.
func dread_on(u: Unit) -> Array[Intent]:
	return _intents.dread_on(u)


## Tick an intent will resolve on, assuming no Early Bell.
func intent_due_tick(it: Intent) -> int:
	return _intents.intent_due_tick(it)


## Current hexes of an intent.
func intent_hexes(it: Intent) -> Array[Vector2i]:
	return _intents.intent_hexes(it)


## Aimed hexes the attack actually reaches. A building is included and stops
## the ray. An object that blocks lines is included and stops the ray behind
## it. A wall does not stop the ray (core rules 1, 6.2).
func _aimed_hexes(from: Vector2i, hexes: Array[Vector2i]) -> Array[Vector2i]:
	return _intents._aimed_hexes(from, hexes)


## Fine Print (class overview): the intent each monster within the viewer's
## `fine_print_range` plans to declare at the next Bell. Empty when the
## viewer cannot act, has no range, or no monster in range would declare.
## Reads the board as it stands: no events, no movement, no RNG.
func planned_intents(viewer: Unit) -> Array[PlannedIntent]:
	return _intents.planned_intents(viewer)


## Hexes a planned intent would show, with the same line blocking as
## intent_hexes(): a building stops the ray, a wall does not.
func planned_hexes(p: PlannedIntent) -> Array[Vector2i]:
	return _intents.planned_hexes(p)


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
	return _spawning.pending_spawns()


## Places a monster directly (scripted encounters and tests).
func spawn_monster(e: EnemyData, h: Vector2i) -> Unit:
	return _spawning.spawn_monster(e, h)


## Places `owner`'s summon or object `s` on `h` as a Calls card would
## (scripted fights and tests).
func spawn_summon(owner: Unit, s: SummonData, h: Vector2i) -> Unit:
	return _spawning.spawn_summon(owner, s, h)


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
	if not h.dice_group_ids().has(cmd.group):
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
		for gid: StringName in h.dice_group_ids():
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
	_spawning._apply_party_settings()


func _spawn_hero(hs: HeroSetup, index: int) -> void:
	_spawning._spawn_hero(hs, index)


func _build_encounter() -> void:
	_spawning._build_encounter()


func _new_unit(kind: Unit.Kind, team: Unit.Team, unit_name: StringName) -> Unit:
	return _spawning._new_unit(kind, team, unit_name)


func _place_new(u: Unit, want: Vector2i) -> void:
	_spawning._place_new(u, want)


func _spawn_monster(e: EnemyData, want: Vector2i) -> Unit:
	return _spawning._spawn_monster(e, want)


func _count_monsters_spawned() -> int:
	return _spawning._count_monsters_spawned()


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
		for gid: StringName in h.group_ids():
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
	if not h.dice_group_ids().has(cmd.group):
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
	return _movement._can_step_to(u, h)


func _cmd_step(u: Unit, cmd: BattleCommand) -> void:
	_movement._cmd_step(u, cmd)


## Drawback keywords paid as the card is played (core rules 5.8). `slot` is
## the played card's slot, or -1 for a Move (its Jam falls on the first slot).
## Recoil and Kick wait until the card has resolved (_apply_drawbacks_after).
func _apply_drawbacks(u: Unit, list: Array[DrawbackData], slot: int, targets: Array[Unit] = []) -> void:
	_movement._apply_drawbacks(u, list, slot, targets)


## Recoil and Kick, paid once the card has resolved (core rules 5.8). Kick
## pushes the player along `kick_dir` (-1: nothing to be kicked away from).
func _apply_drawbacks_after(u: Unit, list: Array[DrawbackData], kick_dir: int) -> void:
	_movement._apply_drawbacks_after(u, list, kick_dir)


## Direction a Kick pushes the player: straight back from a line card's
## direction, or away from the unit or hex it was aimed at. -1 for a card
## with nothing to be kicked away from (self, radius).
func _kick_direction(u: Unit, card: CardData, ctx: PlayContext, targets: Array[Unit]) -> int:
	return _movement._kick_direction(u, card, ctx, targets)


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
	return _movement._plan_move(u, cmd, paid_by)


func _has_face_cost(md: MoveData) -> bool:
	return _movement._has_face_cost(md)


func _pays_move(f: Face, md: MoveData, chosen: bool) -> bool:
	return _movement._pays_move(f, md, chosen)


## Extra reach from filled sockets ([M]).
func _move_bonus(md: MoveData, fills: Array[Face]) -> int:
	return _movement._move_bonus(md, fills)


## The hexes of a straight line from `u` in `dir`, up to the Move's reach,
## stopping at walls and water.
func _move_line(u: Unit, md: MoveData, dir: int, bonus: int) -> Array[Vector2i]:
	return _movement._move_line(u, md, dir, bonus)


## Every place `u`'s class Move can take it now, by verb (core rules 16.9).
## `bonus` is the reach added by sockets.
func _move_choices(u: Unit, md: MoveData, bonus: int) -> Array[MoveChoice]:
	return _movement._move_choices(u, md, bonus)


func _choice(dest: Vector2i, path: Array[Vector2i]) -> MoveChoice:
	return _movement._choice(dest, path)


## Free hexes within `steps` by any free path: the verb's fallback.
func _fallback_choices(u: Unit, steps: int) -> Array[MoveChoice]:
	return _movement._fallback_choices(u, steps)


## `u`'s living summons with id `summon_id` within `reach` hexes.
func _own_summons(u: Unit, summon_id: StringName, reach: int) -> Array[Unit]:
	return _movement._own_summons(u, summon_id, reach)


## Units beside `h` that have status `status_id`.
func _beside_status(h: Vector2i, status_id: StringName) -> Array[Unit]:
	return _movement._beside_status(h, status_id)


## The class Move (core rules 3.1). `paid_by` is a tapped Motion face: it
## pays the cost and the cooldown is ignored.
func _cmd_move(u: Unit, cmd: BattleCommand, paid_by: Face) -> void:
	_movement._cmd_move(u, cmd, paid_by)


## A Move that hits counts as a hero's card hit (core rules 3.1): Duet
## applies and allies take the friendly share.
func _move_hit(u: Unit, md: MoveData, v: Unit, dmg: int, ctx: PlayContext) -> void:
	_movement._move_hit(u, md, v, dmg, ctx)


## `u` and `v` trade hexes. Every telegraph on a hex now falls on whoever
## stands there; a monster swapped into another monster's intent is a
## redirect credited to `u` (a Turnabout when it lands).
func _swap(u: Unit, v: Unit) -> void:
	_movement._swap(u, v)


# --- Butter (core rules 8.1) --------------------------------------------------

## Lays `owner`'s butter on `hexes` (walls and water excluded).
func lay_butter(owner: Unit, hexes: Array[Vector2i]) -> void:
	_movement.lay_butter(owner, hexes)


func _melt_butter(hexes: Array[Vector2i]) -> void:
	_movement._melt_butter(hexes)


func _tick_flood() -> void:
	_movement._tick_flood()


func _flood(source: Unit, start: Vector2i, count: int, bells: int) -> void:
	_movement._flood(source, start, count, bells)


func _tick_butter() -> void:
	_movement._tick_butter()


## Called when `u` enters a butter hex moving in `dir`. Monsters, and heroes
## that were pushed, skid; moving summons glide; other heroes stay (they glide
## with their own Move). Returns true if the unit's movement was taken over.
func _enter_butter(u: Unit, dir: int, credit: int, pushed: bool = false) -> bool:
	return _movement._enter_butter(u, dir, credit, pushed)


## True if `u` skids when it enters butter: every monster, and a hero moved
## by a push.
func _skids_on_butter(u: Unit, pushed: bool) -> bool:
	return _movement._skids_on_butter(u, pushed)


## A unit (a monster, or a pushed hero) skids in `dir` until it would hit
## something or has skidded the rules' maximum. A collision hurts it and what
## it hit, allies included. Its live aimed intents move with it and turn to
## the skid direction. The skid counters count monsters only.
func _skid(m: Unit, dir: int, credit: int) -> void:
	_movement._skid(m, dir, credit)


func _move(u: Unit, to: Vector2i) -> void:
	_movement._move(u, to)


func _terrain_enter(u: Unit) -> void:
	_movement._terrain_enter(u)


## `mover` ran into `blocker` (null for a wall): both take `dmg`. An object
## with Bump extras adds damage and a status to the mover; a flocked summon
## takes no Bump damage.
## The pusher's credit and card take the Bump; an object's extra damage
## and status are credited to the object's owner and card.
func _bump(mover: Unit, blocker: Unit, dmg: int, credit: int, cause: StringName) -> void:
	_movement._bump(mover, blocker, dmg, credit, cause)


## Flocking (Scrap Shepherd): the owner's flock status if `v` is a summon
## beside enough summons of its own kind, else null.
func _flock(v: Unit) -> StatusData:
	return _movement._flock(v)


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
	return _movement._plan_push(target, from, dir, n)


## Pushes and returns the hexes actually moved.
func _push(target: Unit, dir: int, n: int, credit: int) -> int:
	return _movement._push(target, dir, n, credit)


func _pull(target: Unit, toward: Unit, n: int) -> void:
	_movement._pull(target, toward, n)


func _enter_canal(u: Unit, credit: int) -> void:
	_movement._enter_canal(u, credit)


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
	_effects._volley(u, card, targets, ctx)


## Applies a card's Volley percent, rounding halves up, and records the bonus.
func _scaled(ctx: PlayContext, amount: int) -> int:
	return _effects._scaled(ctx, amount)


func _heroes_in(hexes: Array[Vector2i]) -> Array[int]:
	return _intents._heroes_in(hexes)


func _threat_snapshot() -> Array[ThreatSnapshot]:
	return _intents._threat_snapshot()


## Core rules 5.3: the play killed or cancelled, delayed, rotated, or moved
## a threat off a hero (or moved a hero out of it).
func _answered(threats: Array[ThreatSnapshot]) -> bool:
	return _intents._answered(threats)


## What a filled socket adds to the play. Pure: a Ward socket's Ward is
## gained when the play commits (_gain_socket_ward).
func _apply_socket(u: Unit, s: SocketData, f: Face, ctx: PlayContext) -> void:
	_effects._apply_socket(u, s, f, ctx)


func _gain_socket_ward(u: Unit, sockets: Array[SocketData], fills: Array[Face]) -> void:
	_effects._gain_socket_ward(u, sockets, fills)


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
	return _effects._effect_of(card, kind)


## Damage the card's own damage effects deal `target` before the Volley
## percent, or -1 if they do not hit it. Pure.
func _card_damage(u: Unit, card: CardData, ctx: PlayContext, target: Unit) -> int:
	return _effects._card_damage(u, card, ctx, target)


func _apply_card_to(u: Unit, card: CardData, ctx: PlayContext, target: Unit) -> void:
	_effects._apply_card_to(u, card, ctx, target)


func _start_rite(u: Unit, card: CardData, ctx: PlayContext, targets: Array[Unit], placed: Unit = null) -> void:
	_effects._start_rite(u, card, ctx, targets, placed)


func _end_rite(u: Unit, rec: HeroState.RiteRecord) -> void:
	_effects._end_rite(u, rec)


func _summon(u: Unit, card: CardData, ctx: PlayContext) -> Unit:
	return _spawning._summon(u, card, ctx)


## Each Bell: objects such as Simmer's cauldron heal and feed adjacent allies.
func _summons_tend() -> void:
	_effects._summons_tend()


## Lamps act after statuses tick, so what they apply lasts until the next Bell.
func _lamps_tend() -> void:
	_effects._lamps_tend()


## A lamp's Bell (Lamp Network, Pilot Flame): monsters in range gain its
## status, plus any extra status from the owner's Rites.
func _lamp_tend(v: Unit, owner: Unit) -> void:
	_effects._lamp_tend(v, owner)


# --- Damage, healing, protection --------------------------------------------

func _credit_hero(credit: int) -> HeroState:
	return _damage._credit_hero(credit)


## Unit id of the hero credited through `credit` (a hero or its summon), or -1.
func _credit_unit(credit: int) -> int:
	return _damage._credit_unit(credit)


## Card credited for what `source` does with hero credit `credit`. An
## explicit `card` wins, then the indirect cause being resolved, then the
## card the credited hero is playing, then the card that placed a summon.
## Sets _resolved_indirect.
func _resolve_card(credit: int, source: Unit, card: StringName = AUTO_CARD) -> StringName:
	return _damage._resolve_card(credit, source, card)


## Adds `amount` HP removed from a monster to the credited hero and card,
## as the hero's own damage or, with `support`, as support damage. False if
## `credit` leads to no hero.
func _credit_damage(credit: int, card: StringName, amount: int, indirect: bool, support: bool = false) -> bool:
	return _damage._credit_damage(credit, card, amount, indirect, support)


## Deals damage. `card` names the card credited for it (AUTO_CARD works it
## out from the context); `extra` lists parts of `amount` credited to other
## sources. Statuses on the target that add damage (Exposed, Corroded,
## Salted) credit their own source for what they add.
func _deal_damage(source: Unit, target: Unit, amount: int, credit: int, from_card: bool, cause: StringName, gauge_gain: bool = true, card: StringName = AUTO_CARD, extra: Array[Share] = []) -> int:
	return _damage._deal_damage(source, target, amount, credit, from_card, cause, gauge_gain, card, extra)


## Binding Contract on `u` that still has a partner, or null.
func _bond_of(u: Unit) -> StatusInstance:
	return _damage._bond_of(u)


## DAMAGE event shares: the hit's own part, then each other credited part,
## merged by hero and card.
func _share_rows(credit: int, card: StringName, amount: int, others: Array[Share]) -> Array[Dictionary]:
	return _damage._share_rows(credit, card, amount, others)


func _on_zero_hp(u: Unit, credit: int) -> void:
	_damage._on_zero_hp(u, credit)


func _make_ghost(u: Unit) -> void:
	_damage._make_ghost(u)


func _kill(u: Unit, credit: int, from_link: bool = false) -> void:
	_damage._kill(u, credit, from_link)


## Flock: a killed summon drops `on_death_faces` into its owner's Tray.
## A downed or ghost owner gains none. Timer expiry does not come through here.
func _summon_death_face(dead: Unit) -> void:
	_damage._summon_death_face(dead)


## Let It In: heroes with a heal_on_death_of status heal when a unit carrying
## that status dies within the radius.
func _heal_on_death(dead: Unit) -> void:
	_damage._heal_on_death(dead)


func _burst(u: Unit, stacks: int, credit: int, card: StringName = AUTO_CARD) -> void:
	_damage._burst(u, stacks, credit, card)


func _heal(u: Unit, amount: int, source: Unit) -> void:
	_damage._heal(u, amount, source)


func _gain_ward(u: Unit, amount: int) -> void:
	_damage._gain_ward(u, amount)


func _gain_rind(u: Unit, amount: int) -> void:
	_damage._gain_rind(u, amount)


## At the Bell after a take-hold gauge maxes, the hero declares its intent
## towards the nearest unit and is held until it resolves.
func _declare_holds() -> void:
	_damage._declare_holds()


func _release_hold(u: Unit) -> void:
	_damage._release_hold(u)


func _gain_gauge(u: Unit, amount: int) -> void:
	_damage._gain_gauge(u, amount)


# --- Elements and statuses --------------------------------------------------

func _apply_element(source: Unit, target: Unit, element_id: StringName, stacks: int) -> void:
	_effects._apply_element(source, target, element_id, stacks)


## Whether `u` carries the lasting status of `element_id`.
func _primed_by(u: Unit, element_id: StringName) -> bool:
	return _effects._primed_by(u, element_id)


## Applies a status. `card` is the card credited for damage it causes
## later (AUTO_CARD works it out from the context).
func _apply_status(target: Unit, data: StatusData, stacks: int, source: Unit, bells: int = -1, card: StringName = AUTO_CARD) -> void:
	_effects._apply_status(target, data, stacks, source, bells, card)


func _remove_status(u: Unit, id: StringName) -> void:
	_effects._remove_status(u, id)


## Vents Pressure. `card` (AUTO_CARD = the card being played) is credited
## for the vent damage and everything its pushes cause.
##
## A vent from built-up stacks passes `sources` (StatusInstance.stack_sources):
## its damage is split between them by stacks, and `credit` and `card` (the
## last stack's) take the pushes. A forced vent (a card, or a combo whose
## primer was Pressure) gives half its damage to the cards that added the
## stacks, by stacks.
func _vent(u: Unit, push: int, pushed_status: StringName, credit: int, card: StringName = AUTO_CARD, sources: Array[Array] = []) -> void:
	_effects._vent(u, push, pushed_status, credit, card, sources)


## Shares of `amount` for every stack source other than (`credit`, `card`),
## in proportion to their stacks (largest remainders, then order). The rest
## stays with the caller's own credit.
func _split_by_stacks(amount: int, sources: Array[Array], credit: int, card: StringName) -> Array[Share]:
	return _effects._split_by_stacks(amount, sources, credit, card)


func _rotate_intents(target: Unit, steps: int, source: Unit, max_steps: int = 0, card: StringName = AUTO_CARD) -> Array[Intent]:
	return _intents._rotate_intents(target, steps, source, max_steps, card)


## Facing that hits the most monsters and fewest heroes (Shadowplay). With
## max_steps > 0 only facings 1 to max_steps steps either way are allowed.
func _best_redirect(owner: Unit, it: Intent, max_steps: int = 0) -> int:
	return _intents._best_redirect(owner, it, max_steps)


func _apply_effect(e: EffectData, source: Unit, target: Unit, ctx: PlayContext) -> void:
	_effects._apply_effect(e, source, target, ctx)


## Double or Nothing: toss (1 + extra) coins, keep the best. Heads doubles
## every Pips face of the target (max 6) and the Pips gained hit a monster
## within `radius` of the player; tails halves them (0 is discarded) and the
## player takes `value` (Recoil).
func _double_or_nothing(e: EffectData, source: Unit, target: Unit, ctx: PlayContext) -> void:
	_effects._double_or_nothing(e, source, target, ctx)


func credit_of(u: Unit) -> int:
	return _effects.credit_of(u)


## Whistle: each of `owner`'s moving summons moves up to `n` hexes in `dir`,
## the farthest along first. One that runs into a unit or wall Bumps; water stops it.
## Each Bump into an enemy unit also deals it `bump_hit` damage from `owner`'s card.
func _move_summons(owner: Unit, dir: int, n: int, bump_hit: int = 0) -> void:
	_movement._move_summons(owner, dir, n, bump_hit)


## Card verbs on dice (core rules 5.5). Faces are picked automatically:
## the least valuable faces first (Attune picks Essence of another element).
func _change_faces(e: EffectData, target: Unit, source: Unit = null) -> void:
	_effects._change_faces(e, target, source)


static func _flip_rank(f: Face) -> int:
	match f.kind:
		Face.Kind.CRACK:
			return 0
		Face.Kind.PIPS:
			return f.pips
	return 100


## Damage to the lowest-HP monster within range of the source.
func _collect_debt(source: Unit, amount: int, reach: int) -> void:
	_effects._collect_debt(source, amount, reach)


func _flip(f: Face) -> void:
	_effects._flip(f)


func _gift_faces(source: Unit, target: Unit, count: int) -> void:
	_effects._gift_faces(source, target, count)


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
	_intents._resolve_due(team, half)


func _resolve_intent(it: Intent) -> void:
	_intents._resolve_intent(it)


## Core rules 6.4: every locked hand slot and dice group on cooldown gains
## the Stagger time, and every ready slot locks for it (its card stays).
func _stagger(u: Unit, it: Intent) -> void:
	_damage._stagger(u, it)


# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.
func _raise_riposte(m: Unit, g: GuardData) -> void:
	_damage._raise_riposte(m, g)


func _end_ripostes() -> void:
	_damage._end_ripostes()


## True when a hero card or Move by `hero_u` hitting `target` is parried.
func parries(hero_u: Unit, target: Unit) -> bool:
	return _damage.parries(hero_u, target)


## A parried hit: the target takes nothing and the hero takes the parry damage.
func _parry(hero_u: Unit, target: Unit, cause: StringName) -> void:
	_damage._parry(hero_u, target, cause)


## A push, pull, Bump or skid collision breaks the whole Barnacle shell.
func _break_shell(u: Unit, cause: StringName) -> void:
	_damage._break_shell(u, cause)


## Barnacle shell on `target` against a hit of `dmg` from `source`. Returns
## the damage left over for Ward and HP.
func _shell_hit(source: Unit, target: Unit, dmg: int, cause: StringName) -> int:
	return _damage._shell_hit(source, target, dmg, cause)


func _turnabout() -> void:
	_damage._turnabout()


func _tick_statuses() -> void:
	_effects._tick_statuses()


func _tick_rites() -> void:
	_effects._tick_rites()


func _tick_summons() -> void:
	_spawning._tick_summons()


func _expire_summon(v: Unit) -> void:
	_spawning._expire_summon(v)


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
	_spawning._surface()


## Most monsters on the board at once (core rules 11).
func monster_cap() -> int:
	return _spawning.monster_cap()


## Boss adds on the board at once. Further adds stay queued until one dies.
func add_alive_cap() -> int:
	return _spawning.add_alive_cap()


func _adds_alive() -> int:
	return _spawning._adds_alive()


func _bubble() -> void:
	_spawning._bubble()


# --- Boss phases (Night 1: Old Gloam) ---------------------------------------

func _build_boss_encounter(enc: EncounterData) -> void:
	_spawning._build_boss_encounter(enc)


## Add threat at 1 player. Fathom scales it; party size does not.
func _solo_add_threat(enc: EncounterData) -> int:
	return _spawning._solo_add_threat(enc)


## Share of the 1-player add threat for each phase. Earlier phases take their
## percent, floored. The last phase that has adds takes what is left.
func _add_shares_for(boss: EnemyData, add_threat: int) -> Array[int]:
	return _spawning._add_shares_for(boss, add_threat)


## Monsters bought with `budget` threat. One enemy type spends as many as its
## threat divides. Several types each spend the same amount: the greatest
## total at most `budget / types` that every type's threat divides.
func _adds_roster(adds: BossAddsData, budget: int) -> Array[EnemyData]:
	return _spawning._adds_roster(adds, budget)


## The 1-player roster, repeated once per player.
func _scaled_roster(adds: BossAddsData, solo_share: int) -> Array[EnemyData]:
	return _spawning._scaled_roster(adds, solo_share)


func _queue_batched(adds: BossAddsData, budget: int) -> void:
	_spawning._queue_batched(adds, budget)


func _queue_spread(adds: BossAddsData, budget: int) -> void:
	_spawning._queue_spread(adds, budget)


func _phase(m: Unit) -> BossPhaseData:
	return _spawning._phase(m)


func _active_intent(m: Unit) -> IntentData:
	return _spawning._active_intent(m)


func _active_alternate(m: Unit) -> IntentData:
	return _spawning._active_alternate(m)


func _active_snap(m: Unit) -> IntentData:
	return _spawning._active_snap(m)


func _guard_in(guards: Array[GuardData], kind: GuardData.Kind) -> GuardData:
	return _spawning._guard_in(guards, kind)


func _active_guard(m: Unit, kind: GuardData.Kind) -> GuardData:
	return _spawning._active_guard(m, kind)


func _check_boss_phase(m: Unit) -> void:
	_spawning._check_boss_phase(m)


func _enter_phase(m: Unit, phase: BossPhaseData) -> void:
	_spawning._enter_phase(m, phase)


## Opening telegraph from the boss's current hex, with no move. A Dread
## opening centres on the highest-HP hero who is not already under Dread.
## Between Bells the due Bell is one later, so the warning stays at least
## the intent's full Slow or Standard time.
func _declare_opening(m: Unit, data: IntentData) -> void:
	_spawning._declare_opening(m, data)


func _clamp_marked(from: Vector2i, target: Vector2i, range_hexes: int) -> Vector2i:
	return _spawning._clamp_marked(from, target, range_hexes)


func _seal_wellsprings() -> void:
	_spawning._seal_wellsprings()


func _sink_canal_born(boss: Unit) -> void:
	_spawning._sink_canal_born(boss)


# --- Monster and summon behaviour (core rules 16.6) -------------------------

func _blocks_own_move(u: Unit) -> bool:
	return _intents._blocks_own_move(u)


func _monster_act(m: Unit) -> void:
	_intents._monster_act(m)


## Fine Print's look at the next Bell: intents that resolve before monsters
## act are already gone, and a Snap that resolves first can owe Riposte.
func _preview_plan(m: Unit) -> ActPlan:
	return _intents._preview_plan(m)


## True when `it` would still be live at the start of the next Bell's
## monster action (after that Bell resolves what is due, and after the
## half-Bell in between resolves a Snap).
func _still_live_at_next_act(it: Intent) -> bool:
	return _intents._still_live_at_next_act(it)


func _to_planned(m: Unit, act: ActPlan) -> PlannedIntent:
	return _intents._to_planned(m, act)


func _execute_act(m: Unit, act: ActPlan) -> void:
	_intents._execute_act(m, act)


## The move and declaration `m` would make on Bell `act_bell`. `blocked`
## means a live intent already stops it. Returns null when it would do nothing.
func _plan_act(m: Unit, act_bell: int, blocked: bool, riposte_due: bool) -> ActPlan:
	return _intents._plan_act(m, act_bell, blocked, riposte_due)


## Best placement of a marked intent: [hex to move to, centre], or [] when it
## covers no hero. Ties break toward buildings (more building hexes, then
## fewer steps). A Dread intent never covers a hero another Dread intent
## already targets (core rules 6.4); `centre_on_hero` centres it on a hero.
func _marked_plan(m: Unit, data: IntentData, reach: Dictionary[Vector2i, int], targets: Array[Unit]) -> Array:
	return _intents._marked_plan(m, data, reach, targets)


func _nearest(from: Vector2i, candidates: Array[Unit]) -> Unit:
	return _intents._nearest(from, candidates)


## Reachable hex closest to any candidate (ties: fewer steps, BFS order).
func _toward(reach: Dictionary[Vector2i, int], candidates: Array[Unit]) -> Vector2i:
	return _intents._toward(reach, candidates)


## Walks `m` to `to` hex by hex along a shortest path; entering butter hands
## the movement over to a skid (monsters) or glide (summons).
func _monster_move(m: Unit, to: Vector2i, through_butter: bool = false) -> void:
	_intents._monster_move(m, to, through_butter)


## `owner` null declares for the canal (Leviathan Surge).
func _declare(owner: Unit, data: IntentData, facing: int, marked: Array[Vector2i], snap: bool) -> void:
	_intents._declare(owner, data, facing, marked, snap)


## Core rules 12.1: from the surge Fathom, every few Bells the canal
## declares a Dread intent centred on each hero not already under Dread.
func _leviathan_surge() -> void:
	_intents._leviathan_surge()


func _summon_act(v: Unit) -> void:
	_intents._summon_act(v)


func _summon_declare(v: Unit) -> void:
	_intents._summon_declare(v)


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
	_spawning._damage_building(h, amount, actor, cause)


## Standing buildings in `hexes` become street. `reason` is "damage" or "loss".
func _fall_buildings(hexes: Array[Vector2i], reason: StringName) -> void:
	_spawning._fall_buildings(hexes, reason)


static func _round2(v: float) -> float:
	return roundf(v * 100.0) / 100.0
