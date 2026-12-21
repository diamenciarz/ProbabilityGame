class_name BotPolicy
extends RefCounted
## A simple scripted player for headless simulation.
##
## Every tick, for each hero it controls: dodge telegraphs it has had time to
## see (aim time from the rules), roll ready dice groups at once, play cards
## by the simulation play rule (core rules 16.3) without hitting allies, and
## step towards the nearest monster when nothing is in reach. A class with its
## own Move (core rules 3.1) uses it instead of the step.

## Ticks of aim time. Set in _init from the rules and SimClock, never a fixed Hz.
var aim_ticks: int = 0
## Play policies: batch (core rules 16.3, holds cards for a batch), keep1
## (plays freely but keeps ready cards for Answers), asap (plays every card
## the moment it is ready).
const MODES: PackedStringArray = ["batch", "keep1", "asap"]
## A gauge this close to its max counts as hot (see _with_hot_gauges).
const HOT_GAUGE_MARGIN: int = 4

## A Force or Motion face that has held its dice group this long is tapped
## for its basic use, so the group can cool down and roll again.
const STALE_FACE_SECONDS: float = 8.0

var mode: String = "batch"
var batch_cards: int = 3
var batch_ticks: int = 0
var keep_ready: int = 1
var keep_extra_from_hand: int = 6
var drawback_wait_ticks: int = 0
## batch: "hero id:card id" -> tick the bot first held that card back
## because its drawback would cost something.
var _drawback_held: Dictionary[String, int] = {}
## Stall breaker: total monster HP last seen and the tick it last fell. When
## it has not fallen for stall_ticks, heroes close in through danger.
var _foe_hp: int = -1
var _progress_tick: int = 0
var stall_ticks: int = 0
## batch: hero id -> tick a ready damage card was first seen held
var _dmg_held_since: Dictionary[int, int] = {}


func _init(rules: RulesData, p_mode: String = "batch") -> void:
	assert(MODES.has(p_mode), "unknown bot mode")
	mode = p_mode
	keep_ready = rules.bot_keep_ready
	keep_extra_from_hand = rules.bot_keep_extra_from_hand
	batch_cards = rules.bot_batch_cards
	var clock: SimClock = SimClock.new(rules.tick_rate)
	aim_ticks = clock.seconds_to_ticks(rules.bot_aim_seconds)
	batch_ticks = clock.seconds_to_ticks(rules.bot_batch_telegraph_seconds)
	drawback_wait_ticks = clock.seconds_to_ticks(rules.bot_drawback_wait_seconds)
	stall_ticks = clock.seconds_to_ticks(rules.bell_seconds * 4.0)


## Commands for this tick, for every hero in the battle.
func decide(battle: Battle) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	var danger: Dictionary[Vector2i, int] = _danger(battle)
	var foe_hp: int = 0
	for m: Unit in battle.bot_foes():
		foe_hp += m.hp
	if foe_hp != _foe_hp:
		_foe_hp = foe_hp
		_progress_tick = battle.tick
	for u: Unit in battle.heroes():
		if not u.alive or u.hero.downed:
			continue
		if u.hero.ghost:
			for gid: StringName in u.hero.class_data.ghost_dice_groups():
				if not battle.rules.auto_roll_dice and u.hero.group(gid).is_ready():
					out.append(BattleCommand.roll(battle.tick, u.id, gid))
			continue
		if u.hero.channel_target >= 0:
			continue
		_decide_hero(battle, u, _with_hot_gauges(battle, u, danger), out)
		# A dice group does not cool down until its faces leave the Tray. Tap a
		# leftover Ward, Spring or rare face the planned cards did not take.
		# Force is left for sockets, and Motion for a real step, until it has
		# waited STALE_FACE_SECONDS.
		_free_held_groups(battle, u, _with_hot_gauges(battle, u, danger), out)
	return out


func _group_holding(u: Unit) -> bool:
	for gid: StringName in u.hero.dice_group_ids():
		if u.hero.group(gid).holding:
			return true
	return false


## Tap a face that still holds its dice group after this tick's cards for its
## basic use. A Force or Motion face is kept (for a socket, or for a real step:
## spending it only to free the group walks the hero out of position) until it
## has waited STALE_FACE_SECONDS; then Force Charges and Motion steps towards
## the hero's wanted distance, so no group waits forever.
func _free_held_groups(b: Battle, u: Unit, danger: Dictionary[Vector2i, int], out: Array[BattleCommand]) -> void:
	if not _group_holding(u):
		return
	var reserved: Dictionary[int, bool] = {}
	var moving: bool = false
	for c: BattleCommand in out:
		if c.actor_id != u.id:
			continue
		if c.type == BattleCommand.Type.MOVE or c.type == BattleCommand.Type.STEP:
			moving = true
		elif c.type == BattleCommand.Type.TAP_FACE:
			var tapped: Face = u.hero.find_face(c.face_uid)
			moving = moving or (tapped != null and tapped.has(Face.MOTION))
		if c.face_uid >= 0:
			reserved[c.face_uid] = true
		for uid: int in c.face_uids:
			reserved[uid] = true
	var stale_at: int = b.tick - b.rules.seconds_to_ticks(STALE_FACE_SECONDS)
	for f: Face in u.hero.tray:
		if not _held_group_face(u, f, reserved):
			continue
		var stale: bool = f.added_tick <= stale_at
		if f.has(Face.MOTION):
			if not stale or moving or u.hero.class_data.move == null:
				continue
			var dest: Vector2i = _move_dest(b, u, danger, false, f.uid)
			if dest == u.hex:
				continue
			out.append(BattleCommand.tap(b.tick, u.id, f.uid, dest))
			moving = true
		elif f.has(Face.FORCE) and not stale:
			continue
		else:
			out.append(BattleCommand.tap(b.tick, u.id, f.uid))
		reserved[f.uid] = true


func _held_group_face(u: Unit, f: Face, reserved: Dictionary[int, bool]) -> bool:
	if reserved.has(f.uid) or f.source_group == &"" or not u.hero.groups.has(f.source_group):
		return false
	return u.hero.group(f.source_group).holding


func _decide_hero(b: Battle, u: Unit, danger: Dictionary[Vector2i, int], out: Array[BattleCommand]) -> void:
	var h: HeroState = u.hero
	var t: int = b.tick
	var moved: bool = false
	var own_move: MoveData = h.class_data.move
	# A stall is no monster HP lost for 4 Bells. Dodging every tick then
	# spends the Move and never closes, so the same gap lasts past the
	# smoke's 30 s mark. Stand in and play.
	var stalled_now: bool = mode != "asap" and t - _progress_tick > stall_ticks
	if danger.has(u.hex) and own_move != null and not stalled_now:
		var motion_face: Face = _face_of(h, Face.MOTION)
		if motion_face != null or h.group(&"move").is_ready():
			var dest: Vector2i = _move_dest(b, u, danger, true, motion_face.uid if motion_face != null else -1)
			if dest != u.hex:
				if motion_face != null:
					out.append(BattleCommand.tap(t, u.id, motion_face.uid, dest))
				else:
					out.append(BattleCommand.move(t, u.id, dest))
				moved = true
		if not moved and _brace(b, u, out):
			return
	elif danger.has(u.hex) and not stalled_now:
		var safe: Vector2i = _safe_neighbor(b, u, danger)
		if safe != u.hex:
			var motion: Face = _face_of(h, Face.MOTION)
			if motion != null:
				out.append(BattleCommand.tap(t, u.id, motion.uid, safe))
				moved = true
			elif h.group(&"move").is_ready():
				out.append(BattleCommand.step_to(t, u.id, safe))
				moved = true
		if not moved and _brace(b, u, out):
			return
	if moved:
		return
	# A Mould opens when a body hits it. Stand on the far side of the moulded
	# unit from a charger, so that charge runs into the Mould.
	var bait: Vector2i = _mould_bait(b, u)
	if bait != u.hex and h.group(&"move").is_ready():
		var toward: Vector2i = _step_toward_hex(b, u, bait, danger)
		if toward != u.hex:
			if own_move != null:
				out.append(BattleCommand.move(t, u.id, toward))
			else:
				out.append(BattleCommand.step_to(t, u.id, toward))
			return
	# Revive an adjacent downed ally when not under threat.
	for v: Unit in b.heroes():
		if v != u and v.alive and v.hero.downed and HexCoord.distance_v(u.hex, v.hex) == 1 and not danger.has(u.hex):
			out.append(BattleCommand.revive(t, u.id, v.id))
			return
	for gid: StringName in h.dice_group_ids():
		if not b.rules.auto_roll_dice and h.group(gid).is_ready() and h.dice_group_data(gid) != null:
			out.append(BattleCommand.roll(t, u.id, gid))
	var cards: Array[BattleCommand] = _best_cards(b, u)
	var played: bool = not cards.is_empty()
	# Cycling a card that cannot reach is how a stalled hand draws again.
	# It must not spend the tick: the hero still has to walk into range.
	var cycling: bool = played and stalled_now and not _damage_has_target(b, u)
	var closing: bool = not played or cycling
	out.append_array(cards)
	if closing and mode != "asap" and t - _progress_tick > stall_ticks and h.group(&"move").is_ready():
		# Stalled with a hand that works through the hero's own objects, none
		# of them in reach (Grater with both wheels far away): walk towards
		# the nearest one so those cards can be played and the deck cycles.
		var to: Vector2i = _anchor_move(b, u)
		if to != u.hex:
			out.append(BattleCommand.move(t, u.id, to))
			return
	# A chorister dies to one hit. Close on the monster covering one, even
	# through a telegraph, when the usual wanted range cannot reach it.
	if closing and _citizen_threatened(b) and h.group(&"move").is_ready() and not _any_in_reach(b, u, 1):
		if own_move != null:
			var calm: Dictionary[Vector2i, int] = {}
			var glide: Vector2i = _move_dest(b, u, calm, false, -1, 1, true)
			if glide == u.hex:
				glide = _detour_dest(b, u, calm)
			if glide != u.hex:
				out.append(BattleCommand.move(t, u.id, glide))
				return
		else:
			var step: Vector2i = _step_toward_monsters(b, u, danger)
			if step != u.hex:
				out.append(BattleCommand.step_to(t, u.id, step))
				return
	if closing and h.group(&"move").is_ready() and not _any_in_reach(b, u, 1 if mode == "batch" else 2):
		if own_move != null:
			var stalled: bool = mode != "asap" and t - _progress_tick > stall_ticks
			# Hold the wanted range while cards are landing. After 4 Bells
			# with no kill, step closer anyway: a Riposte at that range is
			# not a card target, and a ride that does not close still has
			# to be taken or the hero stands until the fight times out.
			if stalled or not _any_in_reach(b, u, _want_distance(h)):
				var no_danger: Dictionary[Vector2i, int] = {}
				var prefer: int = 1 if stalled else -1
				var glide: Vector2i = _move_dest(b, u, no_danger if stalled else danger, false, -1, prefer)
				if glide == u.hex and stalled and _nearest_distance(u.hex, b.bot_foes()) > 1:
					glide = _move_dest(b, u, no_danger, true, -1, prefer)
				if glide != u.hex:
					out.append(BattleCommand.move(t, u.id, glide))
			return
		var stuck: bool = mode != "asap" and t - _progress_tick > stall_ticks
		var calm: Dictionary[Vector2i, int] = {}
		var dest: Vector2i = _step_toward_monsters(b, u, calm if stuck else danger)
		if dest != u.hex:
			out.append(BattleCommand.step_to(t, u.id, dest))


