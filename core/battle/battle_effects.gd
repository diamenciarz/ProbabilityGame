class_name BattleEffects
extends RefCounted
## Elements, statuses, sockets, card effects and Rites.
## Battle owns the fight state. This reads and changes it through `battle`.

const AUTO_CARD: StringName = Battle.AUTO_CARD

var battle: Battle
## Heroes whose taunt (StatusData.taunt_radius) holds this Bell: id -> radius.
var taunts: Dictionary[int, int] = {}
## Statuses a Bell puts on monsters beside a unit, applied once every status has ticked.
var _bell_pressed: Array = []

func _init(p_battle: Battle) -> void:
	battle = p_battle

# --- Cards ------------------------------------------------------------------

## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).

## What a filled socket adds to the play (core rules 5.5). Pure: a Ward socket's Ward is
## gained when the play commits (_gain_socket_ward).
func _apply_socket(u: Unit, s: SocketData, f: Face, ctx: Battle.PlayContext) -> void:
	var steps: int = s.steps(f)
	ctx.damage_bonus += s.damage_per_force * f.force()
	if s.waives_drawbacks:
		ctx.waive_drawbacks = true
	if s.grants_step and f.has(Face.MOTION):
		ctx.steps += 1
		if s.launch_after_step:
			ctx.launch_after_step = true
	if s.kind == SocketData.Kind.SPRING or s.kind == SocketData.Kind.ANY:
		if s.bonus_bells <= 0:
			ctx.spring_seconds += s.spring_seconds * float(f.count(Face.SPRING))
	ctx.push_bonus += s.bonus_push * steps
	ctx.area_bonus += s.bonus_area * steps
	ctx.range_bonus += s.bonus_range * steps
	ctx.shared_bonus += s.bonus_shared_damage * steps
	if s.spare_allies:
		ctx.spare_allies = true
	ctx.bells_bonus += s.bonus_bells * steps
	ctx.summon_hp_bonus += s.bonus_summon_hp * steps
	ctx.tosses += s.bonus_tosses * steps
	ctx.bump_stacks += s.bonus_bump_stacks * steps
	ctx.muzzle_bonus += s.bonus_muzzle * steps
	ctx.rotation_up_to = maxi(ctx.rotation_up_to, s.rotation_up_to)
	if s.rite_status_override != null:
		ctx.rite_status = s.rite_status_override
	ctx.nibble_stacks = maxi(ctx.nibble_stacks, s.summon_nibble_stacks)
	if s.summon_death_burst > 0:
		ctx.death_burst = maxi(ctx.death_burst, s.summon_death_burst)
		ctx.death_status = s.summon_death_status
	for _n: int in (maxi(steps, 1) if s.effects_per_count else 1):
		for e: EffectData in s.effects:
			if e.on_self:
				ctx.self_extra.append(e)
			else:
				ctx.extra.append(e)


## WARD and ANY sockets: Ward per Ward on the face.
func _gain_socket_ward(u: Unit, sockets: Array[SocketData], fills: Array[Face]) -> void:
	for i: int in sockets.size():
		var s: SocketData = sockets[i]
		if i >= fills.size() or fills[i] == null:
			continue
		if s.kind != SocketData.Kind.WARD and s.kind != SocketData.Kind.ANY:
			continue
		var per: int = s.ward_per_ward if s.ward_per_ward >= 0 else battle.rules.socket_ward
		var n: int = per * fills[i].count(Face.WARD)
		if n > 0:
			battle._damage._gain_ward(u, n)

func _effect_of(card: CardData, kind: EffectData.Kind) -> EffectData:
	for e: EffectData in card.effects:
		if e.kind == kind:
			return e
	return null

