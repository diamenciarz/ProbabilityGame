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
## Dice rolls and card draws. The same object as `rng` unless the setup gives
## a `hero_rng_seed`.
var hero_rng: SimRng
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
## Game speed in percent (docs/design/game-speed.md). The simulation never
## reads it: it only tells the code feeding real time in how many ticks a
## real second makes. Changes come from the host as SET_SPEED commands.
var speed_percent: int = 100
## A speed change waiting for the next Bell, or 0 for none.
var pending_speed_percent: int = 0
## Speed set by modifiers (the Steady Clock easing is 80), applied on top of
## speed_percent for the whole fight.
var modifier_speed_percent: int = 100

## Fight-wide numbers after Fathom and modifiers.
var bell_ticks: int = 120
var half_ticks: int = 60
var friendly_percent: int = 100
var no_harmful_ally_status: bool = false
var no_revive: bool = false
var revive_ticks: int = 60
var revive_hp: int = 6
var undamaged_heal: int = 0
var wellspring_count: int = 2
var intent_damage_bonus: int = 0
## Monster HP and intent damage percent for this party size (rules).
var monster_hp_percent: int = 100
var monster_damage_percent: int = 100
var max_ticks: int = 9000
var threat_budget: int = 0
## Heroes not downed when the battle was constructed. Party scale reads this, not the live count.
var party_at_start: int = 1
var reward_percent: int = 100
var monster_damage_dealt: int = 0
var monsters_killed: int = 0
## Building hexes at the start, and how many have fallen.
var buildings_at_start: int = 0
var buildings_fallen: int = 0
## Which wave is active, the Bell it surfaced, and how many monsters it
## queued. A single-wave fight leaves these at 0.
var wave_index: int = 0
var wave_start_bell: int = 0
var wave_roster: int = 0
## Canal-born adds that sank when a boss died. Not counted as killed.
var monsters_fled: int = 0
## Phase 3 of a boss: wellsprings no longer surface adds.
var wellsprings_sealed: bool = false
## Add-budget share per boss phase, parallel to EnemyData.phases.
var _add_shares: Array[int] = []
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

## Card argument meaning "work out the card from the context".
const AUTO_CARD: StringName = &"<auto>"

var _effects: BattleEffects
var _movement: BattleMovement
var _damage: BattleDamage
var _intents: BattleIntents
var _spawning: BattleSpawning
var _queries: BattleQueries
var _dice: BattleDice
var _cards: BattleCards
var _fuses: BattleFuses
var _projectiles: BattleProjectiles
var _night3: BattleNight3
var _night5: BattleNight5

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
	## Wave that queued this monster. -1 when the fight is a single wave.
	var wave: int = -1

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
	## Extra facings unioned into one aimed telegraph (Clapper Swing).
	var strike_facings: Array[int] = []
	var snap: bool = false
	var flip_alternate: bool = false
	## Set when RoutineRunner owns this act. The other fields still describe
	## the move and the telegraph; execute hands the act to the runner.
	var routine_act: bool = false
	var routine_data: RoutineData
	var routine_index: int = 0
	var routine_starting: bool = false
	var routine_opening: bool = false
	var routine_wait: bool = false
	## A Snap step whose limit has not elapsed. Does not count as a wait.
	var routine_delay: bool = false
	var routine_replay: bool = false
	var routine_miss: bool = false
	## Raise Riposte and leave the routine step where it is.
	var routine_hold: bool = false
	var routine_centre: Vector2i = Vector2i.ZERO
	var routine_has_centre: bool = false
	var routine_target: int = -1

