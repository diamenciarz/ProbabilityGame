class_name BattleEffects
extends RefCounted
## Elements, statuses, sockets, card effects, Volley scaling and Rites.
## Battle owns the fight state. This reads and changes it through `battle`.

const AUTO_CARD: StringName = Battle.AUTO_CARD

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


# --- Cards ------------------------------------------------------------------

## Fills every empty, unlocked hand slot (fight start, or after a play
## when a slot found nothing to draw).

## Core rules 13: one hero's Arts or Calls cards within the Volley window
## of the Volley's first card, every one hitting a unit all the earlier
## cards hit. A card that shares no unit starts a new Volley.
func _volley(u: Unit, card: CardData, targets: Array[Unit], ctx: Battle.PlayContext) -> void:
	if card.group == CardData.Group.RITES:
		return
	var h: HeroState = u.hero
	var hits: Array[int] = []
	for v: Unit in targets:
		if v != u and v.on_board() and not hits.has(v.id):
			hits.append(v.id)
	var shared: Array[int] = []
	if h.volley_count > 0 and battle.tick - h.volley_start <= battle.rules.seconds_to_ticks(battle.rules.volley_window_seconds):
		for id: int in h.volley_units:
			if hits.has(id):
				shared.append(id)
	if shared.is_empty():
		h.volley_start = battle.tick
		h.volley_count = 0 if hits.is_empty() else 1
		h.volley_units = hits
		return
	h.volley_count += 1
	h.volley_units = shared
	var p: PackedInt32Array = battle.rules.volley_percents
	ctx.volley_percent = p[mini(h.volley_count, p.size()) - 1] if not p.is_empty() else 100
	if h.volley_count == 2:
		h.volleys += 1
	h.volley_bonus_cards += 1
	h.card_stat(card.id)[2] += 1
	battle._emit(battle.T.VOLLEY, u.id, shared[0], ctx.volley_percent, card.id, str(h.volley_count))


## Applies a card's Volley percent, rounding halves up, and records the bonus.
func _scaled(ctx: Battle.PlayContext, amount: int) -> int:
	if ctx == null or ctx.volley_percent == 100 or amount <= 0:
		return amount
	var out: int = (amount * ctx.volley_percent + 50) / 100
	if battle._card_hero != null:
		battle._card_hero.volley_bonus_damage += out - amount
		battle._card_hero.card_stat(battle._card_in_play)[3] += out - amount
	return out


## What a filled socket adds to the play. Pure: a Ward socket's Ward is
## gained when the play commits (_gain_socket_ward).
func _apply_socket(u: Unit, s: SocketData, f: Face, ctx: Battle.PlayContext) -> void:
	if s.kind == SocketData.Kind.ESSENCE:
		var se: StringName = f.element if f.kind == Face.Kind.ESSENCE else (s.element if s.element != &"" else battle._default_element(u))
		ctx.socket_elements.append(se)
		if ctx.socket_element == &"":
			ctx.socket_element = se
	var pips: int = f.pips if f.kind == Face.Kind.PIPS else (battle.rules.star_pips if f.kind == Face.Kind.STAR else 0)
	if s.add_pips_to_damage:
		ctx.damage_bonus += pips
	if s.apply_face_element:
		var el: StringName = f.element
		if f.kind != Face.Kind.ESSENCE:
			el = s.element if s.element != &"" else battle._default_element(u)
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
			battle._gain_ward(u, battle.rules.socket_ward)


func _effect_of(card: CardData, kind: EffectData.Kind) -> EffectData:
	for e: EffectData in card.effects:
		if e.kind == kind:
			return e
	return null


## Damage the card's own damage effects deal `target` before the Volley
## percent, or -1 if they do not hit it. Pure.
func _card_damage(u: Unit, card: CardData, ctx: Battle.PlayContext, target: Unit) -> int:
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