## Damage the card's own damage effects deal `target`, or -1 if they do not hit it. Pure.
func _card_damage(u: Unit, card: CardData, ctx: Battle.PlayContext, target: Unit) -> int:
	var dmg: int = 0
	var has_damage: bool = false
	for e: EffectData in card.effects:
		if e.on_self or (e.monsters_only and target.team == u.team) or (e.allies_only and target.team != u.team):
			continue
		if e.on_beat_only and not on_beat():
			continue
		if not _effect_reaches_unit(e, target, ctx):
			continue
		if e.kind == EffectData.Kind.DAMAGE:
			var base: int = ctx.sink_pay if ctx != null and ctx.sink_pay >= 0 else e.amount
			if not card.sequence_damage.is_empty() and ctx != null and ctx.seq_index >= 0:
				base = card.sequence_damage[mini(ctx.seq_index, card.sequence_damage.size() - 1)]
			dmg += base + _bright_bonus(u, e) + _condition_bonus(u, e, ctx)
			has_damage = true
		elif e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE:
			dmg += u.hero.gauge
			has_damage = true
	if not has_damage:
		return -1
	if ctx.spare_allies and target.team == u.team and target != u:
		return -1
	if not ctx.seq_last:
		# A sequenced card's earlier hits take its listed number only.
		return dmg
	dmg += ctx.main_bonus(EffectData.Kind.DAMAGE) + ctx.main_bonus(EffectData.Kind.DAMAGE_FROM_GAUGE)
	dmg += ctx.damage_bonus + u.status_sum(&"damage_dealt_bonus")
	var gd: GaugeData = u.hero.class_data.gauge
	if card.group == CardData.Group.ARTS and gd != null and gd.arts_damage_per > 0:
		dmg += u.hero.gauge / gd.arts_damage_per
	return dmg

func _apply_card_to(u: Unit, card: CardData, ctx: Battle.PlayContext, target: Unit) -> void:
	if battle.parries(u, target):
		# Riposte (core rules 6.5): no damage, no status; pushes and pulls still land.
		battle._damage._parry(u, target, card.id)
		for e: EffectData in card.effects + ctx.extra:
			if (e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL) and not e.on_self and not e.allies_only and target.on_board():
				battle._effects._apply_effect(e, u, target, ctx)
		return
	_toss_for(u, card, ctx, target)
	var dmg: int = battle._effects._card_damage(u, card, ctx, target)
	if dmg >= 0:
		var bonus_raw: int = u.status_sum(&"damage_dealt_bonus")
		var bonuses: Array[Battle.Share] = []
		if bonus_raw > 0 and dmg > 0:
			var weights: Array[StatusInstance] = []
			for inst: StatusInstance in u.statuses.values():
				if inst.data.damage_dealt_bonus > 0:
					weights.append(inst)
			var left: int = bonus_raw
			for i: int in weights.size():
				var part: int = left
				if i < weights.size() - 1:
					part = bonus_raw * weights[i].data.damage_dealt_bonus / bonus_raw
					left -= part
				if part > 0:
					bonuses.append(Battle.Share.new(weights[i].source_id, weights[i].source_card, part))
		battle._deal_damage(u, target, dmg, u.id, true, card.id, true, Battle.AUTO_CARD, [], bonuses)
		if target.on_board() and target.team != u.team:
			for inst: StatusInstance in u.statuses.values():
				if inst.data.hits_apply_status != &"":
					battle._apply_status(target, battle.rules.status(inst.data.hits_apply_status), inst.data.hits_apply_stacks, u, -1, inst.source_card)
	if not target.on_board() or not ctx.seq_last:
		return
	for e: EffectData in ctx.extra:
		if target.on_board() and not (e.monsters_only and target.team == u.team) and not (e.allies_only and target.team != u.team):
			battle._effects._apply_effect(e, u, target, ctx)
	for e: EffectData in card.effects:
		if e.on_self or e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE or e.kind == EffectData.Kind.STEP_TO_TARGET:
			continue
		if (e.monsters_only and target.team == u.team) or (e.allies_only and target.team != u.team):
			continue
		# A socket that spares allies spares them the shove too.
		if ctx.spare_allies and target.team == u.team and target != u and (e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL):
			continue
		if target.on_board():
			battle._effects._apply_effect(e, u, target, ctx)