class PlayContext:
	var damage_bonus: int = 0
	## A filled socket waives the card's drawbacks.
	var waive_drawbacks: bool = false
	## Steps granted by filled sockets (SocketData.grants_step).
	var steps: int = 0
	## A filled SocketData.launch_after_step: the card's shot waits for the Step.
	var launch_after_step: bool = false
	var push_bonus: int = 0
	var area_bonus: int = 0
	## Hexes added to the card's range (SocketData.bonus_range).
	var range_bonus: int = 0
	## Damage added to each hit a Binding Contract shares.
	var shared_bonus: int = 0
	## Allies the card would hit take no damage (SocketData.spare_allies).
	var spare_allies: bool = false
	var bells_bonus: int = 0
	var summon_hp_bonus: int = 0
	## Rare symbols the play carries, with counts (core rules 5.5).
	var rares: Dictionary[StringName, int] = {}
	## Seconds the card's slot locks less (Spring sockets).
	var spring_seconds: float = 0.0
	## Charge from Force basic uses, on the first main effect of this kind.
	var charge: int = 0
	var charge_kind: int = -1
	## Chosen option of the card (Adjust the Odds).
	var option: int = 0
	## Extra coin tosses (Double or Nothing's [S]).
	var tosses: int = 0
	## Coin toss made as the card hit: 1 heads, 0 tails, -1 not tossed yet (Call the Coin).
	var coin: int = -1
	## Extra stacks of a placed object's Bump status.
	var bump_stacks: int = 0
	var rotation_up_to: int = 0
	## Sink cards deal this instead of their listed damage. -1 means not a sink.
	var sink_pay: int = -1
	var extra: Array[EffectData] = []
	var self_extra: Array[EffectData] = []
	## The player's object the play works through (CardData.anchor_summon), or -1.
	var anchor_id: int = -1
	## Hexes a projectile starts further along its line (SocketData.bonus_muzzle).
	var muzzle_bonus: int = 0
	## Faces in the card's sockets, by socket (null = empty), then the rare slot.
	var fills: Array[Face] = []
	var rite_status: StatusData
	var direction: int = -1
	var hex: Vector2i = Vector2i.ZERO
	var hexes: Array[Vector2i] = []
	var lunge_to: Vector2i = Vector2i.ZERO
	var lunge: bool = false
	## +1 (or `answer_main_bonus`) on the card's first main effect when the
	## play hits, moves or shields a hex inside a live enemy telegraph.
	var answer_bonus: int = 0
	## EffectData.Kind of that effect, or -1 when the bonus is off.
	var answer_kind: int = -1
	## One hex inside a live enemy telegraph that this play hits, moves or shields.
	var answer_hex: Vector2i = Vector2i.ZERO
	## Every hex inside a live enemy telegraph that this play hits, moves or shields.
	var answer_hexes: Array[Vector2i] = []
	var error: String = ""
	## Clung Fuses with an area: the unit the Fuse clung to.
	var centre_id: int = -1
	## Sequenced cards (CardData.sequence_damage): which hit this is, and whether it is the last.
	var seq_index: int = -1
	var seq_last: bool = true
	## Summons placed by the card (SocketData.summon_nibble_stacks, summon_death_burst).
	var nibble_stacks: int = 0
	var death_burst: int = 0
	var death_status: StringName = &""

	func main_bonus(kind: int) -> int:
		return (answer_bonus if answer_kind == kind else 0) + (charge if charge_kind == kind else 0)

func _init(p_setup: BattleSetup) -> void:
	_effects = BattleEffects.new(self)
	_movement = BattleMovement.new(self)
	_damage = BattleDamage.new(self)
	_intents = BattleIntents.new(self)
	_spawning = BattleSpawning.new(self)
	_queries = BattleQueries.new(self)
	_dice = BattleDice.new(self)
	_cards = BattleCards.new(self)
	_fuses = BattleFuses.new(self)
	_projectiles = BattleProjectiles.new(self)
	_night3 = BattleNight3.new(self)
	_night5 = BattleNight5.new(self)
	setup = p_setup
	rules = setup.rules
	rng = SimRng.new(setup.rng_seed)
	hero_rng = rng if setup.hero_rng_seed < 0 else SimRng.new(setup.hero_rng_seed)
	clock = SimClock.new(rules.tick_rate)
	if GameSpeed.is_step(rules.game_speed_steps, setup.speed_percent):
		speed_percent = setup.speed_percent
	for m: ModifierData in setup.modifiers:
		modifier_speed_percent = modifier_speed_percent * m.game_speed_percent / GameSpeed.FULL
	for s: StatusData in _all_statuses():
		if s.vent_at_stacks > 0:
			_vent_status = s
			break
	_spawning._apply_party_settings()
	var n: int = setup.heroes.size()
	var arenas: Array[ArenaData] = setup.encounter.arenas
	board = Board.new(arenas[mini(n, arenas.size()) - 1])
	var objective: EncounterData.Objective = setup.encounter.objective if setup.encounter != null else EncounterData.Objective.DEFEND
	if objective == EncounterData.Objective.DEFEND or objective == EncounterData.Objective.HOLD:
		board.arm_buildings(rules.building_hp)
	buildings_at_start = board.building_hexes().size()
	for i: int in n:
		_spawning._spawn_hero(setup.heroes[i], i)
	party_at_start = 0
	for u: Unit in heroes():
		if u.alive and (u.hero == null or not u.hero.downed):
			party_at_start += 1
	party_at_start = maxi(party_at_start, 1)
	_spawning._build_encounter()
	_night5.setup()
	_night3.on_bell()
	_emit(T.BATTLE_STARTED, -1, -1, n, setup.encounter.id)
	for u: Unit in heroes():
		_cards._refill_hands(u)