func _apply_card_to(u: Unit, card: CardData, ctx: Battle.PlayContext, target: Unit) -> void:
	if battle.parries(u, target):
		# Riposte (core rules 6.5): no damage, no status; pushes and pulls still land.
		battle._parry(u, target, card.id)
		for e: EffectData in card.effects + ctx.extra:
			if (e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL) and not e.on_self and not e.allies_only and target.on_board():
				battle._apply_effect(e, u, target, ctx)
		return
	var dmg: int = battle._card_damage(u, card, ctx, target)
	if dmg >= 0:
		battle._deal_damage(u, target, battle._scaled(ctx, dmg), u.id, true, card.id)
		if target.on_board() and target.team != u.team:
			for inst: StatusInstance in u.statuses.values():
				if inst.data.hits_apply_status != &"":
					battle._apply_status(target, battle.rules.status(inst.data.hits_apply_status), inst.data.hits_apply_stacks, u, -1, inst.source_card)
	if not target.on_board():
		return
	# Elements land in socket order: a primer then its detonator fires the
	# combo, the other order fizzles (elements.md).
	for k: int in ctx.elements.size():
		var el: StringName = ctx.elements[k]
		if k > 0 and target.team != u.team and target.on_board():
			var prev: StringName = ctx.elements[k - 1]
			if battle.rules.combo_for(el, prev) != null and battle.rules.combo_for(prev, el) == null and not battle._primed_by(target, prev):
				battle._emit(battle.T.COMBO_FIZZLED, u.id, target.id, 0, battle.rules.combo_for(el, prev).id)
		battle._apply_element(u, target, el, 1)
	for e: EffectData in ctx.extra:
		if target.on_board() and not (e.monsters_only and target.team == u.team) and not (e.allies_only and target.team != u.team):
			battle._apply_effect(e, u, target, ctx)
	for e: EffectData in card.effects:
		if e.on_self or e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE or e.kind == EffectData.Kind.STEP_TO_TARGET:
			continue
		if (e.monsters_only and target.team == u.team) or (e.allies_only and target.team != u.team):
			continue
		if target.on_board():
			battle._apply_effect(e, u, target, ctx)


func _start_rite(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit], placed: Unit = null) -> void:
	var h: HeroState = u.hero
	var status: StatusData = ctx.rite_status if ctx.rite_status != null else card.rite_status
	# Replaying a running Rite refreshes it; a third Rite ends the oldest.
	for i: int in range(h.rites.size() - 1, -1, -1):
		if h.rites[i].card_id == card.id:
			battle._end_rite(u, h.rites[i])
			h.rites.remove_at(i)
	while h.rites.size() >= battle.rules.max_rites_running:
		battle._end_rite(u, h.rites[0])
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
	battle._emit(battle.T.RITE_STARTED, u.id, -1, card.duration_bells + ctx.bells_bonus, card.id)


func _end_rite(u: Unit, rec: HeroState.RiteRecord) -> void:
	for id: int in rec.target_ids:
		var t: Unit = battle.unit(id)
		if t != null and t.has_status(rec.status_id):
			battle._remove_status(t, rec.status_id)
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
			battle._melt_butter(near)
		if s.bell_heal_adjacent_allies <= 0 and s.bell_faces_adjacent_heroes <= 0:
			continue
		for i: int in 6:
			var a: Unit = battle.board.unit_at(v.hex + HexCoord.DIRECTIONS[i])
			if a == null or a.team != v.team or not a.active():
				continue
			if s.bell_heal_adjacent_allies > 0:
				battle._heal(a, s.bell_heal_adjacent_allies, owner)
			if a.hero != null and v.summon_element != &"":
				for k: int in s.bell_faces_adjacent_heroes:
					battle.give_face(a, Face.Kind.ESSENCE, 0, v.summon_element)