func _start_rite(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit], placed: Unit = null) -> void:
	var h: HeroState = u.hero
	var status: StatusData = ctx.rite_status if ctx.rite_status != null else card.rite_status
	# Replaying a running Rite refreshes it; a third Rite ends the oldest.
	for i: int in range(h.rites.size() - 1, -1, -1):
		if h.rites[i].card_id == card.id:
			battle._effects._end_rite(u, h.rites[i])
			h.rites.remove_at(i)
	while h.rites.size() >= battle.rules.max_rites_running:
		battle._effects._end_rite(u, h.rites[0])
		h.rites.remove_at(0)
	var rec: HeroState.RiteRecord = HeroState.RiteRecord.new()
	rec.card_id = card.id
	rec.status_id = status.id if status != null else &""
	if status != null:
		if targets.is_empty():
			targets = [u]  # a Rite aimed at a hex (High Water) runs on its player
		for t: Unit in targets:
			battle._apply_status(t, status, 1, u, card.duration_bells + ctx.bells_bonus)
			rec.target_ids.append(t.id)
			if t.statuses.has(status.id):
				t.statuses[status.id].power = ctx.damage_bonus
		if status.shares_damage and targets.size() == 2:
			for k: int in 2:
				var inst: StatusInstance = targets[k].statuses.get(status.id, null)
				if inst != null:
					inst.partner_id = targets[1 - k].id
					inst.share_bonus = ctx.shared_bonus
	if placed != null:
		# A Rite that places an object lasts as long as the object.
		placed.bells_left = card.duration_bells + ctx.bells_bonus
		rec.summon_ids.append(placed.id)
	h.rites.append(rec)
	battle._emit(battle.T.RITE_STARTED, u.id, -1, card.duration_bells + ctx.bells_bonus, card.id)

func _end_rite(u: Unit, rec: HeroState.RiteRecord) -> void:
	for id: int in rec.target_ids:
		var t: Unit = battle.unit(id)
		if t != null and t.has_status(rec.status_id):
			battle._effects._remove_status(t, rec.status_id)
	for id: int in rec.summon_ids:
		var v: Unit = battle.unit(id)
		if v != null and v.alive:
			v.alive = false
			battle.board.remove(v)
			battle._emit(battle.T.SUMMON_EXPIRED, v.owner_id, v.id, 0, v.name)
	battle._emit(battle.T.RITE_ENDED, u.id, -1, 0, rec.card_id)

## Each Bell: objects such as Simmer's cauldron heal and feed adjacent allies.
func _summons_tend() -> void:
	for v: Unit in battle.units.duplicate():
		if v.kind != Unit.Kind.SUMMON or not v.alive or v.summon == null:
			continue
		var s: SummonData = v.summon
		var owner: Unit = battle.unit(v.owner_id)
		if s.melts_butter_adjacent:
			var near: Array[Vector2i] = []
			for i: int in 6:
				near.append(v.hex + HexCoord.DIRECTIONS[i])
			battle._movement._melt_butter(near)
		if s.bell_butter_adjacent and owner != null:
			battle._effects._churn_butter(v, owner)
		if v.bell_damage > 0:
			_thump(v, owner)
		if s.bell_heal_adjacent_allies <= 0 and s.bell_faces_adjacent_heroes <= 0:
			continue
		for i: int in 6:
			var a: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if a == null or a.team != v.team or not a.active():
				continue
			if s.bell_heal_adjacent_allies > 0:
				battle._damage._heal(a, s.bell_heal_adjacent_allies, owner, v.summon_card)
			if a.hero != null:
				for k: int in s.bell_faces_adjacent_heroes:
					battle._dice._add_face(a, Face.of(Face.WARD, 1))

## Butter Churn: every empty hex beside the object is buttered with its
## owner's butter (it counts towards the owner's butter cap, core rules 8.1).
func _churn_butter(v: Unit, owner: Unit) -> void:
	var hexes: Array[Vector2i] = []
	for i: int in 6:
		var h: Vector2i = v.hex + HexCoord.DIRECTIONS[i]
		if battle.board.cell(h) == Board.Cell.NONE or battle.board.unit_at(h) != null:
			continue
		hexes.append(h)
	if hexes.is_empty():
		return
	var prev_card: StringName = battle._card_in_play
	var prev_hero: HeroState = battle._card_hero
	battle._card_in_play = v.summon_card
	battle._card_hero = owner.hero
	battle.lay_butter(owner, hexes)
	battle._card_in_play = prev_card
	battle._card_hero = prev_hero


## Butter Churn's dasher: the adjacent monster with the least HP (lowest id
## on a tie) takes the object's bell damage.
func _thump(v: Unit, owner: Unit) -> void:
	var best: Unit = null
	for i: int in 6:
		var m: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
		if m == null or m.team == v.team or not m.on_board():
			continue
		if best == null or m.hp < best.hp or (m.hp == best.hp and m.id < best.id):
			best = m
	if best != null:
		battle._deal_damage(v, best, v.bell_damage, owner.id if owner != null else -1, false, v.summon.id, true, v.summon_card)