# --- Public API -------------------------------------------------------------

## Queues a command. Pause and resume act at once; anything else is rejected
## while the clock is paused.
func submit(cmd: BattleCommand) -> void:
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		_handle_pause(cmd)
		return
	if cmd.type == BattleCommand.Type.SET_SPEED:
		_handle_speed(cmd)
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
	_dice._advance_clocks(t)
	if rules.auto_roll_dice:
		_dice.auto_roll()
	_resolve_commands(t)
	_update_channels(t)
	_fuses.resolve_due(t)
	_projectiles.tick(t)
	_intents._resolve_scheduled(t)
	if t == next_bell_tick:
		_ring_bell(t)
	elif t == half_bell_tick:
		_half_bell(t)
	_movement._reel_bound()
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
		if u.kind == Unit.Kind.MONSTER and u.alive and not u.off_board:
			out.append(u)
	return out


## Foes the bot fights. Other nights match `monsters()`. Night 5 adds the
## Tuning Fork and the Weights, and puts a Destroy target and a live Detune
## singer first. A kneeling Precentor is left out so the bot tunes the Bell.
func bot_foes() -> Array[Unit]:
	var out: Array[Unit] = monsters()
	if _night5 == null or not _night5.rhythm_on():
		return out
	var kept: Array[Unit] = []
	for m: Unit in out:
		if not m.kneeling:
			kept.append(m)
	out = kept
	var extra: Array[Unit] = []
	for u: Unit in units:
		if not u.alive or not u.on_board():
			continue
		if u.destroy_target or u.tuning_shift != 0.0:
			extra.append(u)
	extra.sort_custom(func(a: Unit, b: Unit) -> bool:
		if a.destroy_target != b.destroy_target:
			return a.destroy_target
		return a.id < b.id)
	var threats: Array[Unit] = []
	var singers: Array[Unit] = []
	var rest: Array[Unit] = []
	for m: Unit in out:
		if _covers_citizen(m):
			threats.append(m)
			continue
		var singing: bool = false
		for it: Intent in live_intents_of(m):
			if it.data != null and it.data.interruptible:
				singing = true
		if singing or (m.enemy != null and m.enemy.id == &"hush_acolyte"):
			singers.append(m)
		else:
			rest.append(m)
	var foes: Array[Unit] = []
	for u: Unit in extra:
		if u.destroy_target:
			foes.append(u)
	# The Tuning Fork is the fight. Twelve Bells is not enough if the bot
	# stops to clear the walk first.
	if not foes.is_empty():
		return foes
	# A chorister dies to one scaled hit. While a live intent covers one, that
	# singer is the only fight until the mark is gone.
	if not threats.is_empty():
		foes.append_array(threats)
		return foes
	foes.append_array(singers)
	foes.append_array(rest)
	# Weights block and clang, but they are not the fight. The bot finishes
	# the monsters first; once the board is clear it tunes the Bell.
	if foes.is_empty():
		for u: Unit in extra:
			if not u.destroy_target:
				foes.append(u)
	return foes


## True when a live intent of `m` covers a chorister still walking out.
func _covers_citizen(m: Unit) -> bool:
	var citizens: Array[Vector2i] = []
	for u: Unit in units:
		if u.citizen and u.alive and u.on_board():
			citizens.append(u.hex)
	if citizens.is_empty():
		return false
	for it: Intent in live_intents_of(m):
		for h: Vector2i in intent_hexes(it):
			if citizens.has(h):
				return true
	return false


