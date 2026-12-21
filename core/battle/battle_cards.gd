class_name BattleCards
extends RefCounted
## Playing a card: sockets, targets, the hand and the play itself.

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).
func _refill_hands(u: Unit) -> void:
	if u.hero == null or u.hero.ghost:
		return
	for i: int in u.hero.hand.slots.size():
		_fill_slot(u, i)

func _fill_slot(u: Unit, i: int) -> void:
	var c: CardData = u.hero.hand.fill(i, battle.hero_rng)
	if c != null:
		battle._emit(battle.T.CARD_DRAWN, u.id, -1, i, c.id, battle.category_name(c))

func _cmd_play(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	var hand: CardHand = h.hand
	var slot: int = cmd.slot if cmd.slot >= 0 else hand.find_slot(cmd.card_id)
	if slot < 0 or slot >= hand.slots.size() or hand.slots[slot] == null:
		battle._reject(cmd, "no such card")
		return
	if not hand.clocks[slot].is_ready():
		battle._reject(cmd, "cooldown")
		return
	var card: CardData = hand.slots[slot]
	if cmd.card_id != &"" and card.id != cmd.card_id:
		battle._reject(cmd, "slot holds another card")
		return
	var g: GroupState = hand.clocks[slot]
	if card.gauge_min > 0 and h.gauge < card.gauge_min:
		battle._reject(cmd, "gauge")
		return
	if not card.options.is_empty() and (cmd.option < 0 or cmd.option >= card.options.size()):
		battle._reject(cmd, "no such option")
		return
	var fills: Array[Face] = _play_fills(u, slot, card, cmd.face_uids)
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	ctx.option = cmd.option
	ctx.fills = fills
	for i: int in card.sockets.size():
		var s: SocketData = card.sockets[i]
		if fills[i] == null:
			if s.required:
				battle._reject(cmd, "needs socket %d" % i)
				return
			continue
		battle._effects._apply_socket(u, s, fills[i], ctx)
	ctx.rares = rares_of(fills)
	if card.sink:
		ctx.sink_pay = battle.rules.sink_pay(_sink_force(fills, card.sockets.size()))
	var blot: StatusInstance = null
	if card.target == CardData.Target.LINE:
		for inst: StatusInstance in u.statuses.values():
			if inst.data.rotates_aimed_steps != 0:
				blot = inst
				break
	var targets: Array[Unit] = _card_targets(u, card, cmd, ctx, blot)
	if not ctx.error.is_empty():
		battle._reject(cmd, ctx.error)
		return
	if not _collateral_has_face(u, card, fills, targets):
		battle._reject(cmd, "no face")
		return
	if card.projectile_range > 0:
		var shot_why: String = battle._projectiles.refuse(u, ctx)
		if not shot_why.is_empty():
			battle._reject(cmd, shot_why)
			return
		# The shot's effects land on whatever it hits, later.
		targets = []
	_note_answer(u, card, ctx, targets)
	var fuse_why: String = battle._fuses.refuse(u, card, ctx, targets)
	if not fuse_why.is_empty():
		battle._reject(cmd, fuse_why)
		return
	# Commit. Faces socketed for another card go back to the Tray first.
	if h.socket_slot != slot or not cmd.face_uids.is_empty():
		_return_socketed(u)
	h.socket_slot = -1
	h.socketed.clear()
	for f: Face in fills:
		if f != null:
			battle._dice._spend_face(u, f)
	battle._effects._gain_socket_ward(u, card.sockets, fills)
	_take_charge(u, card, ctx)
	battle._interrupt_channel(u)
	var threats: Array[Battle.ThreatSnapshot] = battle._intents._threat_snapshot()
	battle._dice._start_cooldown(u, g, card.cooldown_seconds, _card_percent(u))
	_spring_cut(card, g, ctx)
	hand.take(slot)
	if not ctx.waive_drawbacks:
		battle._movement._apply_drawbacks(u, card.drawbacks, slot, targets)
	h.steps_ready += ctx.steps
	_refill_hands(u)
	h.cards_played += 1
	h.card_stat(card.id)[0] += 1
	battle._card_in_play = card.id
	battle._card_hero = h
	var played: BattleEvent = battle._emit(battle.T.CARD_PLAYED, u.id, cmd.target_id, slot, card.id, battle.category_name(card))
	played.hex = ctx.hex
	played.hexes = ctx.hexes
	if not battle._projectiles.live.is_empty() and card.projectile_range <= 0:
		battle._projectiles.turn_at(_hit_hexes(u, card, ctx, targets), u)
	if ctx.answer_bonus > 0:
		h.answer_triggers += 1
		var triggered: BattleEvent = battle._emit(battle.T.ANSWER_TRIGGERED, u.id, -1, ctx.answer_bonus, card.id)
		triggered.hex = ctx.answer_hex
		battle._intents.mark_answered(ctx.answer_hexes, u.id)
	if blot != null:
		battle._effects._remove_status(u, blot.data.id)
	if ctx.lunge:
		battle._movement._move(u, ctx.lunge_to)
	if card.fuse_seconds > 0.0:
		battle._fuses.light(u, card, slot, ctx, targets, fills, false)
		# A Fuse card's Fall Back is the caster backing away as it is lit,
		# unless it waits for the Fuse (CardData.fall_back_at_fuse).
		if not card.fall_back_at_fuse:
			_fall_back(u, card, ctx)
		battle._card_in_play = &""
		battle._card_hero = null
		return
	if card.projectile_range > 0:
		if ctx.launch_after_step:
			battle._projectiles.hold(u, card, slot, ctx)
		else:
			battle._projectiles.launch(u, card, slot, ctx)
		_fall_back(u, card, ctx)
		battle._card_in_play = &""
		battle._card_hero = null
		return
	var placed: Unit = null
	if card.summon != null:
		placed = battle._spawning._summon(u, card, ctx)
	if card.group == CardData.Group.RITES and (card.rite_status != null or ctx.rite_status != null or placed != null):
		battle._effects._start_rite(u, card, ctx, targets, placed)
	if card.target == CardData.Target.LINE and battle._effects._effect_of(card, EffectData.Kind.PUSH) != null:
		# Push the far end of the line first so near units are not blocked by it.
		targets.reverse()
	var sequenced: bool = not card.sequence_damage.is_empty()
	for i: int in targets.size():
		if sequenced:
			ctx.seq_index = i
			ctx.seq_last = i == targets.size() - 1
		battle._effects._apply_card_to(u, card, ctx, targets[i])
	ctx.seq_index = -1
	ctx.seq_last = true
	for e: EffectData in card.effects:
		if e.on_self:
			battle._effects._apply_effect(e, u, u, ctx)
	for e: EffectData in ctx.self_extra:
		battle._effects._apply_effect(e, u, u, ctx)
	_pay_anchor(u, card, ctx)
	if not ctx.waive_drawbacks:
		battle._movement._apply_drawbacks_after(u, card.drawbacks)
	CardAnchors.melt(battle, card, ctx.hexes)
	_fall_back(u, card, ctx)
	if battle._fuses.delays(card):
		battle._fuses.light(u, card, slot, ctx, targets, fills, true)
	battle._card_in_play = &""
	battle._card_hero = null
	if battle._intents._answered(threats):
		h.answers += 1
		var answer_pct: int = _card_percent(u) * battle.rules.answer_cooldown_percent / 100
		var ticks: int = roundi(card.cooldown_seconds * float(battle.rules.tick_rate) * float(answer_pct) / 100.0)
		if not g.is_ready():
			g.remaining = maxi(ticks, 0) * GroupState.SCALE
		battle._emit(battle.T.ANSWER, u.id, -1, ticks, card.id)

## Hexes a play hits, for turning a rolling keg (projectiles 4.5): its line,
## area or marked hexes, its target's hex, the hexes of the units it hits,
## and for Adjacent and Radius cards every hex in that ring around the player.
func _hit_hexes(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> Array[Vector2i]:
	var out: Array[Vector2i] = ctx.hexes.duplicate()
	if card.target in [CardData.Target.UNIT, CardData.Target.HEX, CardData.Target.EMPTY_HEX, CardData.Target.TRIANGLE]:
		out.append(ctx.hex)
	for t: Unit in targets:
		out.append(t.hex)
	var ring: int = 0
	if card.target == CardData.Target.ADJACENT:
		ring = 1
	elif card.target == CardData.Target.RADIUS:
		ring = card.area + ctx.area_bonus
	if ring > 0:
		var centre: Vector2i = ctx.hex if ctx.anchor_id >= 0 else u.hex
		for h: Vector2i in battle.board.hexes():
			if HexCoord.distance_v(h, centre) <= ring:
				out.append(h)
	return out


## Fall Back N (core rules 5.8): directly away from the target, straight
## back from a line card's direction.
func _fall_back(u: Unit, card: CardData, ctx: Battle.PlayContext) -> void:
	if card.fall_back <= 0 or not u.on_board():
		return
	var dir: int = -1
	if card.target == CardData.Target.LINE:
		dir = posmod(ctx.direction + 3, 6) if ctx.direction >= 0 else -1
	elif ctx.hex != u.hex:
		dir = HexCoord.direction_between(ctx.hex, u.hex)
	battle._movement._fall_back(u, dir, card.fall_back)


## Charge banked by Force basic uses goes on this card's main number.
## A card with no main number leaves it banked.
func _take_charge(u: Unit, card: CardData, ctx: Battle.PlayContext) -> void:
	if u.hero.charge <= 0:
		return
	var kind: int = _first_main_kind(card)
	if kind < 0:
		return
	ctx.charge = u.hero.charge
	ctx.charge_kind = kind
	u.hero.charge = 0


## Spring sockets: the slot locks less, never below half the cooldown.
func _spring_cut(card: CardData, g: GroupState, ctx: Battle.PlayContext) -> void:
	if ctx.spring_seconds <= 0.0 or g.remaining <= 0:
		return
	var cut: int = battle.rules.seconds_to_ticks(ctx.spring_seconds) * GroupState.SCALE
	g.remaining = maxi(g.remaining - cut, g.remaining / 2)


func _card_percent(u: Unit) -> int:
	return battle.rules.card_cooldown_percent(u.hero.bag_count(), u.hero.cooldown_percent)


## Force a face gives a sink card: its Force, unless it sits in the rare slot.
func _sink_force(fills: Array[Face], socket_count: int) -> int:
	var n: int = 0
	for i: int in mini(fills.size(), socket_count):
		if fills[i] != null:
			n += fills[i].force()
	return n


## Whether `f` may fill socket `s`; a null socket is the card's rare slot.
func _face_fits(f: Face, s: SocketData) -> bool:
	if s == null:
		return f != null and f.has_rare()
	return s.fits(f)


## Auto-fill priority (core rules 5.5): most of the socket's symbol (most
## Force in ANY); a rare face before an equal plain one; then the oldest
## face. A null socket is the rare slot.
func _face_rank(f: Face, s: SocketData) -> int:
	var primary: int = 0
	if s == null:
		primary = f.count(f.rare()) * 10 - f.total()
	elif s.kind == SocketData.Kind.ANY:
		primary = f.force() * 10 + f.total()
	else:
		primary = s.steps(f) * 10 + (1 if f.has_rare() else 0)
	return primary * 100000 - f.added_tick

## The faces a play of `slot` spends: the ones socketed by hand for that card
## (core rules 5.5: nothing else fills a socket), else the explicit uids, else
## auto-fill.
func _play_fills(u: Unit, slot: int, card: CardData, explicit: PackedInt32Array) -> Array[Face]:
	var h: HeroState = u.hero
	if explicit.is_empty() and h.socket_slot == slot and h.socketed_count() > 0:
		var out: Array[Face] = []
		out.resize(card.sockets.size())
		for i: int in mini(out.size(), h.socketed.size()):
			out[i] = h.socketed[i]
		return out
	return _fill_sockets(u, card, explicit)


## What one key press would socket: the best-fitting face of `group` for the
## first open socket that reads it. Reads state only.
class SocketPick:
	var reason: String = ""
	var face: Face
	var index: int = -1


func socket_pick(u: Unit, slot: int, group: StringName) -> SocketPick:
	var pick: SocketPick = SocketPick.new()
	var h: HeroState = u.hero
	if slot < 0 or slot >= h.hand.slots.size() or h.hand.slots[slot] == null:
		pick.reason = "no such card"
		return pick
	if not h.hand.clocks[slot].is_ready():
		pick.reason = "cooldown"
		return pick
	if not h.dice_group_ids().has(group):
		pick.reason = "not a dice group"
		return pick
	var card: CardData = h.hand.slots[slot]
	if card.sockets.is_empty():
		pick.reason = "no sockets"
		return pick
	# Faces socketed for another card would go back to the Tray first.
	var held: Array[Face] = []
	var pool: Array[Face] = h.tray.duplicate()
	if h.socket_slot == slot:
		held.assign(h.socketed)
	else:
		for f: Face in h.socketed:
			if f != null:
				pool.append(f)
	held.resize(card.sockets.size())
	var open: Array[int] = []
	for i: int in card.sockets.size():
		if held[i] == null:
			open.append(i)
	var from_group: Array[Face] = []
	for f: Face in pool:
		if f.source_group == group:
			from_group.append(f)
	if open.is_empty():
		pick.reason = "sockets full"
		return pick
	if from_group.is_empty():
		pick.reason = "group cooling"
		return pick
	var best_rank: int = 0
	for f: Face in from_group:
		for i: int in open:
			if not _face_fits(f, card.sockets[i]):
				continue
			var r: int = _face_rank(f, card.sockets[i])
			if pick.face == null or r > best_rank:
				pick.face = f
				pick.index = i
				best_rank = r
			break
	if pick.face == null:
		pick.reason = "no socket fits"
	return pick


func _cmd_socket(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	var pick: SocketPick = socket_pick(u, cmd.slot, cmd.group)
	if not pick.reason.is_empty():
		battle._reject(cmd, pick.reason)
		return
	var card: CardData = h.hand.slots[cmd.slot]
	if h.socket_slot != cmd.slot:
		_return_socketed(u)
		h.socket_slot = cmd.slot
	h.socketed.resize(card.sockets.size())
	h.tray.erase(pick.face)
	h.socketed[pick.index] = pick.face
	battle._emit(battle.T.FACE_SOCKETED, u.id, pick.index, pick.face.uid, card.id)


func _cmd_unsocket(u: Unit, cmd: BattleCommand) -> void:
	if u.hero.socketed_count() == 0:
		battle._reject(cmd, "nothing socketed")
		return
	_return_socketed(u)


## Socketed faces go back to the Tray as they were: same uid,
## in the order they were rolled. Nothing is spent.
func _return_socketed(u: Unit) -> void:
	var h: HeroState = u.hero
	var back: Array[Face] = []
	for f: Face in h.socketed:
		if f != null:
			back.append(f)
	h.socket_slot = -1
	h.socketed.clear()
	if back.is_empty():
		return
	for f: Face in back:
		var at: int = h.tray.size()
		for i: int in h.tray.size():
			if h.tray[i].uid > f.uid:
				at = i
				break
		h.tray.insert(at, f)
	while h.tray.size() > h.tray_size:
		var old: Face = h.tray.pop_front()
		h.faces_expired += 1
		battle._dice._note_face_left(u, old)
		battle._emit(battle.T.FACE_DISCARDED, u.id, -1, old.uid, &"overflow")
	battle._emit(battle.T.FACE_UNSOCKETED, u.id, -1, back.size())


func _fill_sockets(u: Unit, card: CardData, explicit: PackedInt32Array) -> Array[Face]:
	return _fill_socket_list(u, card.sockets, explicit, _reserve_for_hold(u, card), true)


## The oldest Tray face a Collateral hold will take. An optional socket must
## not spend it: with only that face, the hold would find an empty Tray.
func _reserve_for_hold(u: Unit, card: CardData) -> Face:
	if u.hero.tray.is_empty() or not _holds_collateral(card):
		return null
	return u.hero.tray[0]


func _holds_collateral(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.COLLATERAL:
			return true
	return false


## Collateral holds a face that is still in the target's Tray after this
## play's sockets are paid. The caster's own payment does not count.
func _collateral_has_face(u: Unit, card: CardData, fills: Array[Face], targets: Array[Unit]) -> bool:
	if not _holds_collateral(card):
		return true
	for t: Unit in targets:
		if t.hero == null:
			return false
		var left: int = 0
		for f: Face in t.hero.tray:
			if t == u and fills.has(f):
				continue
			left += 1
		if left < 1:
			return false
	return true


## Faces for `sockets`: the explicit uids, or auto-filled. `reserved` is never
## spent. With `rare_slot` the result has one more entry, the card's rare slot
## (explicit uid index sockets.size()), which takes a face with a rare symbol.
func _fill_socket_list(u: Unit, sockets: Array[SocketData], explicit: PackedInt32Array, reserved: Face, rare_slot: bool) -> Array[Face]:
	var slots: Array[SocketData] = sockets.duplicate()
	if rare_slot:
		slots.append(null)
	var out: Array[Face] = []
	out.resize(slots.size())
	var used: Array[Face] = []
	if reserved != null:
		used.append(reserved)
	if not explicit.is_empty():
		for i: int in slots.size():
			var uid: int = explicit[i] if i < explicit.size() else -1
			if uid < 0:
				continue
			var f: Face = u.hero.find_face(uid)
			if f != null and not used.has(f) and _face_fits(f, slots[i]):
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
	if rare_slot:
		order.append(sockets.size())
	for i: int in order:
		var s: SocketData = slots[i]
		var best: Face = null
		var best_rank: int = 0
		for f: Face in u.hero.tray:
			if used.has(f) or not _face_fits(f, s):
				continue
			var r: int = _face_rank(f, s)
			if best == null or r > best_rank:
				best = f
				best_rank = r
		if best != null:
			out[i] = best
			used.append(best)
	return out


## Rare symbols a play carries (core rules 5.5): from the rare slot, and from
## rare faces in sockets that read their common symbol. Each rare counts once
## per play, at the highest count one face carries.
func rares_of(fills: Array[Face]) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for f: Face in fills:
		if f == null:
			continue
		var r: StringName = f.rare()
		if r != &"":
			out[r] = maxi(out.get(r, 0), f.count(r))
	return out


func _card_targets(u: Unit, card: CardData, cmd: BattleCommand, ctx: Battle.PlayContext, blot: StatusInstance) -> Array[Unit]:
	var out: Array[Unit] = []
	var area: int = card.area + ctx.area_bonus
	var anchor: Unit = null
	# Cards whose units hit depend on the anchor find it here; other anchored
	# cards are checked by CardAnchors.check once their targets are known.
	if card.anchor_summon != &"" and (card.anchor_area or card.beside_summons > 0):
		anchor = _anchor_for(u, card, cmd, ctx)
		if anchor == null:
			ctx.error = "needs %s" % card.anchor_summon
			return out
		ctx.anchor_id = anchor.id
	if not card.sequence_damage.is_empty() and card.target == CardData.Target.UNIT:
		return _sequence_targets(u, card, cmd, ctx)
	if anchor != null and card.anchor_area and (card.target == CardData.Target.RADIUS or card.target == CardData.Target.ADJACENT):
		var rad_a: int = 1 if card.target == CardData.Target.ADJACENT else area
		for v: Unit in battle.units:
			if v != anchor and v.on_board() and HexCoord.distance_v(anchor.hex, v.hex) <= rad_a:
				out.append(v)
		ctx.hex = anchor.hex
		return out
	if anchor != null and card.beside_summons > 0:
		ctx.direction = posmod(cmd.direction, 6)
		return _beside_summons(u, card)
	match card.target:
		CardData.Target.SELF:
			ctx.direction = posmod(cmd.direction, 6)
			out.append(u)
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			var t: Unit = battle.unit(cmd.target_id)
			if t == null or not t.on_board():
				ctx.error = "no target"
				return out
			if card.target == CardData.Target.UNIT and t == u:
				ctx.error = "cannot target self"
				return out
			if card.target == CardData.Target.ALLY_OR_SELF and t.team != u.team:
				ctx.error = "not an ally"
				return out
			if card.target_monsters_only and t.team == u.team:
				ctx.error = "monsters only"
				return out
			if card.ally_summon != &"" and t.kind == Unit.Kind.SUMMON and (t.owner_id != u.id or t.summon == null or t.summon.id != card.ally_summon):
				ctx.error = "not your %s" % card.ally_summon
				return out
			if HexCoord.distance_v(u.hex, t.hex) > card.range_hexes + ctx.range_bonus:
				ctx.error = "out of range"
				return out
			if card.needs_intent_on_hero and WardToCoveredEffect.heroes_under_aim(battle, t).is_empty():
				ctx.error = "no intent on a hero"
				return out
			if card.needs_target_face and (t.hero == null or t.hero.tray.is_empty()):
				ctx.error = "no face"
				return out
			if card.straight_line and not on_straight_line(u.hex, t.hex):
				ctx.error = "not in line"
				return out
			var lunge: EffectData = battle._effects._effect_of(card, EffectData.Kind.STEP_TO_TARGET)
			if lunge != null and HexCoord.distance_v(u.hex, t.hex) > 1:
				var steps: int = lunge.amount
				if _first_main_kind(card) == EffectData.Kind.STEP_TO_TARGET and _in_enemy_telegraph([u.hex, t.hex]):
					steps += battle.rules.answer_main_bonus
				var reach: Dictionary[Vector2i, int] = battle.board.reachable(u, steps)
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
			if card.keeps_direction:
				ctx.direction = posmod(cmd.direction, 6)
			if card.area_around_target > 0:
				out = CardAnchors.around(battle, card, t)
			if card.second_monster:
				var second: Unit = second_monster(u, card, t, ctx.range_bonus)
				if second == null and not card.second_optional:
					ctx.error = "needs a second monster"
					return out
				if second != null:
					out.append(second)
		CardData.Target.LINE:
			var dir: int = posmod(cmd.direction, 6)
			if blot != null:
				dir = posmod(dir + blot.data.rotates_aimed_steps, 6)
			ctx.direction = dir
			ctx.hexes = battle.board.line(u.hex, dir, area)
			for h: Vector2i in ctx.hexes:
				var v: Unit = battle.board.unit_at(h)
				if v != null:
					out.append(v)
		CardData.Target.RADIUS, CardData.Target.ADJACENT:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else area
			for v: Unit in battle.units:
				if v != u and v.on_board() and HexCoord.distance_v(u.hex, v.hex) <= rad:
					out.append(v)
		CardData.Target.EMPTY_HEX:
			var h: Vector2i = cmd.target_hex
			if HexCoord.distance_v(u.hex, h) > card.range_hexes + ctx.range_bonus or battle.board.cell(h) != Board.Cell.STREET or battle.board.unit_at(h) != null:
				ctx.error = "hex not free"
				return out
			ctx.hex = h
			if card.summon != null and card.summon.span >= 2:
				var second: Vector2i = _second_hex(u, h, posmod(cmd.direction, 6))
				if second == h:
					ctx.error = "no room"
					return out
				ctx.hexes = [h, second]
		CardData.Target.TRIANGLE:
			var tri: Array[Vector2i] = triangle_at(u, card, cmd.target_hex, ctx.range_bonus)
			if tri.is_empty():
				ctx.error = "out of range"
				return out
			ctx.hex = tri[0]
			ctx.hexes = tri
			ctx.direction = HexCoord.direction_between(u.hex, cmd.target_hex)
			for h: Vector2i in tri:
				var tv: Unit = battle.board.unit_at(h)
				if tv != null and tv.on_board() and not out.has(tv):
					out.append(tv)
		CardData.Target.SUMMON_LINE:
			out = CardAnchors.line_play(battle, u, card, cmd.target_hex, ctx)
			if not ctx.error.is_empty():
				return out
		CardData.Target.HEX:
			var hx: Vector2i = cmd.target_hex
			if HexCoord.distance_v(u.hex, hx) > card.range_hexes + ctx.range_bonus or battle.board.cell(hx) == Board.Cell.NONE:
				ctx.error = "out of range"
				return out
			ctx.hex = hx
			if card.triangle:
				ctx.direction = posmod(cmd.direction, 6)
				ctx.hexes = triangle_hexes(hx, ctx.direction)
				if card.fuse_seconds <= 0.0:
					for h3: Vector2i in [hx] + ctx.hexes:
						var v3: Unit = battle.board.unit_at(h3)
						if v3 != null and v3.on_board() and not out.has(v3):
							out.append(v3)
			if card.fuse_seconds > 0.0 and card.fuse_area_radius > 0:
				# A Set Fuse on a hex marks the hexes around it too (Spore Bloom).
				for h2: Vector2i in battle.board.hexes():
					if h2 != hx and HexCoord.distance_v(h2, hx) <= card.fuse_area_radius:
						ctx.hexes.append(h2)
			var fl: EffectData = battle._effects._effect_of(card, EffectData.Kind.FLOOD)
			if fl != null and battle.board.flood_hexes(hx, 1).is_empty():
				ctx.error = "not beside the canal"
				return out
	if ctx.error.is_empty():
		ctx.error = CardAnchors.check(battle, u, card, cmd, ctx, out)
	if card.summon != null and not card.summon.cap_replaces_oldest:
		var alive: int = 0
		for v: Unit in battle.units:
			if v.alive and v.owner_id == u.id and v.summon == card.summon:
				alive += 1
		if alive >= card.summon.cap:
			ctx.error = "summon cap"
	return out

## The summon a card with `anchor_summon` uses: for UNIT and ALLY_OR_SELF
## cards the target, which must be one; otherwise the command's target if it
## is one, else the nearest (lowest id on a tie). Null when there is none in range.
func _anchor_for(u: Unit, card: CardData, cmd: BattleCommand, ctx: Battle.PlayContext) -> Unit:
	var reach: int = _anchor_reach(card) + ctx.range_bonus
	var picked: Unit = battle.unit(cmd.target_id) if cmd != null else null
	if _is_anchor(u, card, picked, reach):
		return picked
	if card.target == CardData.Target.UNIT or card.target == CardData.Target.ALLY_OR_SELF:
		return null
	return nearest_anchor(u, card, reach)


func nearest_anchor(u: Unit, card: CardData, reach: int) -> Unit:
	var best: Unit = null
	for v: Unit in battle._movement._own_summons(u, card.anchor_summon, reach):
		if best == null or HexCoord.distance_v(u.hex, v.hex) < HexCoord.distance_v(u.hex, best.hex):
			best = v
	return best


func _is_anchor(u: Unit, card: CardData, v: Unit, reach: int) -> bool:
	return v != null and v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id and v.summon != null and v.summon.id == card.anchor_summon and HexCoord.distance_v(u.hex, v.hex) <= reach


## Whether a card's anchor cost can be paid now. Cards with no anchor: true.
func anchor_ok(u: Unit, card: CardData) -> bool:
	if card.anchor_summon == &"" or card.target == CardData.Target.SUMMON_LINE or card.anchor_count > 0:
		return true
	return nearest_anchor(u, card, _anchor_reach(card)) != null


## `anchor_range`, where 0 means anywhere on the board.
static func _anchor_reach(card: CardData) -> int:
	return card.anchor_range if card.anchor_range > 0 else 1 << 20


## The anchor loses `anchor_hp_cost` HP (Grater); at 0 it is destroyed.
func _pay_anchor(u: Unit, card: CardData, ctx: Battle.PlayContext) -> void:
	if card.anchor_hp_cost <= 0 or ctx.anchor_id < 0:
		return
	var a: Unit = battle.unit(ctx.anchor_id)
	if a == null or not a.alive:
		return
	var lost: int = mini(card.anchor_hp_cost, a.hp)
	a.hp -= lost
	battle._emit(battle.T.DAMAGE, u.id, a.id, lost, &"shaved")
	if a.hp <= 0:
		battle._damage._kill(a, u.id)


## Plain Hunt: the picked monsters in order, distinct and in range. With
## fewer picks than numbers, the nearest other monsters in range go ahead of
## the picks (so one pick takes the biggest hit).
func _sequence_targets(u: Unit, card: CardData, cmd: BattleCommand, ctx: Battle.PlayContext) -> Array[Unit]:
	var reach: int = card.range_hexes + ctx.range_bonus
	var n: int = card.sequence_damage.size()
	var picks: Array[Unit] = []
	var ids: PackedInt32Array = cmd.target_ids.duplicate()
	if ids.is_empty() and cmd.target_id >= 0:
		ids.append(cmd.target_id)
	for id: int in ids:
		var t: Unit = battle.unit(id)
		if t == null or not t.on_board() or t.team == u.team or picks.has(t):
			ctx.error = "no target"
			return []
		if HexCoord.distance_v(u.hex, t.hex) > reach:
			ctx.error = "out of range"
			return []
		picks.append(t)
	if picks.is_empty() or picks.size() > n:
		ctx.error = "no target"
		return []
	var others: Array[Unit] = []
	for m: Unit in battle.monsters():
		if not picks.has(m) and m.on_board() and HexCoord.distance_v(u.hex, m.hex) <= reach:
			others.append(m)
	others.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: int = HexCoord.distance_v(u.hex, a.hex)
		var db: int = HexCoord.distance_v(u.hex, b.hex)
		return a.id < b.id if da == db else da < db)
	var out: Array[Unit] = []
	for m: Unit in others.slice(0, n - picks.size()):
		out.append(m)
	out.append_array(picks)
	ctx.hex = picks[picks.size() - 1].hex
	return out


## Steam Bleat: up to `beside_summons` monsters adjacent to the player's
## anchor summons, nearest the player first (lowest id on a tie).
func _beside_summons(u: Unit, card: CardData) -> Array[Unit]:
	var found: Array[Unit] = []
	for v: Unit in battle._movement._own_summons(u, card.anchor_summon, 1 << 20):
		for i: int in 6:
			var m: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if m != null and m.team != u.team and m.on_board() and not found.has(m):
				found.append(m)
	found.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: int = HexCoord.distance_v(u.hex, a.hex)
		var db: int = HexCoord.distance_v(u.hex, b.hex)
		return a.id < b.id if da == db else da < db)
	return found.slice(0, card.beside_summons)


## The two hexes that make 3 touching hexes with `hx`: its neighbours in
## direction `dir` and the next direction clockwise (Ink Cloud, Hands from Below).
func triangle_hexes(hx: Vector2i, dir: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: int in 2:
		var h: Vector2i = hx + HexCoord.DIRECTIONS[posmod(dir + k, 6)]
		if battle.board.cell(h) != Board.Cell.NONE:
			out.append(h)
	return out


## True when `to` lies on one of the six straight hex lines from `from`.
static func on_straight_line(from: Vector2i, to: Vector2i) -> bool:
	if from == to:
		return false
	var d: Vector2i = to - from
	var n: int = HexCoord.distance_v(from, to)
	for k: int in 6:
		if HexCoord.DIRECTIONS[k] * n == d:
			return true
	return false


## Rennet's three touching hexes as played: the picked `hex` and the two
## behind it, seen from the caster.
func triangle_at(u: Unit, card: CardData, hex: Vector2i, range_bonus: int = 0) -> Array[Vector2i]:
	return triangle(u, card, hex, HexCoord.direction_between(u.hex, hex), range_bonus)


## Three touching hexes: `hex` (within range) and the hexes beside it in
## direction `dir` and the next direction clockwise. Empty when `hex` is out
## of range or any of the three is off the map or a wall.
func triangle(u: Unit, card: CardData, hex: Vector2i, dir: int, range_bonus: int = 0) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if HexCoord.distance_v(u.hex, hex) > card.range_hexes + range_bonus:
		return out
	var d: int = posmod(dir, 6)
	for h: Vector2i in [hex, hex + HexCoord.DIRECTIONS[d], hex + HexCoord.DIRECTIONS[(d + 1) % 6]]:
		if battle.board.cell(h) == Board.Cell.NONE or battle.board.is_solid(h):
			return [] as Array[Vector2i]
		out.append(h)
	return out


## Binding Contract's second target: the monster nearest `first` within
## the card's range of the player (lowest id on a tie), or null.
func second_monster(u: Unit, card: CardData, first: Unit, range_bonus: int = 0) -> Unit:
	var best: Unit = null
	var best_d: int = 1000000
	for m: Unit in battle.monsters():
		if m == first or HexCoord.distance_v(u.hex, m.hex) > card.range_hexes + range_bonus:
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
			if battle.board.cell(c) != Board.Cell.STREET or battle.board.unit_at(c) != null:
				continue
			if pass_i == 0 and HexCoord.distance_v(u.hex, c) != 1:
				continue
			return c
	return first


## Answer (core rules 5.3): one bonus on the card's first main number when
## the play hits, moves or shields a hex inside a live enemy telegraph.
func _note_answer(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> void:
	if battle.rules.answer_main_bonus <= 0:
		return
	var kind: int = _first_main_kind(card)
	if kind < 0:
		return
	var all_hexes: Array[Vector2i] = _answer_hexes(u, card, ctx, targets)
	var touched: Array[Vector2i] = _first_telegraph_hex(all_hexes)
	if touched.is_empty():
		return
	var covered: Dictionary[Vector2i, bool] = _hostile_telegraph_hexes()
	ctx.answer_hexes.clear()
	for h: Vector2i in all_hexes:
		if covered.has(h) and not ctx.answer_hexes.has(h):
			ctx.answer_hexes.append(h)
	ctx.answer_bonus = battle.rules.answer_main_bonus
	ctx.answer_kind = kind
	ctx.answer_hex = touched[0]


func _first_main_kind(card: CardData) -> int:
	for e: EffectData in card.effects:
		if _is_main_kind(e.kind):
			return e.kind
	return -1


func _is_main_kind(kind: EffectData.Kind) -> bool:
	return kind == EffectData.Kind.DAMAGE or kind == EffectData.Kind.DAMAGE_FROM_GAUGE or kind == EffectData.Kind.PUSH or kind == EffectData.Kind.PULL or kind == EffectData.Kind.WARD or kind == EffectData.Kind.RIND or kind == EffectData.Kind.STEP_TO_TARGET


func _answer_hexes(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> Array[Vector2i]:
	var hexes: Array[Vector2i] = []
	var effects: Array[EffectData] = []
	effects.append_array(card.effects)
	effects.append_array(ctx.extra)
	effects.append_array(ctx.self_extra)
	for e: EffectData in effects:
		if e.kind == EffectData.Kind.STEP_TO_TARGET:
			hexes.append(u.hex)
			if ctx.lunge:
				hexes.append(ctx.lunge_to)
			for t: Unit in targets:
				if t.on_board():
					hexes.append(t.hex)
			continue
		if not _is_main_kind(e.kind) or e.kind == EffectData.Kind.STEP_TO_TARGET:
			continue
		if e.on_self:
			hexes.append(u.hex)
			continue
		for t: Unit in targets:
			if not t.on_board():
				continue
			if e.monsters_only and t.team == u.team:
				continue
			if e.allies_only and t.team != u.team:
				continue
			hexes.append(t.hex)
	return hexes


func _in_enemy_telegraph(hexes: Array[Vector2i]) -> bool:
	return not _first_telegraph_hex(hexes).is_empty()


## The first hex in `hexes` that a live enemy telegraph covers, in that order.
## Empty when the bonus is off or nothing overlaps. One hex, however many
## telegraphs cover it.
func _first_telegraph_hex(hexes: Array[Vector2i]) -> Array[Vector2i]:
	if hexes.is_empty() or battle.rules.answer_main_bonus <= 0:
		return []
	var seen: Dictionary[Vector2i, bool] = {}
	for h: Vector2i in hexes:
		if seen.has(h):
			continue
		seen[h] = true
		for it: Intent in battle.intents:
			if not battle.hostile(it):
				continue
			if battle.intent_hexes(it).has(h):
				return [h]
	return []


## True when playing `card` could hit, move or shield a hex inside a live
## enemy telegraph. Reads the board only: no events, no RNG, no movement.
## Cooldown does not matter; a locked card still glows.
func answer_eligible(u: Unit, card: CardData) -> bool:
	if u == null or u.hero == null or card == null or not u.on_board():
		return false
	if battle.rules.answer_main_bonus <= 0 or _first_main_kind(card) < 0:
		return false
	var covered: Dictionary[Vector2i, bool] = _hostile_telegraph_hexes()
	if covered.is_empty():
		return false
	return _could_touch(u, card, covered)


func _hostile_telegraph_hexes() -> Dictionary[Vector2i, bool]:
	var covered: Dictionary[Vector2i, bool] = {}
	for it: Intent in battle.intents:
		if not battle.hostile(it):
			continue
		for h: Vector2i in battle.intent_hexes(it):
			covered[h] = true
	return covered


func _could_touch(u: Unit, card: CardData, covered: Dictionary[Vector2i, bool]) -> bool:
	for e: EffectData in card.effects:
		if not _is_main_kind(e.kind):
			continue
		if e.on_self or e.kind == EffectData.Kind.STEP_TO_TARGET or card.target == CardData.Target.SELF:
			if covered.has(u.hex):
				return true
		if e.on_self:
			continue
		if e.kind == EffectData.Kind.STEP_TO_TARGET or card.target == CardData.Target.UNIT or card.target == CardData.Target.ALLY_OR_SELF:
			for t: Unit in battle.units:
				if _unit_in_card_range(u, card, t) and _effect_reaches(e, u, t) and covered.has(t.hex):
					return true
			continue
		if card.target == CardData.Target.LINE:
			for d: int in 6:
				for h: Vector2i in battle.board.line(u.hex, d, card.area):
					var v: Unit = battle.board.unit_at(h)
					if v != null and _effect_reaches(e, u, v) and covered.has(v.hex):
						return true
			continue
		if card.target == CardData.Target.RADIUS or card.target == CardData.Target.ADJACENT:
			var rad: int = 1 if card.target == CardData.Target.ADJACENT else card.area
			for t: Unit in battle.units:
				if t != u and t.on_board() and HexCoord.distance_v(u.hex, t.hex) <= rad and _effect_reaches(e, u, t) and covered.has(t.hex):
					return true
	return false


func _unit_in_card_range(u: Unit, card: CardData, t: Unit) -> bool:
	if t == null or t == u or not t.on_board():
		return false
	if card.target == CardData.Target.ALLY_OR_SELF and t.team != u.team:
		return false
	if card.target == CardData.Target.UNIT and t == u:
		return false
	return HexCoord.distance_v(u.hex, t.hex) <= card.range_hexes


func _effect_reaches(e: EffectData, u: Unit, t: Unit) -> bool:
	if e.monsters_only and t.team == u.team:
		return false
	if e.allies_only and t.team != u.team:
		return false
	return true