## Lamps act after statuses tick, so what they apply lasts until the next Bell.
func _lamps_tend() -> void:
	for v: Unit in battle.units.duplicate():
		if v.kind == Unit.Kind.SUMMON and v.alive and v.summon != null and v.summon.bell_status_monsters != &"":
			battle._effects._lamp_tend(v, battle.unit(v.owner_id))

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
	for m: Unit in battle.monsters():
		if HexCoord.distance_v(m.hex, v.hex) > radius:
			continue
		# The lamp's status is the lamp card's; a Rite's extra is the Rite card's.
		battle._apply_status(m, battle.rules.status(s.bell_status_monsters), 1, owner, -1, v.summon_card)
		for x: StatusInstance in extras:
			if m.on_board():
				battle._apply_status(m, battle.rules.status(x.data.summon_extra_status), x.data.summon_extra_stacks, owner, -1, x.source_card)

# --- Elements and statuses --------------------------------------------------

func _apply_element(source: Unit, target: Unit, element_id: StringName, stacks: int) -> void:
	if not target.on_board():
		return
	var el: ElementData = battle.rules.element(element_id)
	if el == null:
		return
	if el.melts_butter and battle.board.butter.has(target.hex):
		battle._movement._melt_butter([target.hex])
	var ally: bool = source != null and source.team == target.team
	if ally and (el.ally_heal > 0 or el.ally_rind > 0):
		if el.ally_heal > 0:
			battle._damage._heal(target, el.ally_heal, source)
		if el.ally_rind > 0:
			battle._damage._gain_rind(target, el.ally_rind)
		return
	if ally and battle.no_harmful_ally_status and el.status != null and el.status.harmful:
		return
	if el.status != null:
		battle._apply_status(target, el.status, stacks, source)

## Applies a status. `card` is the card credited for damage it causes
## later (AUTO_CARD works it out from the context).
func _apply_status(target: Unit, data: StatusData, stacks: int, source: Unit, bells: int = -1, card: StringName = AUTO_CARD) -> void:
	if data == null or not target.on_board():
		return
	if source != null and source != target and source.team == target.team and battle.no_harmful_ally_status and data.harmful:
		return
	var sid: int = source.id if source != null else -1
	var scard: StringName = battle._damage._resolve_card(sid, source, card)
	if data.delays_intents_bells > 0:
		var interrupted: bool = false
		for live: Intent in battle.live_intents_of(target):
			if live.data != null and live.data.interruptible:
				interrupted = true
		if interrupted:
			battle._night5.interrupt(target, sid)
			battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
			return
		for it: Intent in battle.live_intents_of(target):
			if not it.lulled or (it.lulled_tick == battle.tick and it.lulled_by == sid):
				it.lulled = true
				it.lulled_tick = battle.tick
				it.lulled_by = sid
				it.due_bell += data.delays_intents_bells
				battle._emit(battle.T.TELEGRAPH_DELAYED, sid, target.id, it.uid, data.id)
		battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
		return
	if data.rotates_aimed_steps != 0 and not target.is_hero():
		battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
		battle._intents._rotate_intents(target, data.rotates_aimed_steps, source, 0, scard)
		return
	if data.instant:
		battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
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
	if data.max_bells > 0:
		inst.bells_left = mini(inst.bells_left, data.max_bells)
	battle._status_order += 1
	inst.order = battle._status_order
	inst.source_id = sid
	inst.source_card = scard
	inst.partner_id = -1
	# At the cap, a new application still replaces the oldest stacks.
	inst.add_stacks(sid, scard, maxi(inst.stacks - before, mini(maxi(stacks, 1), inst.stacks)))
	battle._emit(battle.T.STATUS_APPLIED, sid, target.id, inst.stacks, data.id)
	if data.vent_at_stacks > 0 and inst.stacks >= data.vent_at_stacks:
		battle._vent(target, data.vent_push, &"", sid, scard, inst.stack_sources())