func live_intents_of(u: Unit) -> Array[Intent]:
	var out: Array[Intent] = []
	for it: Intent in intents:
		if it.owner_id == u.id:
			out.append(it)
	return out

## True for an intent that threatens heroes: a monster's or the canal's.
func hostile(it: Intent) -> bool:
	return _intents.hostile(it)

## Tick an intent will resolve on, assuming no Early Bell.
func intent_due_tick(it: Intent) -> int:
	return _intents.intent_due_tick(it)

## Current hexes of an intent.
func intent_hexes(it: Intent) -> Array[Vector2i]:
	return _intents.intent_hexes(it)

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
	if not _cards.anchor_ok(u, card):
		return false
	var fills: Array[Face] = _cards._fill_sockets(u, card, PackedInt32Array())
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


## Live hero telegraphs: caster colour, countdown and the area as it stands now.
func fuse_telegraphs() -> Array[FuseTelegraph]:
	return _fuses.telegraphs()

## Places `owner`'s summon or object `s` on `h` as a Calls card would
## (scripted fights and tests).
func spawn_summon(owner: Unit, s: SummonData, h: Vector2i) -> Unit:
	return _spawning.spawn_summon(owner, s, h)

## Moves `u` to `h` at once, as a step (scripted fights and tests).
func relocate(u: Unit, h: Vector2i) -> void:
	if u.hex != h and board.is_free(u, h):
		_movement._move(u, h)

## Replaces `u`'s drawn cards with `order`, top first, unshuffled, and fills
## the hand again (scripted fights and tests). Keepsake slots keep their card.
func script_hand(u: Unit, order: Array[CardData]) -> void:
	var hand: CardHand = u.hero.hand
	for i: int in hand.slots.size():
		if hand.keepsake_of[i] == null:
			hand.slots[i] = null
	hand.discard.clear()
	hand.pile.clear()
	for i: int in range(order.size() - 1, -1, -1):
		hand.pile.append(order[i])
	_cards._refill_hands(u)

## `amount` damage from `source` to `target` that no hero is credited with
## (scripted fights: the carter's flask on the Road at Dusk).
func scripted_damage(source: Unit, target: Unit, amount: int) -> void:
	if target != null and target.alive and amount > 0:
		_deal_damage(source, target, amount, -1, false, &"scripted", false)

## Puts a face straight into a hero's Tray (scripted fights and tests).
## `spec` maps symbol ids to counts: {&"force": 2}.
func give_face(u: Unit, spec: Dictionary) -> Face:
	var f: Face = Face.from_spec(spec)
	_dice._add_face(u, f)
	return f

# --- Queries for the view ---------------------------------------------------
# These read state and change none of it (no events, no RNG), so a view or a
# bot can call them at any time without changing what the fight does.

## Why `cmd` would be refused if it resolved now, or "" if it would be
## accepted. Same checks as the command handlers, in the same order.
func check_command(cmd: BattleCommand) -> String:
	return _queries.check_command(cmd)

## True when `card` could hit, move or shield a hex inside a live enemy
## telegraph, so the hand can glow it. Reads state only.
func answer_eligible(u: Unit, card: CardData) -> bool:
	return _cards.answer_eligible(u, card)

## Blanks waiting on the groups that `card` rerolls (EffectData.Kind.REROLL_BLANKS),
## or -1 when the card rerolls nothing. Reads state only: the hand shows it and
## the bot plays Riddle the Grate only when it is above 0.
func blanks_to_reroll(u: Unit, card: CardData) -> int:
	if u.hero == null or card == null:
		return -1
	var n: int = -1
	for e: EffectData in card.effects:
		if e.kind != EffectData.Kind.REROLL_BLANKS:
			continue
		n = maxi(n, 0)
		if u.hero.groups.has(e.group):
			n += u.hero.group(e.group).waiting.size()
	return n

## The hero's Move as it stands now: the class Move from its MoveData, or the
## rules' Step for a class without one. With `face_uid`, the Move paid by
## tapping that Motion face (no cooldown, no other cost).
func move_option(u: Unit, face_uid: int = -1) -> MoveOption:
	return _queries.move_option(u, face_uid)