## Ward against what lands before the next Bell (Ward is removed at every
## Bell, so earlier Ward is wasted). Every bot taps a Ward face. Returns
## true if it played a card.
func _brace(b: Battle, u: Unit, out: Array[BattleCommand]) -> bool:
	var h: HeroState = u.hero
	var landing: bool = false
	for it: Intent in b.intents:
		if not b.hostile(it) or b.tick - it.declared_tick < aim_ticks:
			continue
		if b.intent_due_tick(it) - b.tick > b.bell_ticks or not b.intent_hexes(it).has(u.hex):
			continue
		landing = true
	if not landing:
		return false
	if u.ward >= 1:
		return false
	var ward_face: Face = _face_of(h, Face.WARD)
	if ward_face != null:
		out.append(BattleCommand.tap(b.tick, u.id, ward_face.uid))
	return false


## Batch play rule 0 (core rules 16.3): never hit a monster in Riposte with a
## card, and hit a Barnacle shell only with a hit that breaks it (counting
## the target's damage-taken statuses), a card that moves the monster, or
## when no unguarded monster is within 3 hexes (chipping the shell is then
## the only way forward). The asap bot ignores guards.
var _shell_ok: bool = false


## Hex the hero should stand on so a charge into a moulded unit hits the Mould.
## The hero's own hex when no Mould is up, or when that bait hex is blocked.
func _mould_bait(b: Battle, u: Unit) -> Vector2i:
	var mould: Unit = null
	for m: Unit in b.bot_foes():
		if m.alive and m.shell > 0 and m.shell_guard != null and m.shell_guard.kind == GuardData.Kind.MOULD:
			mould = m
			break
	if mould == null:
		return u.hex
	# The far side of the Mould from the well the charger comes out of, so a
	# charge aimed at the hero crosses the Mould.
	var bait: Vector2i = u.hex
	if not b.board.arena.wellsprings.is_empty():
		var well: Vector2i = b.board.arena.wellsprings[0]
		var dir: int = HexCoord.direction_between(well, mould.hex)
		bait = mould.hex + HexCoord.DIRECTIONS[dir]
	if bait != u.hex and not b.board.is_free(u, bait):
		return u.hex
	return bait