## Lamps act after statuses tick, so what they apply lasts until the next Bell.
func _lamps_tend() -> void:
	for v: Unit in battle.units.duplicate():
		if v.kind == Unit.Kind.SUMMON and v.alive and v.summon != null and v.summon.bell_status_monsters != &"":
			battle._lamp_tend(v, battle.unit(v.owner_id))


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
		battle._melt_butter([target.hex])
	var ally: bool = source != null and source.team == target.team
	if ally and (el.ally_heal > 0 or el.ally_rind > 0):
		if el.ally_heal > 0:
			battle._heal(target, el.ally_heal, source)
		if el.ally_rind > 0:
			battle._gain_rind(target, el.ally_rind)
		return
	if ally and battle.no_harmful_ally_status and el.status != null and el.status.harmful:
		return
	var best: StatusInstance = null
	var best_combo: ComboData = null
	for inst: StatusInstance in target.statuses.values():
		var other: StringName = inst.data.element
		if other == &"" or other == element_id:
			continue
		var c: ComboData = battle.rules.combo_for(other, element_id)
		if c != null and (best == null or inst.order > best.order):
			best = inst
			best_combo = c
	if best_combo != null:
		battle._emit(battle.T.COMBO, source.id if source != null else -1, target.id, 0, best_combo.id)
		# The primer's cards share the combo: half its detonation damage and
		# half of a forced vent, by stacks.
		var primer: Array[Array] = best.stack_sources()
		var ccredit: int = battle.credit_of(source)
		var ccard: StringName = battle._resolve_card(ccredit, source)
		if not best_combo.keeps.has(best.data.id):
			battle._remove_status(target, best.data.id)
		var cdmg: int = battle.rules.combo_detonation_damage
		battle._deal_damage(source, target, cdmg, ccredit, false, best_combo.id, true, AUTO_CARD, battle._split_by_stacks(cdmg / 2, primer, ccredit, ccard))
		if el.status != null and best_combo.keeps.has(el.status.id) and target.on_board():
			battle._apply_status(target, el.status, stacks, source)
		var prev_primer: Array[Array] = battle._combo_primer
		battle._combo_primer = primer
		for e: EffectData in best_combo.effects:
			if target.on_board():
				battle._apply_effect(e, source, target, null)
		battle._combo_primer = prev_primer
		return
	if el.status != null:
		# A primer landing after its detonator's lasting status fizzles.
		for inst: StatusInstance in target.statuses.values():
			var other: StringName = inst.data.element
			if other != &"" and other != element_id and battle.rules.combo_for(element_id, other) != null:
				battle._emit(battle.T.COMBO_FIZZLED, source.id if source != null else -1, target.id, 0, battle.rules.combo_for(element_id, other).id)
				break
		battle._apply_status(target, el.status, stacks, source)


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
	if source != null and source != target and source.team == target.team and battle.no_harmful_ally_status and data.harmful:
		return
	var sid: int = source.id if source != null else -1
	var scard: StringName = battle._resolve_card(sid, source, card)
	if data.delays_intents_bells > 0:
		for it: Intent in battle.live_intents_of(target):
			if not it.lulled:
				it.lulled = true
				it.due_bell += data.delays_intents_bells
				battle._emit(battle.T.TELEGRAPH_DELAYED, sid, target.id, it.uid, data.id)
		battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
		return
	if data.rotates_aimed_steps != 0 and not target.is_hero():
		battle._emit(battle.T.STATUS_APPLIED, sid, target.id, 1, data.id)
		battle._rotate_intents(target, data.rotates_aimed_steps, source, 0, scard)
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
## last stack's) take the pushes. A forced vent (a card, or a combo whose
## primer was Pressure) gives half its damage to the cards that added the
## stacks, by stacks.
func _vent(u: Unit, push: int, pushed_status: StringName, credit: int, card: StringName = AUTO_CARD, sources: Array[Array] = []) -> void:
	if battle._vent_status == null:
		return
	var prev: StringName = battle._card_override
	if card != AUTO_CARD:
		battle._card_override = card
	var split: Array[Battle.Share] = []
	if not sources.is_empty():
		split = battle._split_by_stacks(battle._vent_status.vent_damage, sources, credit, card)
	else:
		# A forced vent (a card or combo): half goes to the cards that added
		# the Pressure, or the combo's primer.
		var stacked: Array[Array] = battle._combo_primer
		if u.statuses.has(battle._vent_status.id):
			stacked = u.statuses[battle._vent_status.id].stack_sources()
		var vcard: StringName = battle._resolve_card(credit, battle.unit(credit), card)
		split = battle._split_by_stacks(battle._vent_status.vent_damage / 2, stacked, credit, vcard)
	battle._emit(battle.T.VENT, credit, u.id, battle._vent_status.vent_damage)
	battle._remove_status(u, battle._vent_status.id)
	var center: Vector2i = u.hex
	var heat: Array[Vector2i] = [center]
	for i: int in 6:
		heat.append(center + HexCoord.DIRECTIONS[i])
	battle._melt_butter(heat)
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