## The command that makes `u`'s Move to `hex` (class Move, Step, or a tapped
## Motion face).
func move_command(u: Unit, hex: Vector2i, face_uid: int = -1) -> BattleCommand:
	return _queries.move_command(u, hex, face_uid)

## What a dice key would put in the open sockets of the card in `slot`: the
## best-fitting face of `group` and its socket, or why nothing would go in.
func socket_pick(u: Unit, slot: int, group: StringName) -> BattleCards.SocketPick:
	return _cards.socket_pick(u, slot, group)

## How the card in hand slot `slot` is aimed, and whether it can be played.
func card_targeting(u: Unit, slot: int) -> CardTargeting:
	return _queries.card_targeting(u, slot)

## The command that plays slot `slot` aimed at `hex` (ignored when the card
## needs no pick): the unit there, that hex, or the direction towards it.
func play_command(u: Unit, slot: int, hex: Vector2i) -> BattleCommand:
	return _queries.play_command(u, slot, hex)

## What playing slot `slot` aimed at `hex` would do right now, for the
## aiming preview (core rules 5.8): the hexes it would hit, the allies it
## would hurt, and what each drawback would cost. Uses the same targeting,
## socket and push code as the play itself. Pure.
func aim_preview(u: Unit, slot: int, hex: Vector2i) -> AimPreview:
	return _queries.aim_preview(u, slot, hex)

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
			"answers": h.answer_triggers,
			"cooldown_answers": h.answers,
			"moves": h.moves,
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
			"spawned": _spawning._count_monsters_spawned(),
			"killed": monsters_killed,
			"fled": monsters_fled,
			"damage_dealt": monster_damage_dealt,
			"skids": skids,
			"skid_collisions": skid_collisions,
		},
		"buildings": {
			"start": buildings_at_start,
			"standing": board.building_hexes().size(),
			"fallen": buildings_fallen,
			"saved": board.building_hexes().size() if outcome == "win" else 0,
		},
	}

## Per card id: plays, damage (including indirect damage) and indirect damage.
static func _card_rows(h: HeroState) -> Dictionary:
	var ids: Array[StringName] = h.card_stats.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var out: Dictionary = {}
	for id: StringName in ids:
		var st: Array = h.card_stats[id]
		out[String(id)] = {"plays": st[0], "damage": st[1], "indirect_damage": st[2]}
	return out

# --- Setup ------------------------------------------------------------------

func _all_statuses() -> Array[StatusData]:
	var out: Array[StatusData] = []
	for e: ElementData in rules.elements:
		if e.status != null:
			out.append(e.status)
	out.append_array(rules.extra_statuses)
	return out

# --- Events and commands ----------------------------------------------------

func _emit(type: BattleEvent.Type, actor: int = -1, target: int = -1, amount: int = 0, key: StringName = &"", detail: String = "") -> BattleEvent:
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

## The speed real time runs at, in percent: the chosen step times any
## modifier speed. Only code that feeds real time in reads it.
func effective_speed_percent() -> float:
	return float(speed_percent) * float(modifier_speed_percent) / float(GameSpeed.FULL)


## Why a SET_SPEED command would be refused, or "". Allowed while paused,
## so a solo player can change speed from the pause menu.
func _speed_refusal(cmd: BattleCommand) -> String:
	if cmd.player_id != setup.host_player_id:
		return "not host"
	if not GameSpeed.is_step(rules.game_speed_steps, cmd.speed_percent):
		return "not a speed step"
	if ended:
		return "ended"
	return ""


func _handle_speed(cmd: BattleCommand) -> void:
	var why: String = _speed_refusal(cmd)
	if not why.is_empty():
		_reject(cmd, why)
		return
	if cmd.immediate:
		pending_speed_percent = 0
		speed_percent = cmd.speed_percent
		_emit(T.SPEED_CHANGED, -1, -1, speed_percent)
		return
	pending_speed_percent = cmd.speed_percent
	_emit(T.SPEED_QUEUED, -1, -1, pending_speed_percent)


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
			_dice._cmd_roll(u, cmd)
		BattleCommand.Type.PLAY_CARD:
			_cards._cmd_play(u, cmd)
		BattleCommand.Type.SOCKET_FACE:
			_cards._cmd_socket(u, cmd)
		BattleCommand.Type.UNSOCKET:
			_cards._cmd_unsocket(u, cmd)
		BattleCommand.Type.STEP:
			_movement._cmd_step(u, cmd)
		BattleCommand.Type.MOVE:
			_movement._cmd_move(u, cmd, null)
		BattleCommand.Type.TAP_FACE:
			_dice._cmd_tap(u, cmd)
		BattleCommand.Type.REVIVE:
			_cmd_revive(u, cmd)