func _remove_status(u: Unit, id: StringName) -> void:
	if u.statuses.erase(id):
		battle._emit(battle.T.STATUS_REMOVED, -1, u.id, 0, id)

## Vents Pressure. `card` (AUTO_CARD = the card being played) is credited
## for the vent damage and everything its pushes cause.
##
## A vent from built-up stacks passes `sources` (StatusInstance.stack_sources):
## its damage is split between them by stacks, and `credit` and `card` (the
## last stack's) take the pushes. A forced vent (a card) gives half its
## damage to the cards that added the stacks, by stacks.
func _vent(u: Unit, push: int, pushed_status: StringName, credit: int, card: StringName = AUTO_CARD, sources: Array[Array] = []) -> void:
	if battle._vent_status == null:
		return
	var prev: StringName = battle._card_override
	if card != AUTO_CARD:
		battle._card_override = card
	var split: Array[Battle.Share] = []
	if not sources.is_empty():
		split = battle._effects._split_by_stacks(battle._vent_status.vent_damage, sources, credit, card)
	else:
		# A forced vent (a card): half goes to the cards that added the Pressure.
		var stacked: Array[Array] = []
		if u.statuses.has(battle._vent_status.id):
			stacked = u.statuses[battle._vent_status.id].stack_sources()
		var vcard: StringName = battle._damage._resolve_card(credit, battle.unit(credit), card)
		split = battle._effects._split_by_stacks(battle._vent_status.vent_damage / 2, stacked, credit, vcard)
	battle._emit(battle.T.VENT, credit, u.id, battle._vent_status.vent_damage)
	battle._effects._remove_status(u, battle._vent_status.id)
	var center: Vector2i = u.hex
	var heat: Array[Vector2i] = [center]
	for i: int in 6:
		heat.append(center + HexCoord.DIRECTIONS[i])
	battle._movement._melt_butter(heat)
	var around: Array[Unit] = []
	var dirs: Array[int] = []
	for i: int in 6:
		var v: Unit = battle.board.unit_at(center + HexCoord.DIRECTIONS[i])
		if v != null:
			around.append(v)
			dirs.append(i)
	battle._deal_damage(null, u, battle._vent_status.vent_damage, credit, false, &"vent", true, AUTO_CARD, split)
	for k: int in around.size():
		battle._push(around[k], dirs[k], push, credit)
		if pushed_status != &"" and around[k].on_board():
			battle._apply_status(around[k], battle.rules.status(pushed_status), 1, battle.unit(credit))
	battle._card_override = prev

## Shares of `amount` for every stack source other than (`credit`, `card`),
## in proportion to their stacks (largest remainders, then order). The rest
## stays with the caller's own credit.
func _split_by_stacks(amount: int, sources: Array[Array], credit: int, card: StringName) -> Array[Battle.Share]:
	var out: Array[Battle.Share] = []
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
			out.append(Battle.Share.new(int(row[0]), StringName(row[1]), parts[i]))
	return out

## True on a Bell tick, and for `beat_seconds` after the previous Bell.
func on_beat() -> bool:
	if battle.tick == battle.next_bell_tick:
		return true
	return battle.tick - battle.last_bell_tick <= battle.rules.seconds_to_ticks(battle.rules.beat_seconds)


## Extra damage from bright faces in the caster's Tray. 0 when the effect has none.
func _bright_bonus(u: Unit, e: EffectData) -> int:
	if e.per_bright_damage <= 0 or u == null or u.hero == null:
		return 0
	var n: int = 0
	for f: Face in u.hero.tray:
		if f.is_bright(battle.rules.bright_count_min):
			n += 1
	if e.max_bright > 0:
		n = mini(n, e.max_bright)
	return n * e.per_bright_damage


## Extra damage a DAMAGE effect gains from a condition: a class die waiting
## on a Blank (Write Off) or heads on the play's coin toss (Call the Coin).
func _condition_bonus(u: Unit, e: EffectData, ctx: Battle.PlayContext) -> int:
	var n: int = 0
	if e.bonus_if_blank_waiting > 0 and blank_waiting(u):
		n += e.bonus_if_blank_waiting
	if e.heads_bonus > 0 and ctx != null and ctx.coin == 1:
		n += e.heads_bonus
	return n