## A legal Move or step destination closer to `goal`, or the hero's hex.
func _step_toward_hex(b: Battle, u: Unit, goal: Vector2i, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var opt: MoveOption = b.move_option(u)
	var best: Vector2i = u.hex
	var best_d: int = HexCoord.distance_v(u.hex, goal)
	for h: Vector2i in opt.destinations:
		if danger.has(h):
			continue
		var d: int = HexCoord.distance_v(h, goal)
		if d < best_d:
			best_d = d
			best = h
	if best != u.hex:
		return best
	for i: int in 6:
		var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
		if danger.has(n) or not b.board.is_free(u, n):
			continue
		var d2: int = HexCoord.distance_v(n, goal)
		if d2 < best_d:
			best_d = d2
			best = n
	return best


func _guard_ok(u: Unit, card: CardData, v: Unit, b: Battle = null) -> bool:
	if mode == "asap" or v.team == u.team:
		return true
	if v.riposte != null:
		return false
	if v.shell_guard != null and v.shell_guard.kind == GuardData.Kind.MOULD:
		return false
	if _shell_ok:
		return true
	if v.shell > 0 and v.shell_guard != null:
		if _moves(card) or _damage_of(u, card) + _taken_bonus(v) >= v.shell_guard.break_damage:
			return true
		return b != null and not _unguarded_near(b, u)
	return true


## Extra damage `v` takes from each hit (Exposed, Corroded, Knell and the like).
func _taken_bonus(v: Unit) -> int:
	var out: int = 0
	for inst: StatusInstance in v.statuses.values():
		out += inst.data.extra_damage_taken_per_stack * inst.stacks + inst.data.next_hit_bonus
	return out


func _unguarded_near(b: Battle, u: Unit) -> bool:
	for f: Unit in b.bot_foes():
		if HexCoord.distance_v(u.hex, f.hex) <= 3 and f.riposte == null and f.shell <= 0:
			return true
	return false


## Hexes about to be hit by monster intents the bot has had time to read,
## and by heroes' Fuses that hurt heroes, with damage.
func _danger(b: Battle) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	for it: Intent in b.intents:
		if not b.hostile(it):
			continue
		if b.tick - it.declared_tick < aim_ticks:
			continue
		for h: Vector2i in b.intent_hexes(it):
			out[h] = out.get(h, 0) + it.damage
	# A hero's Set Fuse that harms heroes (Spore Bloom's patch) lands on
	# whoever stands in it: its marked hexes are read like a telegraph.
	for f: Fuse in b._fuses.live:
		if f.effects_done or f.card == null or not b._fuses._harms_heroes(f.card):
			continue
		for h: Vector2i in b._fuses.area_hexes(f):
			out[h] = out.get(h, 0) + maxi(f.card.base_damage(), 2)
	return out


## A Boiler near full is read like a telegraph: its Overheat hits every unit
## beside the hero when the next hits fill it. Other heroes keep out of the
## hexes beside a hot Stoker, and a hot Stoker keeps out of the hexes beside
## other heroes. "Hot" is within `HOT_GAUGE_MARGIN` of the gauge's max.
func _with_hot_gauges(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = danger
	var copied: bool = false
	var self_hot: bool = _hot_gauge(u)
	for v: Unit in b.heroes():
		if v == u or not v.on_board() or v.hero.downed or v.hero.ghost:
			continue
		var hot: int = 0
		if _hot_gauge(v):
			hot = v.hero.class_data.gauge.at_max_adjacent_damage
		elif self_hot:
			hot = u.hero.class_data.gauge.at_max_adjacent_damage
		if hot <= 0:
			continue
		if not copied:
			out = danger.duplicate()
			copied = true
		for i: int in 6:
			var n: Vector2i = v.hex + HexCoord.DIRECTIONS[i]
			out[n] = out.get(n, 0) + hot
	return out


func _hot_gauge(u: Unit) -> bool:
	var gd: GaugeData = u.hero.class_data.gauge
	if gd == null or gd.take_hold_intent != null or gd.at_max_adjacent_damage <= 0:
		return false
	return u.hero.gauge >= gd.max_value - HOT_GAUGE_MARGIN


func _safe_neighbor(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var best: Vector2i = u.hex
	var best_d: int = 1000000
	var foes: Array[Unit] = b.bot_foes()
	for i: int in 6:
		var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
		if danger.has(n) or not b.board.is_free(u, n):
			continue
		var d: int = _nearest_distance(n, foes)
		if d < best_d:
			best_d = d
			best = n
	return best


## Class Move destination, from the core's own move_option(): a hex out of
## danger, as close as possible to the class's wanted distance from the
## nearest monster. `escape` accepts any safe hex; otherwise the hex must
## bring the hero closer. `face_uid` is a Motion face paying for it.
func _move_dest(b: Battle, u: Unit, danger: Dictionary[Vector2i, int], escape: bool, face_uid: int = -1, prefer: int = -1, urgent: bool = false) -> Vector2i:
	var foes: Array[Unit] = b.bot_foes()
	if foes.is_empty():
		return u.hex
	var opt: MoveOption = b.move_option(u, face_uid)
	if not opt.reason.is_empty() and opt.reason != "cooldown":
		return u.hex
	var want: int = prefer if prefer >= 0 else _want_distance(u.hero)
	var bait: Vector2i = _mould_bait(b, u)
	var best: Vector2i = u.hex
	var best_score: int = 1000000 if escape else absi(_nearest_distance(u.hex, foes) - want)
	if bait != u.hex:
		best_score = HexCoord.distance_v(u.hex, bait)
	var md: MoveData = u.hero.class_data.move
	# A stalled hero dodging with a hand that needs its own objects, none in
	# reach, dodges towards the nearest one rather than back and forth in a
	# corner (Affineur with both wheels across the board).
	var anchor: Unit = _anchor_target(b, u) if escape and mode != "asap" and b.tick - _progress_tick > stall_ticks else null
	for h: Vector2i in opt.destinations:
		if danger.has(h):
			continue
		if md != null and md.verb == MoveData.Verb.DASH and md.path_damage > 0 and _path_hits_ally(b, u, opt.paths.get(h, [])):
			continue
		var gap: int = _standing_gap(b, u, h, foes)
		var score: int = HexCoord.distance_v(h, anchor.hex) if anchor != null else absi(gap - want)
		if urgent and anchor == null:
			score = gap
		if bait != u.hex and anchor == null:
			score = HexCoord.distance_v(h, bait)
		if score < best_score:
			best_score = score
			best = h
	return best


## True when a Move path passes over another hero (a dash that scalds
## everyone it passes, like Steam Dash).
func _path_hits_ally(b: Battle, u: Unit, path: Array) -> bool:
	for hx: Variant in path:
		var v: Unit = b.board.unit_at(hx)
		if v != null and v != u and v.team == u.team:
			return true
	return false


## How close the hero wants to stand to monsters: 1 when a keepsake is a
## melee attack (the Stoker's Shovel), otherwise 2.
func _want_distance(h: HeroState) -> int:
	for c: CardData in h.class_data.keepsakes:
		if c.target == CardData.Target.UNIT and c.group == CardData.Group.ARTS and c.range_hexes <= 1:
			return 1
	return 2


func _step_toward_monsters(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var foes: Array[Unit] = b.bot_foes()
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


## Gap to the nearest foe after landing on `dest`. A swap with the unit
## standing there leaves that foe on the hero's old hex, so the destination
## itself is not "distance 0".
func _standing_gap(b: Battle, u: Unit, dest: Vector2i, foes: Array[Unit]) -> int:
	var md: MoveData = u.hero.class_data.move if u.hero != null else null
	var occ: Unit = b.board.unit_at(dest)
	if md != null and md.verb == MoveData.Verb.SWAP and occ != null and occ.team != u.team:
		var best: int = HexCoord.distance_v(u.hex, occ.hex)
		for f: Unit in foes:
			if f != occ:
				best = mini(best, HexCoord.distance_v(dest, f.hex))
		return best
	return _nearest_distance(dest, foes)


## The first Tray face carrying `symbol`, preferring one with nothing else on it.
func _face_of(h: HeroState, symbol: StringName) -> Face:
	var any: Face = null
	for f: Face in h.tray:
		if not f.has(symbol):
			continue
		if f.symbols.size() == 1:
			return f
		if any == null:
			any = f
	return any


func _any_in_reach(b: Battle, u: Unit, reach: int = 2) -> bool:
	for f: Unit in b.bot_foes():
		if HexCoord.distance_v(u.hex, f.hex) <= reach:
			return true
	return false


## Best plays in hand (simulation play rule "batch", core rules 16.3):
## 1. a card that would Answer a live intent on a hero; 2. a card into an
## opening (an Exposed target); 3. otherwise hold Arts and Calls until
## batch_cards are ready or a telegraph on the hero is about to land, then
## fire them together on one shared target (cards that cannot
## reach it follow after). Rites are played as soon as they are drawn unless
## the same Rite is already running.
func _best_cards(b: Battle, u: Unit) -> Array[BattleCommand]:
	var cmds: Array[BattleCommand] = _chosen_cards(b, u)
	if cmds.is_empty() and b.tick - _progress_tick > stall_ticks and not _damage_has_target(b, u):
		# A hand whose cards have no good target (only utility cards, or
		# damage cards none of which can reach: Affineur wheel cards with
		# the wheels far away) would never be played, so its slots would
		# never draw again and the hero would stand for the rest of the
		# fight. Once the fight has stalled (no monster has fallen for
		# stall_ticks), play one so the deck cycles.
		return _cycle_play(b, u)
	return cmds


## True when any card in the hand can deal damage, ready or not (a Boiler
## card counts even while the gauge is empty).
func _hand_has_damage(u: Unit) -> bool:
	for card: CardData in u.hero.hand.slots:
		if card == null:
			continue
		if card.base_damage() > 0:
			return true
		for e: EffectData in card.effects:
			if e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
				return true
	return false


## True when a damage card in the hand has a plan now, ready or not, so the
## bot is holding it for a batch rather than stuck.
func _damage_has_target(b: Battle, u: Unit) -> bool:
	for card: CardData in u.hero.hand.slots:
		if card != null and _is_damage(card) and not _plan(b, u, card).is_empty():
			return true
	return false


func _is_damage(card: CardData) -> bool:
	if card.base_damage() > 0:
		return true
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
			return true
	return false


## A Move destination nearer the hero's nearest own object that a hand card
## needs within its anchor range when no card in hand can use one now, or
## the hero's hex when none is needed or none is closer.
func _anchor_move(b: Battle, u: Unit) -> Vector2i:
	var target: Unit = _anchor_target(b, u)
	if target == null:
		return u.hex
	var opt: MoveOption = b.move_option(u)
	if not opt.reason.is_empty():
		return u.hex
	var best: Vector2i = u.hex
	var best_d: int = HexCoord.distance_v(u.hex, target.hex)
	for h: Vector2i in opt.destinations:
		var d: int = HexCoord.distance_v(h, target.hex)
		if d < best_d:
			best_d = d
			best = h
	return best


## The hero's nearest own object that a hand card needs within its anchor
## range, when no card in hand can use one now; null otherwise.
func _anchor_target(b: Battle, u: Unit) -> Unit:
	var target: Unit = null
	for card: CardData in u.hero.hand.slots:
		if card == null or card.anchor_summon == &"" or card.anchor_range <= 0:
			continue
		if not b._movement._own_summons(u, card.anchor_summon, card.anchor_range).is_empty():
			return null
		for v: Unit in b._movement._own_summons(u, card.anchor_summon, 1000):
			if target == null or HexCoord.distance_v(u.hex, v.hex) < HexCoord.distance_v(u.hex, target.hex):
				target = v
	return target


## One play of a ready utility card, so its slot draws again: its own plan
## when it has one, otherwise the first legal target that hits no ally.
## Cards without drawbacks and with the shortest cooldown go first; Rites
## already running are skipped.
func _cycle_play(b: Battle, u: Unit) -> Array[BattleCommand]:
	var ready: Array[CardData] = []
	for card: CardData in u.hero.hand.playable():
		if b.can_play(u, card) and not _rite_running(u, card):
			ready.append(card)
	ready.sort_custom(func(x: CardData, y: CardData) -> bool:
		if x.drawbacks.is_empty() != y.drawbacks.is_empty():
			return x.drawbacks.is_empty()
		return x.cooldown_seconds < y.cooldown_seconds)
	for card: CardData in ready:
		var plan: Array = _plan(b, u, card)
		if not plan.is_empty() and b.check_command(plan[1]) == "":
			return [plan[1]]
		for cmd: BattleCommand in _cycle_targets(b, u, card):
			if b.check_command(cmd) == "":
				return [cmd]
	return []


## Candidate plays of `card` that hit no ally: on self, on the nearest
## monster, along a clear line, or on a nearby hex.
func _cycle_targets(b: Battle, u: Unit, card: CardData) -> Array[BattleCommand]:
	var t: int = b.tick
	var out: Array[BattleCommand] = []
	match card.target:
		CardData.Target.SELF, CardData.Target.ALLY_OR_SELF:
			# A direction, for a card that takes one (Turn the Wheels): towards
			# the nearest monster.
			var dir: int = 0
			var foes_near: Array[Unit] = b.bot_foes()
			if not foes_near.is_empty():
				var near: Unit = foes_near[0]
				for f: Unit in foes_near:
					if HexCoord.distance_v(u.hex, f.hex) < HexCoord.distance_v(u.hex, near.hex):
						near = f
				if near.hex != u.hex:
					dir = HexCoord.direction_between(u.hex, near.hex)
			out.append(BattleCommand.play(t, u.id, card.id, u.id, u.hex, dir))
		CardData.Target.UNIT:
			var foes: Array[Unit] = b.bot_foes()
			foes.sort_custom(func(x: Unit, y: Unit) -> bool: return HexCoord.distance_v(u.hex, x.hex) < HexCoord.distance_v(u.hex, y.hex))
			for f: Unit in foes:
				out.append(BattleCommand.play(t, u.id, card.id, f.id, f.hex))
		CardData.Target.LINE:
			for d: int in 6:
				var clear: bool = true
				for hx: Vector2i in b.board.line(u.hex, d, maxi(card.area, 1)):
					var v: Unit = b.board.unit_at(hx)
					if v != null and v.team == u.team:
						clear = false
				if clear:
					out.append(BattleCommand.play(t, u.id, card.id, -1, Vector2i.ZERO, d))
		CardData.Target.RADIUS, CardData.Target.ADJACENT:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else card.area
			for v: Unit in b.units:
				if v != u and v.on_board() and v.team == u.team and HexCoord.distance_v(u.hex, v.hex) <= rad:
					return out
			out.append(BattleCommand.play(t, u.id, card.id))
		CardData.Target.EMPTY_HEX, CardData.Target.HEX:
			# A summon goes close; terrain or a Fuse goes as far as it reaches.
			var radii: Array = range(1, maxi(card.range_hexes, 1) + 1)
			if card.target == CardData.Target.HEX:
				radii.reverse()
			for r: int in radii:
				for hx: Vector2i in HexCoord.ring(u.hex, r):
					if b.board.unit_at(hx) == null:
						out.append(BattleCommand.play(t, u.id, card.id, -1, hx))
	return out


func _chosen_cards(b: Battle, u: Unit) -> Array[BattleCommand]:
	var cmds: Array[BattleCommand] = _pick_cards(b, u)
	if mode != "batch":
		return cmds
	# Night 5: a chorister dies to one hit, so a ready damage card is not held
	# for the batch while a telegraph covers one.
	if _citizen_threatened(b):
		var rescue: Array[BattleCommand] = _held_damage(b, u, cmds)
		if not rescue.is_empty():
			cmds.append_array(rescue)
			return cmds
	# Answer (core rules 5.3): while the bot holds for the batch and a seen
	# telegraph is about to land, the held cards go into it together: the
	# others on the answered monster, the Answer cards last. A lone damage Answer waits for company.
	# A shield or other answer with no damage is played at once, so it still
	# lands inside the telegraph. A batch that fires anyway keeps its own
	# shared target.
	var answers: Array[BattleCommand] = _answer_plays(b, u, true)
	if not answers.is_empty() and (cmds.is_empty() or _telegraph_landing(b, u)):
		var taken: Dictionary[StringName, int] = {}
		for a: BattleCommand in answers:
			taken[a.card_id] = taken.get(a.card_id, 0) + 1
		var rest: Array[BattleCommand] = []
		for c: BattleCommand in cmds:
			if taken.get(c.card_id, 0) > 0:
				taken[c.card_id] -= 1
			else:
				rest.append(c)
		rest.append_array(_join_answer(b, u, answers, rest))
		var batch: Array[BattleCommand] = _retarget(b, u, _answer_focus(b, u, answers), rest)
		batch.append_array(answers)
		if batch.size() >= 2 or not _has_damage(u, answers):
			_dmg_held_since.erase(u.id)
			return batch
	if not cmds.is_empty():
		var utility_only: bool = true
		for c: BattleCommand in cmds:
			var played: CardData = _card_in_hand(u, c.card_id)
			if played == null or _damage_of(u, played) > 0:
				utility_only = false
		if utility_only:
			# A ready damage card is never held past a non-damage play.
			for extra: BattleCommand in _held_damage(b, u, cmds):
				cmds.append(extra)
		if _has_damage(u, cmds):
			_dmg_held_since.erase(u.id)
		return cmds
	# Nothing picked: a ready damage card is not held longer than about its
	# own cooldown while the bot waits to batch.
	if not _dmg_held_since.has(u.id):
		var ready_dmg: bool = false
		for card: CardData in u.hero.hand.playable():
			if card.group != CardData.Group.RITES and b.can_play(u, card) and _damage_of(u, card) > 0:
				ready_dmg = true
		if ready_dmg:
			_dmg_held_since[u.id] = b.tick
		return cmds
	var shortest: float = 999.0
	var any: bool = false
	for card: CardData in u.hero.hand.playable():
		if card.group != CardData.Group.RITES and b.can_play(u, card) and _damage_of(u, card) > 0:
			any = true
			shortest = minf(shortest, card.cooldown_seconds)
	if not any:
		_dmg_held_since.erase(u.id)
		return cmds
	if b.tick - _dmg_held_since[u.id] < SimClock.new(b.rules.tick_rate).seconds_to_ticks(shortest):
		return cmds
	_dmg_held_since.erase(u.id)
	return _held_damage(b, u, cmds)


## batch: plays for every ready Arts or Calls card that would Answer
## (core rules 5.3, Battle.answer_eligible), each aimed into a hex of a live
## enemy telegraph the bot has had aim time to see.
func _answer_plays(b: Battle, u: Unit, landing_only: bool = false) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	if b.rules.answer_main_bonus <= 0:
		return out
	var covered: Dictionary[Vector2i, bool] = _seen_telegraph_hexes(b, landing_only)
	if covered.is_empty():
		return out
	for card: CardData in u.hero.hand.playable():
		if card.group == CardData.Group.RITES or _special(card) or not b.can_play(u, card):
			continue
		if not b.answer_eligible(u, card):
			continue
		var cmd: BattleCommand = _answer_plan(b, u, card, covered)
		if cmd == null or not _drawback_ok(b, u, card, cmd):
			continue
		out.append(cmd)
	return out


## A summon beside the choristers seals the Choir Loft. Hold those cards
## until the citizens have walked out or fallen.
func _blocks_citizens(b: Battle, card: CardData) -> bool:
	if card == null or card.summon == null or b.setup == null or b.setup.encounter == null:
		return false
	if b.setup.encounter.objective != EncounterData.Objective.PROTECT_CITIZENS:
		return false
	for u: Unit in b.units:
		if u.citizen and u.alive:
			return true
	return false


## True on a Night 5 fight. Other nights leave the bot unchanged.
func _rhythm(b: Battle) -> bool:
	return b.setup != null and b.setup.encounter != null and b.setup.encounter.rhythm


## A living chorister stands in a live hostile telegraph.
func _citizen_threatened(b: Battle) -> bool:
	if not _rhythm(b):
		return false
	for citizen: Unit in b.units:
		if not citizen.citizen or not citizen.alive or not citizen.on_board():
			continue
		for it: Intent in b.intents:
			if b.hostile(it) and b.intent_hexes(it).has(citizen.hex):
				return true
	return false


## A glide that does not shorten the straight line, chosen by the walking
## distance around choristers and walls to a hex beside the nearest foe.
func _detour_dest(b: Battle, u: Unit, danger: Dictionary[Vector2i, int]) -> Vector2i:
	var foes: Array[Unit] = b.bot_foes()
	if foes.is_empty():
		return u.hex
	var goal_from: int = _walk_distance(b, u, u.hex, foes)
	var opt: MoveOption = b.move_option(u)
	var best: Vector2i = u.hex
	var best_d: int = goal_from
	for h: Vector2i in opt.destinations:
		if danger.has(h):
			continue
		var d: int = _walk_distance(b, u, h, foes)
		if d < best_d:
			best_d = d
			best = h
	return best


## Steps from `start` to a hex beside the nearest foe. Occupied hexes block,
## except the foe itself. -1 when no path exists.
func _walk_distance(b: Battle, u: Unit, start: Vector2i, foes: Array[Unit]) -> int:
	var goals: Dictionary[Vector2i, bool] = {}
	for f: Unit in foes:
		for dir: Vector2i in HexCoord.DIRECTIONS:
			goals[f.hex + dir] = true
		goals[f.hex] = true
	if goals.has(start):
		return 0
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	var dist: Dictionary[Vector2i, int] = {start: 0}
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for dir: Vector2i in HexCoord.DIRECTIONS:
			var nxt: Vector2i = cur + dir
			if seen.has(nxt):
				continue
			if not b.board.is_free(u, nxt) and not goals.has(nxt):
				continue
			if b.board.cell(nxt) == Board.Cell.NONE:
				continue
			seen[nxt] = true
			dist[nxt] = dist[cur] + 1
			if goals.has(nxt):
				return dist[nxt]
			queue.append(nxt)
	return 999


## Hexes of live enemy telegraphs declared at least aim time ago; with
## landing_only, just those landing within the batch time.
func _seen_telegraph_hexes(b: Battle, landing_only: bool = false) -> Dictionary[Vector2i, bool]:
	var covered: Dictionary[Vector2i, bool] = {}
	for it: Intent in b.intents:
		if not b.hostile(it) or b.tick - it.declared_tick < aim_ticks:
			continue
		if landing_only and b.intent_due_tick(it) - b.tick > batch_ticks:
			continue
		for h: Vector2i in b.intent_hexes(it):
			covered[h] = true
	return covered


## A play of the card that touches a covered hex, or null. A unit card
## takes the weakest monster standing in the telegraph; a self or ally card
## shields a hero standing in it; other cards keep their usual aim when it
## touches the telegraph.
func _answer_plan(b: Battle, u: Unit, card: CardData, covered: Dictionary[Vector2i, bool]) -> BattleCommand:
	var t: int = b.tick
	var target_kind: CardData.Target = card.target
	if target_kind == CardData.Target.UNIT and not _free_aim(card):
		target_kind = CardData.Target.HEX  # aimed by _plan below
	match target_kind:
		CardData.Target.UNIT:
			var best: Unit = null
			for f: Unit in b.bot_foes():
				if not covered.has(f.hex) or HexCoord.distance_v(u.hex, f.hex) > card.range_hexes or not _guard_ok(u, card, f, b):
					continue
				if card.second_monster and b.second_monster(u, card, f) == null:
					continue
				if best == null or f.hp < best.hp:
					best = f
			if best != null:
				return BattleCommand.play(t, u.id, card.id, best.id, best.hex)
			return null
		CardData.Target.SELF:
			return BattleCommand.play(t, u.id, card.id, u.id) if covered.has(u.hex) else null
		CardData.Target.ALLY_OR_SELF:
			if covered.has(u.hex):
				return BattleCommand.play(t, u.id, card.id, u.id)
			for v: Unit in b.heroes():
				if v != u and v.active() and covered.has(v.hex) and HexCoord.distance_v(u.hex, v.hex) <= card.range_hexes:
					return BattleCommand.play(t, u.id, card.id, v.id, v.hex)
			return null
	var p: Array = _plan(b, u, card)
	if p.is_empty():
		return null
	var hits: Array[Unit] = []
	hits.assign(p[2])
	for v: Unit in hits:
		if covered.has(v.hex):
			return p[1]
	if covered.has(u.hex) and _main_on_self(card):
		return p[1]
	return null


## Plays for the other ready damage cards, aimed at the first answered
## monster when they can reach it, else as _held_damage would aim them.
func _join_answer(b: Battle, u: Unit, answers: Array[BattleCommand], already: Array[BattleCommand]) -> Array[BattleCommand]:
	var all: Array[BattleCommand] = []
	all.append_array(already)
	all.append_array(answers)
	return _held_damage(b, u, all)


## The first monster an Answer play targets, or null.
func _answer_focus(b: Battle, u: Unit, answers: Array[BattleCommand]) -> Unit:
	for a: BattleCommand in answers:
		var v: Unit = b.unit(a.target_id)
		if v != null and v.team != u.team:
			return v
	return null


## Unit-target plays aimed at focus when they can reach it, so they share
## the Answer's target for the batch.
func _retarget(b: Battle, u: Unit, focus: Unit, cmds: Array[BattleCommand]) -> Array[BattleCommand]:
	if focus == null:
		return cmds
	var out: Array[BattleCommand] = []
	for c: BattleCommand in cmds:
		var card: CardData = _card_in_hand(u, c.card_id)
		if c.target_id >= 0 and b.unit(c.target_id) != null and b.unit(c.target_id).team != u.team and card != null and card.target == CardData.Target.UNIT and _free_aim(card) and not card.second_monster and card.drawbacks.is_empty() and HexCoord.distance_v(u.hex, focus.hex) <= card.range_hexes and _guard_ok(u, card, focus, b):
			out.append(BattleCommand.play(b.tick, u.id, card.id, focus.id, focus.hex))
		else:
			out.append(c)
	return out


func _main_on_self(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.on_self and e.kind in [EffectData.Kind.DAMAGE, EffectData.Kind.PUSH, EffectData.Kind.PULL, EffectData.Kind.WARD, EffectData.Kind.RIND]:
			return true
	return false


func _card_in_hand(u: Unit, id: StringName) -> CardData:
	for card: CardData in u.hero.hand.slots:
		if card != null and card.id == id:
			return card
	return null


func _has_damage(u: Unit, cmds: Array[BattleCommand]) -> bool:
	for c: BattleCommand in cmds:
		var card: CardData = _card_in_hand(u, c.card_id)
		if card != null and _damage_of(u, card) > 0:
			return true
	return false


## Plays for the ready damage cards the batch bot is holding, aimed even at
## a Barnacle shell the cards cannot break on their own (they chip it).
func _held_damage(b: Battle, u: Unit, already: Array[BattleCommand]) -> Array[BattleCommand]:
	var out: Array[BattleCommand] = []
	var used: Dictionary[StringName, int] = {}
	for c: BattleCommand in already:
		used[c.card_id] = used.get(c.card_id, 0) + 1
	var was: bool = _shell_ok
	_shell_ok = true
	for card: CardData in u.hero.hand.playable():
		if card.group == CardData.Group.RITES or not b.can_play(u, card) or _damage_of(u, card) <= 0 or _blocks_citizens(b, card):
			continue
		if used.get(card.id, 0) > 0:
			used[card.id] -= 1
			continue
		if not card.drawbacks.is_empty():
			var dp: Array = _plan(b, u, card)
			if dp.is_empty() or not _drawback_ok(b, u, card, dp[1]):
				continue
			out.append(dp[1])
			continue
		var p: Array = _plan(b, u, card)
		if not p.is_empty():
			out.append(p[1])
	_shell_ok = was
	return out


func _pick_cards(b: Battle, u: Unit) -> Array[BattleCommand]:
	var hand: CardHand = u.hero.hand
	var threats: Dictionary[int, bool] = _threatening_monsters(b)
	var ready: Array[CardData] = []
	## Drawback cards held back by rule 5; they still join a batch.
	var held: Array[CardData] = []
	for card: CardData in hand.playable():
		if not b.can_play(u, card) or _blocks_citizens(b, card):
			continue
		if card.group == CardData.Group.RITES:
			if _rite_running(u, card):
				continue
			if _special(card):
				var sp: Array = _special_plan(b, u, card)
				# Flocking is timed: play it at once when a lamb or ally
				# stands in a live telegraph.
				if not sp.is_empty() and (_flock_urgent(b, u, card) or _drawback_ok(b, u, card, sp[1])):
					return [sp[1]]
				continue
			if card.target == CardData.Target.SELF:
				var own: BattleCommand = BattleCommand.play(b.tick, u.id, card.id, u.id)
				if _drawback_ok(b, u, card, own):
					return [own]
				continue
			var rite_plan: Array = _plan(b, u, card)
			if not rite_plan.is_empty() and _drawback_ok(b, u, card, rite_plan[1]):
				return [rite_plan[1]]
			continue
		if mode == "batch" and not card.drawbacks.is_empty():
			var dp: Array = _plan(b, u, card)
			if dp.is_empty() or not _drawback_ok(b, u, card, dp[1]):
				held.append(card)
				continue
		ready.append(card)
	if mode == "asap":
		var all: Array[BattleCommand] = []
		for card: CardData in ready:
			var p: Array = _plan(b, u, card)
			if not p.is_empty():
				all.append(p[1])
		return all
	var keep: int = keep_ready + (1 if hand.slots.size() >= keep_extra_from_hand else 0)
	var best_kept: BattleCommand = null
	var best_kept_score: int = 0
	var best: BattleCommand = null
	var best_score: int = 0
	for card: CardData in ready:
		var plan: Array = _plan(b, u, card)
		if plan.is_empty():
			continue
		var hit: Array[Unit] = []
		hit.assign(plan[2])
		var bonus: int = 0
		for v: Unit in hit:
			if threats.has(v.id) and (_damage_of(u, card) >= v.hp or _moves(card)):
				bonus = maxi(bonus, 100000)
			if v.has_status(&"exposed"):
				bonus = maxi(bonus, 10000)
		if bonus > 0 and plan[0] + bonus > best_score:
			best_score = plan[0] + bonus
			best = plan[1]
		elif bonus == 0 and plan[0] > best_kept_score:
			best_kept_score = plan[0]
			best_kept = plan[1]
	if best != null:
		return [best]
	if mode == "keep1":
		# Play the best-value card while more than `keep` are ready.
		if best_kept != null and ready.size() > keep:
			return [best_kept]
		return []
	# Hold for the batch unless a telegraph is about to land or no locked
	# slot is still coming back (the hand cannot get any fuller).
	if ready.size() < batch_cards and hand.locked_count() > 0 and not _telegraph_landing(b, u):
		return []
	ready.append_array(held)
	return _fire_batch(b, u, ready)


## batch play rule 5 (core rules 16.3): play a drawback card only when every
## drawback would cost nothing (Battle.aim_preview); after waiting
## drawback_wait_ticks, play it anyway above half HP. Other modes ignore it.
## A missing preview, or one with no costs, is not free.
func _drawback_ok(b: Battle, u: Unit, card: CardData, cmd: BattleCommand) -> bool:
	if mode != "batch" or card.drawbacks.is_empty():
		return true
	# A shield played onto a hero inside a seen telegraph protects now and
	# gets the Answer bonus: its drawback is worth paying at any HP.
	if _shield_answers(b, u, card, cmd):
		return true
	var slot: int = u.hero.hand.find_slot(card.id)
	var hex: Vector2i = u.hex
	var target: Unit = b.unit(cmd.target_id)
	if target != null and target != u:
		hex = target.hex
	elif card.target == CardData.Target.LINE:
		hex = u.hex + HexCoord.DIRECTIONS[posmod(cmd.direction, 6)]
	elif card.target == CardData.Target.EMPTY_HEX or card.target == CardData.Target.HEX:
		hex = cmd.target_hex
	var key: String = "%d:%s" % [u.id, card.id]
	var preview: AimPreview = b.aim_preview(u, slot, hex)
	var free: bool = false
	if preview != null and preview.drawbacks.size() == card.drawbacks.size():
		free = true
		for c: AimPreview.DrawbackCost in preview.drawbacks:
			if c == null or c.data == null:
				free = false
				continue
			if c.data.kind == DrawbackData.Kind.ENRAGE and not c.free and target != null:
				# The target also dies if the ready cards together kill it.
				free = free and _ready_damage(u) >= target.hp
			else:
				free = free and c.free
	if free:
		_drawback_held.erase(key)
		return true
	if not _drawback_held.has(key):
		_drawback_held[key] = b.tick
	if b.tick - _drawback_held[key] >= drawback_wait_ticks and u.hp * 2 > u.max_hp:
		_drawback_held.erase(key)
		return true
	return false


func _shield_answers(b: Battle, u: Unit, card: CardData, cmd: BattleCommand) -> bool:
	var shield: bool = false
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.WARD or e.kind == EffectData.Kind.RIND:
			shield = true
	if not shield:
		return false
	var v: Unit = b.unit(cmd.target_id) if cmd.target_id >= 0 else u
	if v == null or v.team != u.team:
		return false
	return _seen_telegraph_hexes(b).has(v.hex)


## Damage of every ready Arts and Calls card together (a batch's base).
func _ready_damage(u: Unit) -> int:
	var total: int = 0
	for c: CardData in u.hero.hand.playable():
		if c.group != CardData.Group.RITES:
			total += _damage_of(u, c)
	return total


func _loads_dice(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.LOAD_DIE:
			return true
	return false


## Who a support card lands on: an ally within range for a card that loads an
## ally's dice (Witness), else the caster, so a solo hero never dead-draws it.
func _support_target(b: Battle, u: Unit, card: CardData) -> Unit:
	if card.target != CardData.Target.ALLY_OR_SELF or not _loads_dice(card):
		return u
	for v: Unit in b.heroes():
		if v != u and v.active() and HexCoord.distance_v(u.hex, v.hex) <= card.range_hexes:
			return v
	return u


func _tends_allies(card: CardData) -> bool:
	return card.summon != null and (card.summon.bell_heal_adjacent_allies > 0 or card.summon.bell_faces_adjacent_heroes > 0)


func _rite_running(u: Unit, card: CardData) -> bool:
	if card.rite_status != null and u.has_status(card.rite_status.id):
		return true
	for rec: HeroState.RiteRecord in u.hero.rites:
		if rec.card_id == card.id:
			return true
	return false


## True if a live intent covering the hero lands within the batch time.
func _telegraph_landing(b: Battle, u: Unit) -> bool:
	for it: Intent in b.intents:
		if not b.hostile(it):
			continue
		if b.intent_due_tick(it) - b.tick > batch_ticks:
			continue
		if b.intent_hexes(it).has(u.hex):
			return true
		if _rhythm(b):
			for citizen: Unit in b.units:
				if citizen.citizen and citizen.alive and citizen.on_board() and b.intent_hexes(it).has(citizen.hex):
					return true
	return false


## Fires every ready card: first those that hit the monster most of them
## can reach (weakest first), then the rest.
func _fire_batch(b: Battle, u: Unit, ready: Array[CardData]) -> Array[BattleCommand]:
	var plans: Array[Array] = []
	var counts: Dictionary[int, int] = {}
	for card: CardData in ready:
		var opts: Array = _plans_by_target(b, u, card)
		plans.append(opts)
		for id: int in opts[0]:
			counts[id] = counts.get(id, 0) + 1
	var shared: int = -1
	for id: int in counts:
		var m: Unit = b.unit(id)
		if shared < 0 or counts[id] > counts[shared] or (counts[id] == counts[shared] and (m.hp > b.unit(shared).hp or (m.hp == b.unit(shared).hp and id < shared))):
			shared = id
	var first: Array = []
	var rest: Array[BattleCommand] = []
	for i: int in ready.size():
		var opts: Array = plans[i]
		var by_target: Dictionary = opts[0]
		if shared >= 0 and by_target.has(shared):
			# Cards that move the target go last so it stays in reach.
			var key: int = _damage_of(u, ready[i]) + (1000 if _moves(ready[i]) else 0)
			first.append([key, i, by_target[shared]])
		elif opts[1] != null:
			rest.append(opts[1])
	first.sort_custom(func(a: Array, c: Array) -> bool:
		return a[1] < c[1] if a[0] == c[0] else a[0] < c[0])
	var out: Array[BattleCommand] = []
	for f: Array in first:
		out.append(f[2])
	out.append_array(rest)
	return out


## [ {monster id: command that hits it}, best command or null ] for a card.
func _plans_by_target(b: Battle, u: Unit, card: CardData) -> Array:
	var by_target: Dictionary = {}
	var t: int = b.tick
	if card.target == CardData.Target.UNIT and _free_aim(card):
		for f: Unit in b.bot_foes():
			if HexCoord.distance_v(u.hex, f.hex) <= card.range_hexes and _guard_ok(u, card, f, b) and BotDeckPlansE.unit_ok(b, u, card, f) and not BotDeckPlansE.handles(card):
				by_target[f.id] = BattleCommand.play(t, u.id, card.id, f.id, f.hex)
	var plan: Array = _plan(b, u, card)
	if plan.is_empty():
		return [by_target, null]
	if card.target != CardData.Target.UNIT or not _free_aim(card):
		var hits: Array[Unit] = []
		hits.assign(plan[2])
		for v: Unit in hits:
			by_target[v.id] = plan[1]
	return [by_target, plan[1]]


## Monsters with a live intent covering an active hero.
func _threatening_monsters(b: Battle) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for it: Intent in b.intents:
		var owner: Unit = b.unit(it.owner_id)
		if owner == null or owner.team != Unit.Team.MONSTERS:
			continue
		for h: Vector2i in b.intent_hexes(it):
			var v: Unit = b.board.unit_at(h)
			if v != null and ((v.is_hero() and v.active()) or (v.citizen and v.alive)):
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
	if _special(card):
		return _special_plan(b, u, card)
	var t: int = b.tick
	var dmg: int = maxi(card.base_damage(), 1)
	if card.effects.size() > 0 and card.effects[0].kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
		dmg = u.hero.gauge
	var foes: Array[Unit] = b.bot_foes()
	if card.target == CardData.Target.HEX and card.fuse_seconds > 0.0:
		return _patch_plan(b, u, card)
	if card.fuse_clung_summon != &"":
		return _pot_plan(b, u, card)
	if card.projectile_range > 0:
		return _shot_plan(b, u, card)
	if card.target == CardData.Target.TRIANGLE:
		return _triangle_plan(b, u, card)
	if b.blanks_to_reroll(u, card) == 0:
		return []
	match card.target:
		CardData.Target.SELF, CardData.Target.ALLY_OR_SELF:
			if _nearest_distance(u.hex, foes) <= (99 if _loads_dice(card) else 3):
				var who: Unit = _support_target(b, u, card)
				if card.target == CardData.Target.ALLY_OR_SELF and _heals_or_wards(card):
					who = _neediest_hero(b, u, card)
				if who == u:
					return [1, BattleCommand.play(t, u.id, card.id, u.id), [] as Array[Unit]]
				return [1, BattleCommand.play(t, u.id, card.id, who.id, who.hex), [] as Array[Unit]]
		CardData.Target.UNIT:
			var reach: int = card.range_hexes
			var target: Unit = null
			for f: Unit in foes:
				if card.straight_line and not BattleCards.on_straight_line(u.hex, f.hex):
					continue
				if _turns_to_me(card) and not _can_turn(b, u, f):
					continue
				if HexCoord.distance_v(u.hex, f.hex) <= reach and _guard_ok(u, card, f, b) and BotDeckPlansE.unit_ok(b, u, card, f) and (target == null or f.hp < target.hp):
					target = f
			if target != null and card.second_monster:
				var second: Unit = b.second_monster(u, card, target)
				if second == null:
					return []
				return [dmg * 10 + card.range_hexes, BattleCommand.play(t, u.id, card.id, target.id, target.hex), [target, second] as Array[Unit]]
			if target != null:
				return [dmg * 10 + card.range_hexes, BattleCommand.play(t, u.id, card.id, target.id, target.hex), [target] as Array[Unit]]
		CardData.Target.ADJACENT, CardData.Target.RADIUS:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else card.area
			var hits: Array[Unit] = []
			for v: Unit in b.units:
				if v == u or not v.on_board() or HexCoord.distance_v(u.hex, v.hex) > rad:
					continue
				if v.team == u.team and not _monsters_only(card) and not _can_spare(u, card):
					return []
				if v.team != u.team:
					if not _guard_ok(u, card, v, b):
						return []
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
						if v.team == u.team or not _guard_ok(u, card, v, b):
							ally = true
						else:
							hits.append(v)
				if not ally and hits.size() > best_hits.size():
					best_hits = hits
					best_dir = d
			if best_dir >= 0:
				return [dmg * 10 * best_hits.size(), BattleCommand.play(t, u.id, card.id, -1, Vector2i.ZERO, best_dir), best_hits]
		CardData.Target.EMPTY_HEX:
			if _summon_capped(b, u, card):
				return []
			if foes.is_empty() or _nearest_distance(u.hex, foes) > 3:
				return []
			var best_hex: Vector2i = u.hex
			var best_d: int = 1000000
			for i: int in 6:
				var n: Vector2i = u.hex + HexCoord.DIRECTIONS[i]
				if HexCoord.distance_v(u.hex, n) > card.range_hexes or b.board.cell(n) != Board.Cell.STREET or b.board.unit_at(n) != null:
					continue
				var d: int = _nearest_distance(n, foes)
				if _tends_allies(card):
					d = -d  # support objects go on the side away from monsters
				if d < best_d:
					best_d = d
					best_hex = n
			if best_hex != u.hex:
				return [5, BattleCommand.play(t, u.id, card.id, -1, best_hex), [] as Array[Unit]]
	return []


## Cards whose play needs more than a target: a direction for the flock, a
## canal hex, lamps on the board, an option, or a safe moment.
func _special(card: CardData) -> bool:
	if _deck_f(card):
		return true
	if BotDeckPlansE.handles(card) or BotDeckPlans.handles(card):
		return true
	if not card.options.is_empty() and _face_options(card):
		return true
	if card.summon != null and card.summon.bell_status_monsters != &"":
		return true
	if card.rite_status != null and (card.rite_status.summon_radius_bonus > 0 or card.rite_status.flock_min_adjacent > 0):
		return true
	for e: EffectData in card.effects:
		if e.kind in [EffectData.Kind.MOVE_SUMMONS, EffectData.Kind.FLOOD, EffectData.Kind.EARLY_BELL, EffectData.Kind.DOUBLE_OR_NOTHING]:
			return true
	return false


func _flock_urgent(b: Battle, u: Unit, card: CardData) -> bool:
	return card.rite_status != null and card.rite_status.flock_min_adjacent > 0 and _party_in_telegraph(b, u)


## A lamb of `u`, or another hero, standing on a live hostile telegraph.
func _party_in_telegraph(b: Battle, u: Unit) -> bool:
	var covered: Dictionary = {}
	for it: Intent in b.intents:
		if not b.hostile(it):
			continue
		for h: Vector2i in b.intent_hexes(it):
			covered[h] = true
	if covered.is_empty():
		return false
	for v: Unit in b.units:
		if not v.on_board() or not covered.has(v.hex):
			continue
		if v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null and v.move > 0:
			return true
		if v.is_hero() and v.team == u.team and v != u:
			return true
	return false


## True when another copy of this card's summon would be rejected for the cap.
## A rejected play still counts as the bot's action, so the hero never moves.
func _summon_capped(b: Battle, u: Unit, card: CardData) -> bool:
	if card.summon == null or card.summon.cap_replaces_oldest:
		return false
	var alive: int = 0
	for v: Unit in b.units:
		if v.alive and v.owner_id == u.id and v.summon == card.summon:
			alive += 1
	return alive >= card.summon.cap


func _own_summons(b: Battle, u: Unit, lamps: bool) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in b.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null:
			if lamps == (v.summon.bell_status_monsters != &"") and (lamps or v.move > 0):
				out.append(v)
	return out


func _special_plan(b: Battle, u: Unit, card: CardData) -> Array:
	if BotDeckPlansE.handles(card):
		return BotDeckPlansE.plan(b, u, card)
	if BotDeckPlans.handles(card):
		return BotDeckPlans.plan(self, b, u, card)
	var t: int = b.tick
	var foes: Array[Unit] = b.bot_foes()
	if foes.is_empty():
		return []
	var none: Array[Unit] = []
	if _deck_f(card):
		return _deck_f_plan(b, u, card)
	if card.rite_status != null and card.rite_status.summon_radius_bonus > 0:
		return [3, BattleCommand.play(t, u.id, card.id, u.id), none] if not _own_summons(b, u, true).is_empty() else []
	if card.rite_status != null and card.rite_status.flock_min_adjacent > 0:
		var threatened: bool = _party_in_telegraph(b, u)
		if threatened or _own_summons(b, u, false).size() >= 3:
			return [8 if threatened else 3, BattleCommand.play(t, u.id, card.id, u.id), none]
		return []
	if card.summon != null:
		if _summon_capped(b, u, card):
			return []
		# Lamps: the free street hex in range beside the most monsters.
		var best_hex: Vector2i = u.hex
		var best_n: int = 0
		for h: Vector2i in b.board.hexes():
			if HexCoord.distance_v(u.hex, h) > card.range_hexes or b.board.cell(h) != Board.Cell.STREET or b.board.unit_at(h) != null:
				continue
			var n: int = 0
			for m: Unit in foes:
				if HexCoord.distance_v(m.hex, h) <= card.summon.bell_status_radius:
					n += 1
			if n > best_n:
				best_n = n
				best_hex = h
		return [5 * best_n, BattleCommand.play(t, u.id, card.id, -1, best_hex), none] if best_n > 0 else []
	if not card.options.is_empty() and _face_options(card):
		return _adjust_plan(b, u, card)
	for e: EffectData in card.effects:
		match e.kind:
			EffectData.Kind.MOVE_SUMMONS:
				var flock: Array[Unit] = _own_summons(b, u, false)
				var best_dir: int = -1
				var best_gain: int = 0
				for d: int in 6:
					var gain: int = 0
					for v: Unit in flock:
						gain += _nearest_distance(v.hex, foes) - _nearest_distance(v.hex + HexCoord.DIRECTIONS[d] * e.amount, foes)
					if gain > best_gain:
						best_gain = gain
						best_dir = d
				return [best_gain, BattleCommand.play(t, u.id, card.id, u.id, Vector2i.ZERO, best_dir), none] if best_dir >= 0 else []
			EffectData.Kind.FLOOD:
				var best_hex: Vector2i = u.hex
				var best_n: int = 0
				for h: Vector2i in b.board.hexes():
					if HexCoord.distance_v(u.hex, h) > card.range_hexes:
						continue
					var n: int = 0
					for fh: Vector2i in b.board.flood_hexes(h, e.amount):
						var v: Unit = b.board.unit_at(fh)
						if v == null:
							continue
						if v.team == u.team and not v.canal_walker:
							n = -100
						elif v.team != u.team and not v.canal_born:
							n += 1
					if n > best_n:
						best_n = n
						best_hex = h
				return [30 * best_n, BattleCommand.play(t, u.id, card.id, -1, best_hex), none] if best_n > 0 else []
			EffectData.Kind.EARLY_BELL:
				# Ring early only when no hero stands in a live monster telegraph.
				var live: bool = false
				for it: Intent in b.intents:
					if not b.hostile(it):
						continue
					live = true
					for h: Vector2i in b.intent_hexes(it):
						var v: Unit = b.board.unit_at(h)
						if v != null and v.is_hero():
							return []
				return [5, BattleCommand.play(t, u.id, card.id, u.id), none] if live else []
			EffectData.Kind.DOUBLE_OR_NOTHING:
				var best: Unit = null
				var best_faces: int = 2
				for v: Unit in b.heroes():
					if not v.active() or HexCoord.distance_v(u.hex, v.hex) > card.range_hexes:
						continue
					var n: int = 0
					for f: Face in v.hero.tray:
						if f.force() > 0 and f.force() < 3:
							n += 1
					if n > best_faces:
						best_faces = n
						best = v
				return [best_faces * 2, BattleCommand.play(t, u.id, card.id, best.id), none] if best != null else []
	return []


## Adjust the Odds: gift the best face to an ally in range, else set a low
## face to its die's best face, else flip a `force x1` up.
func _adjust_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var t: int = b.tick
	var none: Array[Unit] = []
	var cmd: BattleCommand = null
	for v: Unit in b.heroes():
		if v != u and v.active() and HexCoord.distance_v(u.hex, v.hex) <= card.range_hexes and not u.hero.tray.is_empty():
			cmd = BattleCommand.play(t, u.id, card.id, v.id)
			cmd.option = card.options.find("gift")
			return [4, cmd, none]
	for f: Face in u.hero.tray:
		if f.die != null and f.force() <= 1 and not f.is_bright(b.rules.bright_count_min):
			cmd = BattleCommand.play(t, u.id, card.id, u.id)
			cmd.option = maxi(card.options.find("set"), 0)
			return [2, cmd, none]
	return []


## True when a Ward face in the Tray would fill a socket that spares allies
## (Blow the Valve's [W]), so allies beside the hero are safe to include.
func _can_spare(u: Unit, card: CardData) -> bool:
	for sk: SocketData in card.sockets:
		if sk.spare_allies and sk.kind == SocketData.Kind.WARD and _face_of(u.hero, Face.WARD) != null:
			return true
	return false


func _monsters_only(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if not e.monsters_only and not e.on_self and not e.allies_only:
			return false
	return true


## Plan for a Set Fuse aimed at a hex (Spore Bloom's patch): the hex in
## range whose patch holds the most monsters and no hero. Heroes then treat
## the patch as danger until it bursts (_danger).
func _patch_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var best_hex: Vector2i = u.hex
	var best_n: int = 0
	var best_hits: Array[Unit] = []
	var rad: int = card.fuse_area_radius
	for hx: Vector2i in b.board.hexes():
		if HexCoord.distance_v(u.hex, hx) > card.range_hexes or b.board.cell(hx) == Board.Cell.NONE:
			continue
		var hits: Array[Unit] = []
		var ally: bool = false
		for v: Unit in b.units:
			if not v.on_board() or HexCoord.distance_v(v.hex, hx) > rad:
				continue
			if v.team == u.team:
				ally = true
				break
			if not _guard_ok(u, card, v, b):
				continue
			hits.append(v)
		if ally:
			continue
		var score: int = hits.size()
		if _citizen_threatened(b):
			var threats: Dictionary[int, bool] = _threatening_monsters(b)
			var covered: int = 0
			for v: Unit in hits:
				if threats.has(v.id):
					covered += 1
			if covered == 0:
				continue
			score = covered * 10 + hits.size()
		if score <= best_n:
			continue
		best_n = score
		best_hex = hx
		best_hits = hits
	if best_n == 0:
		return []
	return [maxi(card.base_damage(), 2) * 10 * best_n, BattleCommand.play(b.tick, u.id, card.id, -1, best_hex), best_hits]


## Boil-Over: a Fuse clung to one of the hero's own objects (the cauldron).
## Aimed when a monster stands beside the object and no hero does; heroes
## then read the ring as danger until it boils (_danger).
func _pot_plan(b: Battle, u: Unit, card: CardData) -> Array:
	for v: Unit in b.units:
		if not v.alive or v.kind != Unit.Kind.SUMMON or v.owner_id != u.id or v.summon == null or v.summon.id != card.fuse_clung_summon:
			continue
		if HexCoord.distance_v(u.hex, v.hex) > card.range_hexes:
			continue
		var hits: Array[Unit] = []
		var hero_beside: bool = false
		for w: Unit in b.units:
			if w == v or not w.on_board() or HexCoord.distance_v(w.hex, v.hex) != 1:
				continue
			if w.team == u.team:
				hero_beside = hero_beside or w.is_hero()
			elif _guard_ok(u, card, w, b):
				hits.append(w)
		if hits.is_empty() or hero_beside:
			continue
		return [maxi(card.base_damage(), 2) * 10 * hits.size(), BattleCommand.play(b.tick, u.id, card.id, v.id, v.hex), hits]
	return []


## A projectile card (Shovel a Clinker): the direction whose first unit
## within range is a monster, nearest first. Never along a line whose first
## unit is an ally.
func _shot_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var best_dir: int = -1
	var best_d: int = 1000000
	var best_target: Unit = null
	for d: int in 6:
		var at: Vector2i = u.hex
		for k: int in card.projectile_range:
			at += HexCoord.DIRECTIONS[d]
			if b.board.cell(at) == Board.Cell.NONE or b.board.is_solid(at):
				break
			var v: Unit = b.board.unit_at(at)
			if v == null or not v.on_board():
				continue
			if v.team != u.team and _guard_ok(u, card, v, b) and k < best_d:
				best_d = k
				best_dir = d
				best_target = v
			break
	if best_dir < 0:
		return []
	return [card.base_damage() * 10, BattleCommand.play(b.tick, u.id, card.id, -1, Vector2i.ZERO, best_dir), [best_target] as Array[Unit]]


## Rennet: the three touching hexes in range that hold the most monsters and
## no hero.
func _triangle_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var best_n: int = 0
	var best_hits: Array[Unit] = []
	var best_cmd: BattleCommand = null
	for hx: Vector2i in b.board.hexes():
		if HexCoord.distance_v(u.hex, hx) > card.range_hexes:
			continue
		var tri: Array[Vector2i] = b._cards.triangle_at(u, card, hx)
		if tri.is_empty():
			continue
		var hits: Array[Unit] = []
		var ally: bool = false
		for h: Vector2i in tri:
			var v: Unit = b.board.unit_at(h)
			if v == null:
				continue
			if v.team == u.team:
				ally = true
				break
			if _guard_ok(u, card, v, b):
				hits.append(v)
		if ally:
			continue
		var score: int = hits.size()
		if _citizen_threatened(b):
			var threats: Dictionary[int, bool] = _threatening_monsters(b)
			var covered: int = 0
			for v: Unit in hits:
				if threats.has(v.id):
					covered += 1
			if covered == 0:
				continue
			score = covered * 10 + hits.size()
		if score <= best_n:
			continue
		best_n = score
		best_hits = hits
		best_cmd = BattleCommand.play(b.tick, u.id, card.id, -1, hx)
	if best_cmd == null:
		return []
	return [maxi(card.base_damage(), 1) * 10 * best_n + 5, best_cmd, best_hits]


# --- Underwriter, Half-Drowned and Notary cards ------------------------------

## Cards from the Underwriter, Half-Drowned and Notary decks whose play needs
## a choice the generic plans do not make: a face to hold, an intent on a
## hero, a 3-hex area, a friend to heal, insure, bet on or swap with, a
## Corruption level, or a charge face.
func _deck_f(card: CardData) -> bool:
	if card.needs_target_face or card.needs_intent_on_hero or card.triangle:
		return true
	if card.rite_status != null and (card.rite_status.insured_force_face > 0 or card.rite_status.gauge_cap > 0):
		return true
	for sk: SocketData in card.sockets:
		if sk.charge:
			return true
	for e: EffectData in card.effects:
		if e.kind in [EffectData.Kind.ADD_FORCE_FACE, EffectData.Kind.SWAP_WITH_PLAYER, EffectData.Kind.GAUGE_SPEND_HEAL]:
			return true
		if e.kind == EffectData.Kind.HEAL and card.target == CardData.Target.ALLY_OR_SELF:
			return true
	return false


func _deck_f_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var t: int = b.tick
	var none: Array[Unit] = []
	var foes: Array[Unit] = b.bot_foes()
	if card.triangle:
		return _cloud_plan(b, u, card)
	if card.needs_intent_on_hero:
		# Claim Denied: the monster in range aiming at the most heroes.
		var best: Unit = null
		var best_n: int = 0
		for m: Unit in foes:
			if HexCoord.distance_v(u.hex, m.hex) > card.range_hexes or not _guard_ok(u, card, m, b):
				continue
			var n: int = WardToCoveredEffect.heroes_under_aim(b, m).size()
			if n > best_n:
				best_n = n
				best = m
		return [40 * best_n, BattleCommand.play(t, u.id, card.id, best.id, best.hex), [best] as Array[Unit]] if best != null else []
	if card.needs_target_face:
		# Collateral: the hero in range with the fullest Tray, an ally first.
		var who: Unit = null
		for v: Unit in _heroes_in_range(b, u, card.range_hexes):
			if v.hero.tray.is_empty():
				continue
			if who == null or v.hero.tray.size() > who.hero.tray.size() or (v.hero.tray.size() == who.hero.tray.size() and who == u):
				who = v
		if who == null or _nearest_distance(u.hex, foes) > 4:
			return []
		return [3, BattleCommand.play(t, u.id, card.id, who.id, who.hex), none]
	if card.rite_status != null and card.rite_status.gauge_cap > 0:
		# Remember Her: once the gauge costs HP or nears take-hold.
		var gd: GaugeData = u.hero.class_data.gauge
		if gd == null or u.hero.gauge < maxi(gd.drain_at, 1):
			return []
		return [5, BattleCommand.play(t, u.id, card.id, u.id), none]
	if card.rite_status != null and card.rite_status.insured_force_face > 0:
		# Policy: insure the friend nearest a monster, else herself.
		var front: Unit = _front_hero(b, u, card.range_hexes, foes)
		if front == null:
			return []
		return [4, BattleCommand.play(t, u.id, card.id, front.id, front.hex), none]
	for sk: SocketData in card.sockets:
		if sk.charge:
			return _charge_plan(b, u, card, sk)
	for e: EffectData in card.effects:
		match e.kind:
			EffectData.Kind.GAUGE_SPEND_HEAL:
				var gd2: GaugeData = u.hero.class_data.gauge
				var hurt: bool = u.hp * 10 < u.max_hp * 6
				if gd2 == null or u.hero.gauge < 1 or (u.hero.gauge < maxi(gd2.drain_at, 1) and not hurt):
					return []
				return [6, BattleCommand.play(t, u.id, card.id, u.id), none]
			EffectData.Kind.HEAL:
				# Payout: the hero in range missing the most HP (3 or more).
				var who2: Unit = null
				var missing: int = 2
				for v: Unit in _heroes_in_range(b, u, card.range_hexes):
					if v.max_hp - v.hp > missing:
						missing = v.max_hp - v.hp
						who2 = v
				return [missing, BattleCommand.play(t, u.id, card.id, who2.id, who2.hex), none] if who2 != null else []
			EffectData.Kind.ADD_FORCE_FACE:
				# Futures Contract: on the friend nearest a monster, else herself.
				var front2: Unit = _front_hero(b, u, card.range_hexes, foes)
				if front2 == null:
					return []
				return [3, BattleCommand.play(t, u.id, card.id, front2.id, front2.hex), none]
			EffectData.Kind.SWAP_WITH_PLAYER:
				# Power of Attorney: swap with a friend standing in a live
				# telegraph while the Notary is not; alone, file it on
				# themself so the slot keeps turning over.
				var danger: Dictionary[Vector2i, int] = _danger(b)
				for v: Unit in _heroes_in_range(b, u, card.range_hexes):
					if v != u and danger.has(v.hex) and not danger.has(u.hex):
						return [6, BattleCommand.play(t, u.id, card.id, v.id, v.hex), none]
				if _heroes_in_range(b, u, card.range_hexes).size() > 1 or _nearest_distance(u.hex, foes) > 4:
					return []
				return [1, BattleCommand.play(t, u.id, card.id, u.id), none]
	return []


## Active heroes within `reach` of `u`, `u` included.
func _heroes_in_range(b: Battle, u: Unit, reach: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in b.heroes():
		if v.active() and HexCoord.distance_v(u.hex, v.hex) <= reach:
			out.append(v)
	return out


## The hero within `reach` nearest a monster (within 4 of one), another hero
## before `u` on a tie; null when no hero is near a monster.
func _front_hero(b: Battle, u: Unit, reach: int, foes: Array[Unit]) -> Unit:
	var best: Unit = null
	var best_d: int = 5
	for v: Unit in _heroes_in_range(b, u, reach):
		var d: int = _nearest_distance(v.hex, foes)
		if d < best_d or (d == best_d and best == u):
			best = v
			best_d = d
	return best


## A card on 3 touching hexes (Ink Cloud, Hands from Below): the hex and
## direction that catch the most monsters. A card that can hurt heroes skips
## areas with a hero in them.
func _cloud_plan(b: Battle, u: Unit, card: CardData) -> Array:
	var safe: bool = _monsters_only(card)
	var best_n: int = 0
	var best_hex: Vector2i = u.hex
	var best_dir: int = 0
	var best_hits: Array[Unit] = []
	for hx: Vector2i in b.board.hexes():
		if HexCoord.distance_v(u.hex, hx) > card.range_hexes or b.board.cell(hx) == Board.Cell.NONE:
			continue
		for d: int in 6:
			var hits: Array[Unit] = []
			var ally: bool = false
			var area: Array[Vector2i] = [hx]
			area.append_array(b._cards.triangle_hexes(hx, d))
			for h: Vector2i in area:
				var v: Unit = b.board.unit_at(h)
				if v == null or not v.on_board():
					continue
				if v.team == u.team:
					ally = true
				elif _guard_ok(u, card, v, b):
					hits.append(v)
			if (ally and not safe) or hits.size() <= best_n:
				continue
			best_n = hits.size()
			best_hex = hx
			best_dir = d
			best_hits = hits
	if best_n == 0:
		return []
	return [maxi(card.base_damage(), 1) * 10 * best_n, BattleCommand.play(b.tick, u.id, card.id, -1, best_hex, best_dir), best_hits]


## A Fuse with a charge socket (Hold Your Breath): only with a face that fills
## the charge, monsters beside the hero and no friend beside them.
func _charge_plan(b: Battle, u: Unit, card: CardData, sk: SocketData) -> Array:
	var has_face: bool = false
	for f: Face in u.hero.tray:
		if sk.fits(f):
			has_face = true
	if not has_face:
		return []
	var hits: Array[Unit] = []
	for i: int in 6:
		var v: Unit = b.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
		if v == null or not v.on_board():
			continue
		if v.team == u.team:
			return []
		hits.append(v)
	if hits.is_empty():
		return []
	return [maxi(card.base_damage(), 1) * 10 * hits.size(), BattleCommand.play(b.tick, u.id, card.id, u.id), hits]


func _turns_to_me(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.TURN_INTENTS_TO_SOURCE:
			return true
	return false


## Shift Whistle: the monster has a live aimed intent that misses the hero
## and that a turn can bring onto them.
func _can_turn(b: Battle, u: Unit, m: Unit) -> bool:
	for it: Intent in b.live_intents_of(m):
		if it.data.anchor != IntentData.Anchor.AIMED or it.canal:
			continue
		if b.intent_hexes(it).has(u.hex):
			continue
		if TurnToMeEffect.turn_for(b, it, u) >= 0:
			return true
	return false


func _heals_or_wards(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.HEAL or e.kind == EffectData.Kind.BLEED_GAUGE:
			return true
	return false


## The hero in range a heal or shield helps most: one standing in a seen
## telegraph first, then the lowest share of HP; the caster on a tie.
func _neediest_hero(b: Battle, u: Unit, card: CardData) -> Unit:
	var seen: Dictionary[Vector2i, bool] = _seen_telegraph_hexes(b)
	var best: Unit = u
	var best_score: float = (0.0 if seen.has(u.hex) else 1.0) + float(u.hp) / float(maxi(u.max_hp, 1))
	for v: Unit in b.heroes():
		if v == u or not v.active() or HexCoord.distance_v(u.hex, v.hex) > card.range_hexes:
			continue
		var score: float = (0.0 if seen.has(v.hex) else 1.0) + float(v.hp) / float(maxi(v.max_hp, 1))
		if score < best_score:
			best_score = score
			best = v
	return best


## A UNIT card the bot may aim at any monster in range: not one that needs
## its own object (Boil-Over), a straight line (Coal Hook) or an intent it
## can turn (Shift Whistle).
func _free_aim(card: CardData) -> bool:
	return card.fuse_clung_summon == &"" and not card.straight_line and not _turns_to_me(card) and not BotDeckPlans.handles(card)


## Options that pick what happens to faces (Adjust the Odds), aimed by
## _adjust_plan. A card whose options only pick an element (Ladle Lob's Milk
## or Cheese) is aimed like any other card, with its first option.
func _face_options(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind in [EffectData.Kind.FLIP_FACE, EffectData.Kind.SET_FACE, EffectData.Kind.GIFT_FACE]:
			return true
	return false