# --- Movement ---------------------------------------------------------------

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
	## The Move is a Step granted by a card socket: no cooldown, no cost.
	var step: bool = false
	var fills: Array[Face] = []
	var choice: MoveChoice
	var cost: Face
	## A filled socket skips the anchor cost and the always-paid drawbacks.
	var waived: bool = false

# --- Butter (core rules 8.1) --------------------------------------------------

## Lays `owner`'s butter on `hexes` (walls and water excluded).
func lay_butter(owner: Unit, hexes: Array[Vector2i]) -> void:
	_movement.lay_butter(owner, hexes)

## `mover` ran into `blocker` (null for a wall): both take `dmg`. An object
## with Bump extras adds damage and a status to the mover; a flocked summon
## takes no Bump damage.
## The pusher's credit and card take the Bump; an object's extra damage
## and status are credited to the object's owner and card.
func _bump(mover: Unit, blocker: Unit, dmg: int, credit: int, cause: StringName) -> void:
	_movement._bump(mover, blocker, dmg, credit, cause)

## Where a push of `n` hexes along `dir` from `from` would take `target`. Pure.
class PushPlan:
	## Hexes entered, in order (the last is where it ends).
	var path: Array[Vector2i] = []
	## Hexes of push left when it hit something (0 = no Bump).
	var bump: int = 0
	var blocker: Unit
	## True if it ends in the canal.
	var water: bool = false

## Pushes and returns the hexes actually moved.
func _push(target: Unit, dir: int, n: int, credit: int) -> int:
	return _movement._push(target, dir, n, credit)


## Where a push of `n` hexes along `dir` would take `target`. Pure: same
## plan _push resolves, including a butter skid and a canal landing.
func predict_push(target: Unit, dir: int, n: int, shift: PathForecast.Shift = null, kind: PathForecast.Source = PathForecast.Source.ENEMY, credit: int = -1) -> PathForecast:
	var from: Vector2i = target.hex if target != null else Vector2i.ZERO
	return _movement.predict_push(target, from, dir, n, shift, kind, credit)


## Where a pull of `n` hexes toward `toward` would take `target`. Pure.
func predict_pull(target: Unit, toward: Unit, n: int, shift: PathForecast.Shift = null, kind: PathForecast.Source = PathForecast.Source.CARD, aim: Vector2i = Vector2i.ZERO, use_aim: bool = false) -> PathForecast:
	return _movement.predict_pull(target, toward, n, shift, kind, aim, use_aim)


## Push and skid paths of every live monster telegraph. Pure.
func telegraph_paths() -> Array[PathForecast]:
	return _queries.telegraph_paths()


## Push, pull and skid paths of playing `slot` at `hex`. Pure.
func card_paths(u: Unit, slot: int, hex: Vector2i) -> Array[PathForecast]:
	return _queries.card_paths(u, slot, hex)

# --- Cards ------------------------------------------------------------------

## Binding Contract's second target: the monster nearest `first` within
## the card's range of the player (lowest id on a tie), or null.
func second_monster(u: Unit, card: CardData, first: Unit) -> Unit:
	return _cards.second_monster(u, card, first)

# --- Damage, healing, protection --------------------------------------------

## Deals damage. `card` names the card credited for it (AUTO_CARD works it
## out from the context); `extra` lists parts of `amount` credited to other
## sources. Statuses on the target that add damage (Exposed, Corroded,
## Salted) credit their own source for what they add.
func _deal_damage(source: Unit, target: Unit, amount: int, credit: int, from_card: bool, cause: StringName, gauge_gain: bool = true, card: StringName = AUTO_CARD, extra: Array[Share] = [], dealt_bonus: Array[Share] = []) -> int:
	return _damage._deal_damage(source, target, amount, credit, from_card, cause, gauge_gain, card, extra, dealt_bonus)

func _gain_gauge(u: Unit, amount: int) -> void:
	_damage._gain_gauge(u, amount)