func _apply_effect(e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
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
			battle._deal_damage(source, target, battle._scaled(ctx, e.amount), credit, false, &"effect")
		EffectData.Kind.DAMAGE_FROM_GAUGE:
			if source != null and source.hero != null:
				battle._deal_damage(source, target, battle._scaled(ctx, source.hero.gauge), credit, false, &"effect")
		EffectData.Kind.HEAL:
			battle._heal(target, battle._scaled(ctx, e.amount), source)
		EffectData.Kind.WARD:
			battle._gain_ward(target, e.amount)
		EffectData.Kind.RIND:
			battle._gain_rind(target, e.amount)
		EffectData.Kind.PUSH:
			var n: int = e.amount + (ctx.push_bonus if ctx != null else 0)
			var dir: int = ctx.direction if ctx != null and ctx.direction >= 0 else HexCoord.direction_between(source.hex, target.hex)
			var moved: int = battle._push(target, dir, n, credit)
			if e.per_hex_damage > 0 and moved > 0 and target.on_board():
				battle._deal_damage(source, target, battle._scaled(ctx, moved * e.per_hex_damage), credit, false, &"effect")
			if e.knockdown_min_hexes > 0 and moved >= e.knockdown_min_hexes and target.alive and not target.canal_born:
				for it: Intent in battle.live_intents_of(target):
					battle.intents.erase(it)
					battle._emit(battle.T.TELEGRAPH_CANCELLED, credit, target.id, it.uid, &"knocked down")
		EffectData.Kind.PULL:
			battle._pull(target, source, e.amount)
		EffectData.Kind.APPLY_ELEMENT:
			battle._apply_element(source, target, e.element, maxi(e.amount, 1))
		EffectData.Kind.APPLY_STATUS:
			battle._apply_status(target, battle.rules.status(e.status), maxi(e.amount, 1), source, e.value if e.value > 0 else -1)
		EffectData.Kind.EXTEND_STATUS:
			if target.statuses.has(e.status):
				target.statuses[e.status].bells_left += e.amount
		EffectData.Kind.REMOVE_STATUS:
			if e.status == &"":
				for id: StringName in target.statuses.keys():
					battle._remove_status(target, id)
			else:
				battle._remove_status(target, e.status)
		EffectData.Kind.GAUGE_SET:
			if target.hero != null and target.hero.class_data.gauge != null:
				target.hero.gauge = e.amount
				battle._emit(battle.T.GAUGE_CHANGED, target.id, -1, e.amount, target.hero.class_data.gauge.id)
		EffectData.Kind.CANCEL_NEXT_INTENT:
			var its: Array[Intent] = battle.live_intents_of(target)
			if not its.is_empty():
				its.sort_custom(func(a: Intent, b: Intent) -> bool: return a.due_bell < b.due_bell)
				battle.intents.erase(its[0])
				battle._emit(battle.T.TELEGRAPH_CANCELLED, credit, target.id, its[0].uid, &"cancelled")
				target.enrage = 0
		EffectData.Kind.VENT:
			battle._vent(target, e.amount, e.status, credit)
		EffectData.Kind.BURST_PROVING:
			for inst: StatusInstance in target.statuses.values():
				if inst.data.burst_on_death:
					var st: int = inst.stacks
					var id: StringName = inst.data.id
					battle._remove_status(target, id)
					battle._burst(target, st, credit)
					break
		EffectData.Kind.DAMAGE_PER_STACK:
			battle._deal_damage(source, target, battle._scaled(ctx, maxi(target.stacks(e.status), e.amount)), credit, false, &"effect")
		EffectData.Kind.ROTATE_INTENTS:
			var max_steps: int = maxi(e.max_rotation, ctx.rotation_up_to) if ctx != null and e.max_rotation > 0 else e.max_rotation
			for it: Intent in battle._rotate_intents(target, e.amount, source, max_steps):
				it.bonus_vs_monsters += e.bonus_vs_monsters
				it.reward_stars = maxi(it.reward_stars, e.reward_stars)
		EffectData.Kind.ADJACENT_MONSTERS_STATUS:
			for i: int in 6:
				var v: Unit = battle.board.unit_at(target.hex + HexCoord.DIRECTIONS[i])
				if v != null and v.team == Unit.Team.MONSTERS:
					battle._apply_status(v, battle.rules.status(e.status), 1, source)
		EffectData.Kind.TERRAIN:
			var td: StatusData = battle.rules.status(e.status)
			var set_hexes: Array[Vector2i] = []
			for h: Vector2i in battle.board.hexes():
				if HexCoord.distance_v(h, target.hex) <= e.radius:
					battle.board.terrain[h] = td
					battle.board.terrain_bells[h] = e.amount
					set_hexes.append(h)
			var te: BattleEvent = battle._emit(battle.T.TERRAIN_SET, credit, target.id, e.amount, e.status)
			te.hexes = set_hexes
		EffectData.Kind.ADD_STARS:
			battle._add_stars(target, e.amount)
		EffectData.Kind.HASTEN:
			if target.hero != null:
				var cut: int = roundi(float(e.amount * battle.rules.tick_rate) / 10.0)
				if e.group == &"hand":
					for i: int in target.hero.hand.clocks.size():
						if target.hero.hand.clocks[i].cut_ticks(cut, battle.tick):
							battle._emit(battle.T.COOLDOWN_READY, target.id, -1, i, target.hero.hand.clocks[i].id)
							battle._fill_slot(target, i)
				elif target.hero.group(e.group).cut_ticks(cut, battle.tick):
					battle._emit(battle.T.COOLDOWN_READY, target.id, -1, 0, e.group)
		EffectData.Kind.ADD_DIE:
			if target.hero != null:
				target.hero.group(e.group).extra_dice.append(e.die)
				target.hero.group(e.group).extra_elements.append(e.element)
		EffectData.Kind.LOAD_DIE:
			if target.hero != null:
				target.hero.group(e.group).load_next = true
		EffectData.Kind.REROLL_FACE, EffectData.Kind.FLIP_FACE, EffectData.Kind.SET_FACE, EffectData.Kind.ATTUNE_FACE:
			battle._change_faces(e, target, source)
		EffectData.Kind.GIFT_FACE:
			battle._gift_faces(source, target, e.amount)
		EffectData.Kind.STEP_TO_TARGET:
			pass
		EffectData.Kind.BUTTER:
			if source != null and target.on_board():
				battle.lay_butter(source, [target.hex])
		EffectData.Kind.EARLY_BELL:
			var at: int = battle.tick + roundi(float(e.amount) * float(battle.rules.tick_rate) / 10.0)
			if at < battle.next_bell_tick:
				battle.next_bell_tick = at
				if battle.half_bell_tick > at:
					battle.half_bell_tick = -1
				battle._emit(battle.T.BELL_MOVED, credit, -1, at)
		EffectData.Kind.DOUBLE_OR_NOTHING:
			battle._double_or_nothing(e, source, target, ctx)
		EffectData.Kind.FLOOD:
			if ctx != null:
				battle._flood(source, ctx.hex, e.amount + ctx.area_bonus, e.value + ctx.bells_bonus)
		EffectData.Kind.GAUGE_ADD:
			battle._gain_gauge(target, e.amount)
		EffectData.Kind.MOVE_SUMMONS:
			battle._move_summons(source, ctx.direction if ctx != null and ctx.direction >= 0 else 0, e.amount + (ctx.push_bonus if ctx != null else 0), e.value)


## Double or Nothing: toss (1 + extra) coins, keep the best. Heads doubles
## every Pips face of the target (max 6) and the Pips gained hit a monster
## within `radius` of the player; tails halves them (0 is discarded) and the
## player takes `value` (Recoil).
func _double_or_nothing(e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	var heads: bool = false
	for k: int in 1 + (ctx.tosses if ctx != null else 0):
		if battle.rng.range_int(0, 1) == 1:
			heads = true
	battle._emit(battle.T.COIN_TOSSED, battle.credit_of(source), target.id, 1 if heads else 0)
	var gained: int = 0
	for f: Face in target.hero.tray.duplicate():
		if f.kind != Face.Kind.PIPS:
			continue
		if heads:
			var np: int = mini(f.pips * 2, 6)
			gained += np - f.pips
			f.pips = np
			battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
		else:
			f.pips = f.pips / 2
			if f.pips <= 0:
				target.hero.tray.erase(f)
				battle._emit(battle.T.FACE_DISCARDED, target.id, -1, f.uid, &"halved")
			else:
				battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))
	if heads and gained > 0 and source != null:
		battle._collect_debt(source, gained, e.radius)
	elif not heads and e.value > 0 and source != null:
		battle._deal_damage(null, source, e.value, -1, false, &"recoil")