## True while one of `u`'s class dice waits on a Blank (dice rules 4.1).
func blank_waiting(u: Unit) -> bool:
	if u == null or u.hero == null or not u.hero.groups.has(ClassData.CLASS_DICE_GROUP):
		return false
	return not u.hero.group(ClassData.CLASS_DICE_GROUP).waiting.is_empty()


## A card whose damage depends on a coin toss tosses once, as it first hits.
func _toss_for(u: Unit, card: CardData, ctx: Battle.PlayContext, target: Unit) -> void:
	if ctx == null or ctx.coin >= 0:
		return
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.DAMAGE and e.heads_bonus > 0:
			ctx.coin = 1 if CoinToss.toss(battle, u, target, ctx.tosses) else 0
			return


## Whether apply would run `e` (the chosen option).
func _effect_applies(e: EffectData, ctx: Battle.PlayContext) -> bool:
	if e.on_beat_only and not on_beat():
		return false
	if e.option >= 0 and (ctx == null or ctx.option != e.option):
		return false
	return true


func _apply_effect(e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if not battle._effects._effect_applies(e, ctx):
		return
	if not _effect_reaches_unit(e, target, ctx):
		return
	EffectRegistry.apply(battle, e, source, target, ctx)

## Unit-kind and Fuse-centre gates (EffectData heroes_only, summons_only,
## centre_only, ring_only).
func _effect_reaches_unit(e: EffectData, target: Unit, ctx: Battle.PlayContext) -> bool:
	if target == null:
		return true
	if e.heroes_only and not target.is_hero():
		return false
	if e.summons_only and target.kind != Unit.Kind.SUMMON:
		return false
	var centre: int = ctx.centre_id if ctx != null else -1
	if e.centre_only and target.id != centre:
		return false
	if e.ring_only and target.id == centre:
		return false
	return true


func credit_of(u: Unit) -> int:
	return u.id if u != null else -1

## Damage to the lowest-HP monster within range of the source.
func _collect_debt(source: Unit, amount: int, reach: int) -> void:
	var best: Unit = null
	for m: Unit in battle.monsters():
		if HexCoord.distance_v(source.hex, m.hex) <= reach and (best == null or m.hp < best.hp):
			best = m
	if best != null:
		battle._deal_damage(source, best, amount, source.id, false, &"effect")

# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.

func _tick_statuses() -> void:
	taunts.clear()
	for u: Unit in battle.units:
		if not u.on_board():
			continue
		var blooms: Array[StatusInstance] = []
		var by_canal: bool = _by_canal(u)
		for heal_inst: StatusInstance in u.statuses.values():
			var heal: int = heal_inst.data.heal_per_bell
			if heal > 0 and by_canal:
				heal += heal_inst.data.canal_heal_bonus
			if heal > 0:
				battle._damage._heal(u, heal, u, heal_inst.source_card)
		for bell_inst: StatusInstance in u.statuses.values().duplicate():
			_status_bell(u, bell_inst)
		for id: StringName in u.statuses.keys():
			if not u.statuses.has(id):
				continue
			var inst: StatusInstance = u.statuses[id]
			var frozen: bool = false
			for other: StatusInstance in u.statuses.values():
				if other.data.freezes_status == id:
					frozen = true
			if not frozen:
				var grow: int = inst.data.growth_per_bell * (2 if battle._intents.loud_bell else 1)
				inst.stacks = mini(inst.stacks - inst.data.decay_per_bell + grow, maxi(inst.data.max_stacks, 1))
				inst.sync_stacks()
			if inst.bells_left > 0:
				inst.bells_left -= 1
				if inst.bells_left == 0:
					battle._effects._remove_status(u, id)
					if inst.data.bursts_on_end:
						blooms.append(inst)
					continue
			if inst.stacks <= 0:
				battle._effects._remove_status(u, id)
		# Blooms burst after Proving has grown this Bell.
		for inst: StatusInstance in blooms:
			_bloom(u, inst)
		for id: StringName in u.statuses.keys():
			var link: StringName = u.statuses[id].data.ends_with
			if link != &"" and not u.statuses.has(link):
				battle._effects._remove_status(u, id)
		if battle.board.terrain.has(u.hex):
			battle._movement._terrain_enter(u, false)
	# Bellwether's Pressure lands after every status has decayed, so it lasts
	# until the next Bell whichever unit was ticked first.
	var pending: Array = _bell_pressed
	_bell_pressed = []
	for p: Array in pending:
		var m: Unit = p[0]
		if m.on_board():
			battle._apply_status(m, p[1], 1, p[2], -1, p[3])
	battle._intents.loud_bell = false


## What a status does at each Bell it runs, its last Bell included
## (Pungent Rind, Count the Changes, Bellwether).
func _status_bell(u: Unit, inst: StatusInstance) -> void:
	var d: StatusData = inst.data
	if d.taunt_radius > 0 and u.active():
		taunts[u.id] = d.taunt_radius
	if d.bell_hasten_tenths > 0 and u.active():
		for h: Unit in battle.heroes():
			if h.active() and HexCoord.distance_v(h.hex, u.hex) <= d.bell_hasten_radius:
				_hasten_longest(h, d.bell_hasten_tenths)
	if d.bell_status_adjacent_monsters != &"":
		var st: StatusData = battle.rules.status(d.bell_status_adjacent_monsters)
		var owner: Unit = battle.unit(inst.source_id)
		for i: int in 6:
			var m: Unit = battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[i])
			if m != null and m.team == Unit.Team.MONSTERS and m.on_board():
				_bell_pressed.append([m, st, owner, inst.source_card])