# --- Elements and statuses --------------------------------------------------

## Applies a status. `card` is the card credited for damage it causes
## later (AUTO_CARD works it out from the context).
func _apply_status(target: Unit, data: StatusData, stacks: int, source: Unit, bells: int = -1, card: StringName = AUTO_CARD) -> void:
	_effects._apply_status(target, data, stacks, source, bells, card)

## Vents Pressure. `card` (AUTO_CARD = the card being played) is credited
## for the vent damage and everything its pushes cause.
##
## A vent from built-up stacks passes `sources` (StatusInstance.stack_sources):
## its damage is split between them by stacks, and `credit` and `card` (the
## last stack's) take the pushes. A forced vent (a card) gives half its
## damage to the cards that added the stacks, by stacks.
func _vent(u: Unit, push: int, pushed_status: StringName, credit: int, card: StringName = AUTO_CARD, sources: Array[Array] = []) -> void:
	_effects._vent(u, push, pushed_status, credit, card, sources)

func credit_of(u: Unit) -> int:
	return _effects.credit_of(u)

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

## A gauge at or above its drain point costs HP. Downed heroes and ghosts do not pay.
func _tick_gauge_drains() -> void:
	for u: Unit in heroes():
		if u.hero.class_data == null or not u.active():
			continue
		var gauge: GaugeData = u.hero.class_data.gauge
		if gauge == null or gauge.drain_at <= 0 or u.hero.gauge < gauge.drain_at:
			continue
		if _damage.drain_stopped(u):
			continue
		_deal_damage(u, u, gauge.drain_hp, -1, false, &"drain")


func _ring_bell(t: int) -> void:
	if pending_speed_percent > 0:
		speed_percent = pending_speed_percent
		pending_speed_percent = 0
		_emit(T.SPEED_CHANGED, -1, -1, speed_percent)
	bell_index += 1
	last_bell_tick = t
	next_bell_tick = t + bell_ticks
	half_bell_tick = t + half_ticks
	_emit(T.BELL, -1, -1, bell_index)
	_night5.before_resolve()
	_tick_gauge_drains()
	_dice.return_collateral()
	# Resonance (core rules 3) lands with the ring, before due intents.
	_apply_resonance()
	_damage._end_ripostes()
	for u: Unit in units:
		if u.hero != null:
			u.hero.turnabout_this_bell = 0
	# 1. Hero actions on this tick already resolved. 2-3. Due intents.
	_intents._resolve_due(Unit.Team.HEROES, false)
	_intents._resolve_due(Unit.Team.MONSTERS, false)
	_rising_tide()
	if undamaged_heal > 0:
		for m: Unit in monsters():
			if not m.damaged_since_bell:
				_damage._heal(m, undamaged_heal, null)
	for u: Unit in units:
		u.damaged_since_bell = false
	# 4. Ward is removed.
	for u: Unit in units:
		u.ward = 0
		if u.hero != null:
			u.hero.steps_ready = 0
	_projectiles.release_all()
	# 5. Statuses, Rites, summons, bleed-out, terrain tick.
	_effects._summons_tend()
	var bell_rites: Array[Array] = CardAnchors.bell_rites(self)
	_effects._tick_statuses()
	_effects._lamps_tend()
	CardAnchors.bell(self, bell_rites)
	_spawning._tick_summons()
	_effects._tick_rites()
	_tick_downed()
	_tick_terrain()
	_movement._tick_butter()
	_movement._tick_flood()
	# 6. Surfacing.
	_spawning._surface()
	_night3.on_bell()
	# 7. Monsters move and declare; summons declare.
	_order_counter = 0
	for m: Unit in monsters():
		if m.kneeling:
			continue
		_intents._monster_act(m)
	for v: Unit in units:
		if v.kind == Unit.Kind.SUMMON and v.alive:
			_intents._summon_act(v)
	_intents._leviathan_surge()
	_night5.on_bell()
	_damage._declare_holds()
	# A cleared wave starts its breather on this Bell, before the bubble.
	_spawning._maybe_advance_wave()
	# 8. Wellsprings for the next Bell start bubbling.
	_spawning._bubble()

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
	_intents._resolve_due(Unit.Team.MONSTERS, true)

# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.
func _raise_riposte(m: Unit, g: GuardData) -> void:
	_damage._raise_riposte(m, g)