func credit_of(u: Unit) -> int:
	return u.id if u != null else -1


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
			var ra: int = battle._flip_rank(a)
			var rb: int = battle._flip_rank(b)
			return a.uid < b.uid if ra == rb else ra < rb)
	else:
		pool.sort_custom(func(a: Face, b: Face) -> bool:
			return a.uid < b.uid if a.worth() == b.worth() else a.worth() < b.worth())
	for i: int in mini(maxi(e.amount, 1), pool.size()):
		var f: Face = pool[i]
		match e.kind:
			EffectData.Kind.REROLL_FACE:
				var nf: Face = Face.from_token(f.die.faces[f.die.roll_index(battle.rng)], f.die_element)
				f.copy_from(nf)
			EffectData.Kind.FLIP_FACE:
				var was_crack: bool = f.kind == Face.Kind.CRACK
				battle._flip(f)
				if was_crack and e.value > 0 and source != null:
					battle._collect_debt(source, e.value, e.radius)
			EffectData.Kind.SET_FACE:
				f.kind = Face.Kind.PIPS
				f.pips = e.value
				f.element = &""
			EffectData.Kind.ATTUNE_FACE:
				f.element = e.element
		battle._emit(battle.T.FACE_CHANGED, target.id, -1, f.uid, StringName(f.label()))


## Damage to the lowest-HP monster within range of the source.
func _collect_debt(source: Unit, amount: int, reach: int) -> void:
	var best: Unit = null
	for m: Unit in battle.monsters():
		if HexCoord.distance_v(source.hex, m.hex) <= reach and (best == null or m.hp < best.hp):
			best = m
	if best != null:
		battle._deal_damage(source, best, amount, source.id, false, &"effect")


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
		battle._add_face(target, f)
		f.expires_tick = expires


# --- Guards (core rules 6.5) -------------------------------------------------

## Raises Riposte on `m` in place of an intent; it lasts until the next Bell.

func _tick_statuses() -> void:
	for u: Unit in battle.units:
		if not u.on_board():
			continue
		var heal: int = u.status_sum(&"heal_per_bell")
		if heal > 0:
			battle._heal(u, heal, u)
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
					battle._remove_status(u, id)
					continue
			if inst.stacks <= 0:
				battle._remove_status(u, id)
		for id: StringName in u.statuses.keys():
			var link: StringName = u.statuses[id].data.ends_with
			if link != &"" and not u.statuses.has(link):
				battle._remove_status(u, id)
		if battle.board.terrain.has(u.hex):
			battle._terrain_enter(u)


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