## Hastens the locked hand slot of `h` with the most time left.
func _hasten_longest(h: Unit, tenths: int) -> void:
	var clocks: Array[GroupState] = h.hero.hand.clocks
	var best: int = -1
	for i: int in clocks.size():
		if clocks[i].is_ready():
			continue
		if best < 0 or clocks[i].remaining > clocks[best].remaining:
			best = i
	if best < 0:
		return
	var cut: int = roundi(float(tenths * battle.rules.tick_rate) / 10.0)
	if clocks[best].cut_ticks(cut, battle.tick):
		battle._emit(battle.T.COOLDOWN_READY, h.id, -1, best, clocks[best].id)
		battle._cards._fill_slot(h, best)


## The hero whose Pungent Rind pulls `m`'s aimed and single-target intents
## this Bell, or null. Nearest first, then lowest id.
func taunter_for(m: Unit) -> Unit:
	var best: Unit = null
	for id: int in taunts:
		var h: Unit = battle.unit(id)
		if h == null or not h.active() or HexCoord.distance_v(h.hex, m.hex) > taunts[id]:
			continue
		if best == null or HexCoord.distance_v(h.hex, m.hex) < HexCoord.distance_v(best.hex, m.hex) or (HexCoord.distance_v(h.hex, m.hex) == HexCoord.distance_v(best.hex, m.hex) and h.id < best.id):
			best = h
	return best


## True if `u` stands in or beside a canal hex.
func _by_canal(u: Unit) -> bool:
	if battle.board.is_water(u.hex):
		return true
	for i: int in 6:
		if battle.board.is_water(u.hex + HexCoord.DIRECTIONS[i]):
			return true
	return false


## Spore Bloom (bursts_on_end): `u` bursts its Proving now: it takes the
## stacks as damage, then every adjacent unit does (core rules, Proving).
func _bloom(u: Unit, cause: StatusInstance) -> void:
	for inst: StatusInstance in u.statuses.values():
		if inst.data.burst_on_death and inst.stacks > 0:
			var st: int = inst.stacks
			var card: StringName = cause.source_card
			battle._effects._remove_status(u, inst.data.id)
			battle._deal_damage(null, u, st, cause.source_id, false, &"burst", true, card)
			battle._damage._burst(u, st, cause.source_id, card)
			return

func _tick_rites() -> void:
	for u: Unit in battle.heroes():
		var h: HeroState = u.hero
		for i: int in range(h.rites.size() - 1, -1, -1):
			var rec: HeroState.RiteRecord = h.rites[i]
			var live: bool = false
			for id: int in rec.target_ids:
				var t: Unit = battle.unit(id)
				if t != null and t.has_status(rec.status_id):
					live = true
			for id: int in rec.summon_ids:
				var v: Unit = battle.unit(id)
				if v != null and v.alive:
					live = true
			if not live:
				h.rites.remove_at(i)
				battle._emit(battle.T.RITE_ENDED, u.id, -1, 0, rec.card_id)