## True when a hero card or Move by `hero_u` hitting `target` is parried.
func parries(hero_u: Unit, target: Unit) -> bool:
	return _damage.parries(hero_u, target)

func _tick_downed() -> void:
	for u: Unit in heroes():
		if u.hero.downed:
			u.hero.bleed_bells -= 1
			if u.hero.bleed_bells <= 0:
				_damage._make_ghost(u)

func _tick_terrain() -> void:
	for h: Vector2i in board.terrain_bells.keys():
		board.terrain_bells[h] -= 1
		if board.terrain_bells[h] <= 0:
			board.terrain_bells.erase(h)
			board.terrain_source.erase(h)
			board.terrain.erase(h)

## Damage a monster-side intent deals: authored damage plus the Fathom bonus,
## scaled by the party-size damage percent. Bosses keep
## their authored damage. `owner` null is the canal.
func monster_intent_damage(base: int, owner: Unit) -> int:
	if owner != null and owner.team != Unit.Team.MONSTERS:
		return base
	if owner != null and owner.enemy != null and owner.enemy.boss:
		return base + intent_damage_bonus
	var dmg: int = base + intent_damage_bonus
	if dmg <= 0 or monster_damage_percent == 100:
		return dmg
	return maxi(1, roundi(float(dmg * monster_damage_percent) / 100.0))


## Rising tide damage at the current Bell (core rules 11.3); 0 when off,
## before its start Bell, or in a fight that sets its own pace (a boss, waves
## or a Bell limit).
func rising_tide_damage() -> int:
	if setup.scripted:
		return 0
	var by: PackedInt32Array = rules.rising_tide_start_bell_by_players
	var start: int = by[clampi(setup.heroes.size() - 1, 0, by.size() - 1)] if not by.is_empty() else 0
	if start <= 0 or bell_index < start:
		return 0
	var enc: EncounterData = setup.encounter
	if enc != null and (enc.boss != null or not enc.next_waves.is_empty() or enc.max_bells > 0):
		return 0
	return rules.rising_tide_damage + (bell_index - start) / maxi(1, rules.rising_tide_step_bells)


func _rising_tide() -> void:
	var dmg: int = rising_tide_damage()
	if dmg <= 0:
		return
	for u: Unit in heroes():
		if u.active() and u.on_board():
			_deal_damage(null, u, dmg, -1, false, &"rising_tide")


## Most monsters on the board at once (core rules 11).
func monster_cap() -> int:
	return _spawning.monster_cap()

## Boss adds on the board at once. Further adds stay queued until one dies.
func add_alive_cap() -> int:
	return _spawning.add_alive_cap()

# --- Monster and summon behaviour (core rules 16.6) -------------------------

## `owner` null declares for the canal (Leviathan Surge).
func _declare(owner: Unit, data: IntentData, facing: int, marked: Array[Vector2i], snap: bool) -> void:
	_intents._declare(owner, data, facing, marked, snap)

func _check_end(t: int) -> void:
	var any_hero: bool = false
	for u: Unit in heroes():
		if u.active():
			any_hero = true
	if not any_hero:
		_finish("loss")
	elif setup.scripted:
		return
	elif _night3.hold_failed():
		_finish("loss")
	elif _night5.check_end() < 0:
		_finish("loss")
	elif _night5.check_end() > 0:
		_finish("win")
	elif monsters().is_empty() and _spawn_queue.is_empty() and _bubbling.is_empty() and not _spawning.waves_pending():
		if _night5.blocks_clear_win():
			if _night5.protect_won():
				_finish("win")
		else:
			_finish("win")
	elif t >= max_ticks:
		_finish("timeout")

## Ends a scripted fight (BattleSetup.scripted) with `result_name`.
func end_scripted(result_name: String) -> void:
	if not ended:
		_finish(result_name)

func _finish(result_name: String) -> void:
	if result_name == "loss":
		_spawning._fall_buildings(board.building_hexes(), &"loss")
	_fuses.snuff_all("ended")
	_projectiles.clear()
	ended = true
	outcome = result_name
	_emit(T.BATTLE_ENDED, -1, -1, tick, StringName(result_name))

static func _round2(v: float) -> float:
	return roundf(v * 100.0) / 100.0
