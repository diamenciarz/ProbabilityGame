class_name BattleFuses
extends RefCounted
## Fuse N (core rules 5.9, 16.10). A card with `fuse_seconds` above 0, or a
## drawback with its own Fuse (Backfire always), waits on the fight clock and
## then resolves through the same card path as an immediate play. That path
## sends each effect to EffectRegistry.
##
## Cards with no Fuse never enter here, so their resolution is unchanged.

var battle: Battle
var live: Array[Fuse] = []
var next_id: int = 1
var next_order: int = 0


func _init(p_battle: Battle) -> void:
	battle = p_battle


## True when playing `card` lights a Fuse instead of resolving everything now.
func delays(card: CardData) -> bool:
	if card == null:
		return false
	if card.fuse_seconds > 0.0:
		return true
	for d: DrawbackData in card.drawbacks:
		if d.kind == DrawbackData.Kind.BACKFIRE or d.fuse_seconds > 0.0:
			return true
	return false


## Why lighting `card` would be refused, or "". Pure.
func refuse(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> String:
	if not delays(card):
		return ""
	var n: int = 0
	for f: Fuse in live:
		if f.caster_id == u.id:
			n += 1
	if n >= battle.rules.fuse_max_live_per_hero:
		return "too many fuses"
	if card.fuse_seconds > 0.0 and card.fuse_clung_summon != &"":
		if targets.is_empty() or targets[0].summon == null or targets[0].summon.id != card.fuse_clung_summon:
			return "not that summon"
		if targets[0].owner_id != u.id:
			return "not your summon"
	if not battle.rules.fuse_counts_for_attention_cap or not _harms_heroes(card):
		return ""
	var hexes: Array[Vector2i] = _preview_hexes(u, card, ctx, targets)
	for ally: Unit in battle.heroes():
		if ally.id == u.id or not ally.active() or not hexes.has(ally.hex):
			continue
		var load: Vector2i = battle._intents.attention_on(ally)
		load.x += covering(ally, false)
		load.y += covering(ally, true)
		if load.x >= battle.rules.attention_live or load.y >= battle.rules.attention_new_per_bell:
			return "attention %d" % ally.id
	return ""


## Lights a Fuse for a card whose effects wait (`effects_already` false),
## or for fused drawbacks of a card that already resolved.
func light(u: Unit, card: CardData, slot: int, ctx: Battle.PlayContext, targets: Array[Unit], fills: Array[Face], effects_already: bool) -> void:
	var f: Fuse = Fuse.new()
	f.id = next_id
	next_id += 1
	f.order = next_order
	next_order += 1
	f.caster_id = u.id
	f.card = card
	f.slot = slot
	f.lit_tick = battle.tick
	f.lit_bell = battle.bell_index
	f.ctx = ctx
	f.sealed = card.fuse_sealed
	_lock_direction(u, card, ctx, targets)
	if effects_already:
		f.effects_done = true
		f.anchor = CardData.FuseAnchor.CARRIED
		f.origin = u.hex
		f.aim_hex = u.hex
		f.offsets = _offsets(_disc(u.hex, 1), u.hex)
	else:
		_capture(u, card, ctx, targets, f)
		f.resolve_tick = battle.tick + battle.rules.seconds_to_ticks(card.fuse_seconds)
		_note_charge(f, card, fills)
	for d: DrawbackData in _deferred(card):
		f.drawbacks.append(d)
		f.drawback_due.append(battle.tick + _drawback_delay(d, card))
		f.drawback_paid.append(false)
	live.append(f)
	var ev: BattleEvent = battle._emit(battle.T.FUSE_LIT, u.id, f.clung_id, _span(f), card.id)
	ev.hexes = area_hexes(f)
	ev.hex = f.aim_hex


## Due Fuses, then snuffs. Called after hero actions and before monster
## intents, including a Bell tick (core rules 2.2 step 1, then 5.9).
func resolve_due(t: int) -> void:
	var batch: Array[Fuse] = []
	batch.assign(live)
	batch.sort_custom(func(a: Fuse, b: Fuse) -> bool: return a.order < b.order)
	for f: Fuse in batch:
		if not live.has(f):
			continue
		_track(f)
		var why: String = _lost(f)
		if not why.is_empty():
			_drop(f, why)
			continue
		if _clung_lost(f):
			if f.single_target:
				_drop(f, "anchor")
				continue
			_freeze(f)
		if f.charge_pending and f.gutter_tick >= 0 and t >= f.gutter_tick and not f.effects_done:
			_gutter(f)
			continue
		if not f.effects_done and t >= f.resolve_tick:
			_resolve_effects(f)
		if not live.has(f) or f.cancel_rest:
			if live.has(f):
				live.erase(f)
			continue
		_pay_due(f, t)
		if live.has(f) and f.effects_done and _drawbacks_done(f):
			live.erase(f)


func snuff_caster(caster_id: int, why: String) -> void:
	var batch: Array[Fuse] = []
	batch.assign(live)
	for f: Fuse in batch:
		if f.caster_id != caster_id or not live.has(f):
			continue
		if f.resolving:
			f.cancel_rest = true
			continue
		_drop(f, why)


func snuff_all(why: String) -> void:
	var batch: Array[Fuse] = []
	batch.assign(live)
	for f: Fuse in batch:
		if live.has(f):
			_drop(f, why)


## Other heroes' live Fuses that would damage, push, pull or swap `hero`.
## `fresh_only` counts those lit during the current Bell. The caster's own
## Fuses are not counted.
func covering(hero: Unit, fresh_only: bool) -> int:
	if hero == null or not battle.rules.fuse_counts_for_attention_cap:
		return 0
	var n: int = 0
	for f: Fuse in live:
		if f.caster_id == hero.id:
			continue
		if fresh_only and f.lit_bell != battle.bell_index:
			continue
		if f.card == null or not _harms_heroes(f.card):
			continue
		if area_hexes(f).has(hero.hex):
			n += 1
	return n


func telegraphs() -> Array[FuseTelegraph]:
	var out: Array[FuseTelegraph] = []
	for f: Fuse in live:
		out.append(_telegraph(f))
	return out


func area_hexes(f: Fuse) -> Array[Vector2i]:
	if f.anchor == CardData.FuseAnchor.SET:
		return f.hexes
	var origin: Vector2i = f.origin
	if f.anchor == CardData.FuseAnchor.CARRIED:
		var caster: Unit = battle.unit(f.caster_id)
		if caster != null:
			origin = caster.hex
	elif f.anchor == CardData.FuseAnchor.CLUNG:
		var clung: Unit = battle.unit(f.clung_id)
		if clung != null and clung.on_board() and not _unit_lost(clung):
			origin = clung.hex
	var out: Array[Vector2i] = []
	for o: Vector2i in f.offsets:
		out.append(origin + o)
	return out


# --- Lighting ---------------------------------------------------------------

func _anchor_of(card: CardData) -> CardData.FuseAnchor:
	if card.target == CardData.Target.UNIT or card.target == CardData.Target.ALLY_OR_SELF:
		return CardData.FuseAnchor.CLUNG
	return card.fuse_anchor


func _capture(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit], f: Fuse) -> void:
	f.anchor = _anchor_of(card)
	f.direction = ctx.direction
	var center: Vector2i = u.hex
	if not targets.is_empty() and f.anchor == CardData.FuseAnchor.CLUNG:
		f.clung_id = targets[0].id
		ctx.centre_id = targets[0].id
		center = targets[0].hex
	f.origin = center
	f.aim_hex = center
	match card.target:
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			var rad: int = card.fuse_area_radius
			f.single_target = rad <= 0
			if f.single_target:
				f.offsets = [Vector2i.ZERO]
			else:
				var around: Array[Vector2i] = _disc(center, rad)
				if card.fuse_area_ring:
					around.erase(center)
				f.offsets = _offsets(around, center)
		CardData.Target.LINE:
			var line: Array[Vector2i] = []
			line.assign(ctx.hexes)
			_place_area(f, line, u.hex)
		CardData.Target.RADIUS, CardData.Target.ADJACENT:
			var reach: int = 1 if card.target == CardData.Target.ADJACENT else card.area + ctx.area_bonus
			var disc: Array[Vector2i] = _disc(u.hex, reach)
			# "Adjacent to you" leaves out the caster's own hex (Hold Your Breath);
			# a radius keeps it (Hot Coal in the Pocket).
			if card.target == CardData.Target.ADJACENT:
				disc.erase(u.hex)
			if f.anchor == CardData.FuseAnchor.CLUNG:
				f.anchor = CardData.FuseAnchor.CARRIED
			_place_area(f, disc, u.hex)
		CardData.Target.SELF:
			if f.anchor == CardData.FuseAnchor.CLUNG:
				f.clung_id = u.id
				f.offsets = [Vector2i.ZERO]
			elif f.anchor == CardData.FuseAnchor.CARRIED:
				f.offsets = [Vector2i.ZERO]
			else:
				f.anchor = CardData.FuseAnchor.SET
				f.hexes = [u.hex]
		CardData.Target.SUMMON_LINE:
			f.anchor = CardData.FuseAnchor.SET
			f.hexes = ctx.hexes.duplicate()
		CardData.Target.EMPTY_HEX, CardData.Target.HEX:
			var hx: Array[Vector2i] = []
			hx.append(ctx.hex)
			for h: Vector2i in ctx.hexes:
				if not hx.has(h):
					hx.append(h)
			f.anchor = CardData.FuseAnchor.SET
			f.hexes = hx
	if f.anchor == CardData.FuseAnchor.SET and not f.hexes.is_empty():
		f.aim_hex = f.hexes[0]
	elif f.anchor != CardData.FuseAnchor.SET:
		f.aim_hex = center


func _place_area(f: Fuse, hexes: Array[Vector2i], origin: Vector2i) -> void:
	if f.anchor == CardData.FuseAnchor.SET:
		f.hexes = hexes
		return
	f.offsets = _offsets(hexes, origin)


func _preview_hexes(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> Array[Vector2i]:
	if card.fuse_seconds <= 0.0:
		return _disc(u.hex, 1)
	var f: Fuse = Fuse.new()
	f.caster_id = u.id
	f.card = card
	_capture(u, card, ctx, targets, f)
	return area_hexes(f)


func _lock_direction(u: Unit, card: CardData, ctx: Battle.PlayContext, targets: Array[Unit]) -> void:
	if ctx.direction >= 0:
		return
	for e: EffectData in card.effects:
		if not e.direction_from_play:
			continue
		var to: Vector2i = targets[0].hex if not targets.is_empty() else ctx.hex
		ctx.direction = HexCoord.direction_between(u.hex, to)
		return


func _note_charge(f: Fuse, card: CardData, fills: Array[Face]) -> void:
	for i: int in card.sockets.size():
		if not card.sockets[i].charge:
			continue
		var filled: bool = i < fills.size() and fills[i] != null
		if not filled:
			f.charge_pending = true
			f.gutter_tick = f.resolve_tick - battle.rules.seconds_to_ticks(battle.rules.fuse_socket_close_seconds)
		return


func _deferred(card: CardData) -> Array[DrawbackData]:
	var out: Array[DrawbackData] = []
	for d: DrawbackData in card.drawbacks:
		if d.kind == DrawbackData.Kind.BACKFIRE or d.fuse_seconds > 0.0:
			out.append(d)
		elif card.fuse_seconds > 0.0 and d.kind == DrawbackData.Kind.RECOIL:
			out.append(d)
	return out


func _drawback_delay(d: DrawbackData, card: CardData) -> int:
	var seconds: float = d.fuse_seconds
	if d.kind == DrawbackData.Kind.BACKFIRE and seconds <= 0.0:
		seconds = battle.rules.backfire_seconds
	if seconds <= 0.0:
		seconds = card.fuse_seconds
	return battle.rules.seconds_to_ticks(seconds)


func _span(f: Fuse) -> int:
	return maxi(_next_tick(f) - f.lit_tick, 0)


# --- Area and loss ----------------------------------------------------------

func _disc(center: Vector2i, rad: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if rad < 0:
		return out
	for h: Vector2i in battle.board.hexes():
		if HexCoord.distance_v(center, h) <= rad:
			out.append(h)
	return out


func _offsets(hexes: Array[Vector2i], origin: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h: Vector2i in hexes:
		out.append(h - origin)
	return out


func _track(f: Fuse) -> void:
	if f.anchor != CardData.FuseAnchor.CLUNG:
		return
	var t: Unit = battle.unit(f.clung_id)
	if t != null and not _unit_lost(t):
		f.origin = t.hex


func _unit_lost(t: Unit) -> bool:
	if t == null or not t.alive or not t.on_board():
		return true
	return t.hero != null and (t.hero.downed or t.hero.ghost)


func _clung_lost(f: Fuse) -> bool:
	if f.anchor != CardData.FuseAnchor.CLUNG:
		return false
	return _unit_lost(battle.unit(f.clung_id))


func _lost(f: Fuse) -> String:
	var caster: Unit = battle.unit(f.caster_id)
	if caster == null or not caster.alive or caster.hero == null:
		return "dead"
	if caster.hero.downed:
		return "downed"
	if caster.hero.ghost:
		return "ghost"
	if f.anchor == CardData.FuseAnchor.CARRIED and not f.sealed and battle.board.is_water(caster.hex):
		return "canal"
	if f.anchor == CardData.FuseAnchor.SET and battle.board.is_water(f.aim_hex):
		return "canal"
	return ""


func _freeze(f: Fuse) -> void:
	var clung: Unit = battle.unit(f.clung_id)
	if clung != null:
		f.origin = clung.hex
	var frozen: Array[Vector2i] = []
	for o: Vector2i in f.offsets:
		frozen.append(f.origin + o)
	f.hexes = frozen
	f.anchor = CardData.FuseAnchor.SET
	f.aim_hex = f.origin
	f.single_target = false


func _harms_heroes(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.on_self or e.monsters_only:
			continue
		if e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_PER_STACK or e.kind == EffectData.Kind.PUSH or e.kind == EffectData.Kind.PULL or e.kind == EffectData.Kind.SWAP_WITH_PLAYER:
			return true
	for d: DrawbackData in card.drawbacks:
		if d.kind == DrawbackData.Kind.BACKFIRE:
			return true
	return false


# --- Resolution -------------------------------------------------------------

func _resolve_effects(f: Fuse) -> void:
	var u: Unit = battle.unit(f.caster_id)
	if u == null or u.hero == null:
		_drop(f, "dead")
		return
	f.resolving = true
	battle._card_in_play = f.card.id
	battle._card_hero = u.hero
	var targets: Array[Unit] = _occupants(f)
	if _uses_area(f.card):
		# Effects on "the card's area" (radius -1) read the Fuse's area as it is now.
		f.ctx.hexes = area_hexes(f).duplicate()
	var placed: Unit = null
	if f.card.summon != null and not battle._spawning.summon_capped(u, f.card.summon):
		placed = battle._spawning._summon(u, f.card, f.ctx)
	if f.card.group == CardData.Group.RITES and (f.card.rite_status != null or f.ctx.rite_status != null or placed != null):
		battle._effects._start_rite(u, f.card, f.ctx, targets, placed)
	var threats: Array[Battle.ThreatSnapshot] = battle._intents._threat_snapshot()
	if f.card.target == CardData.Target.LINE and battle._effects._effect_of(f.card, EffectData.Kind.PUSH) != null:
		targets.reverse()
	for target: Unit in targets:
		if target.on_board():
			battle._effects._apply_card_to(u, f.card, f.ctx, target)
	if u.on_board():
		for e: EffectData in f.card.effects:
			if e.on_self:
				battle._effects._apply_effect(e, u, u, f.ctx)
		for e: EffectData in f.ctx.self_extra:
			battle._effects._apply_effect(e, u, u, f.ctx)
	CardAnchors.melt(battle, f.card, area_hexes(f))
	if f.card.fall_back_at_fuse and u.on_board() and not f.cancel_rest:
		battle._cards._fall_back(u, f.card, f.ctx)
	f.effects_done = true
	f.resolving = false
	var done: BattleEvent = battle._emit(battle.T.FUSE_RESOLVED, u.id, -1, targets.size(), f.card.id)
	done.hexes = area_hexes(f)
	if not f.cancel_rest and battle._intents._answered(threats):
		u.hero.answers += 1
		_set_cooldown(u, f, battle.rules.answer_cooldown_percent)
		battle._emit(battle.T.ANSWER, u.id, -1, 0, f.card.id)
	battle._card_in_play = &""
	battle._card_hero = null


func _uses_area(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.radius < 0 and (e.kind == EffectData.Kind.BUTTER or e.kind == EffectData.Kind.TERRAIN):
			return true
	return false


func _occupants(f: Fuse) -> Array[Unit]:
	if f.single_target:
		var one: Unit = battle.unit(f.clung_id)
		var out: Array[Unit] = []
		if one != null and not _unit_lost(one):
			out.append(one)
		return out
	var hexes: Array[Vector2i] = area_hexes(f)
	if f.card != null and f.card.target == CardData.Target.LINE:
		var along: Array[Unit] = []
		for h: Vector2i in hexes:
			var v: Unit = battle.board.unit_at(h)
			if v != null and v.on_board() and not along.has(v):
				along.append(v)
		return along
	var found: Array[Unit] = []
	for v: Unit in battle.units:
		if v.on_board() and hexes.has(v.hex):
			found.append(v)
	return found


func _pay_due(f: Fuse, t: int) -> void:
	var u: Unit = battle.unit(f.caster_id)
	if u == null or u.hero == null or u.hero.downed or u.hero.ghost:
		var why: String = "dead"
		if u != null and u.hero != null:
			why = "downed" if u.hero.downed else "ghost"
		_drop(f, why)
		return
	battle._card_in_play = f.card.id
	battle._card_hero = u.hero
	for i: int in f.drawbacks.size():
		if f.drawback_paid[i] or f.drawback_due[i] > t:
			continue
		_pay_one(u, f, f.drawbacks[i])
		f.drawback_paid[i] = true
	battle._card_in_play = &""
	battle._card_hero = null


func _pay_one(u: Unit, f: Fuse, d: DrawbackData) -> void:
	match d.kind:
		DrawbackData.Kind.RECOIL:
			battle._movement._apply_drawbacks_after(u, [d], true)
		DrawbackData.Kind.BACKFIRE:
			_backfire(u, d.amount, f.card.id)
		DrawbackData.Kind.ENRAGE:
			battle._movement._apply_drawbacks(u, [d], f.slot, _occupants(f), true)
		_:
			battle._movement._apply_drawbacks(u, [d], f.slot, [], true)


func _backfire(u: Unit, amount: int, card_id: StringName) -> void:
	var victims: Array[Unit] = [u]
	for v: Unit in battle.units:
		if v != u and v.on_board() and HexCoord.distance_v(u.hex, v.hex) == 1:
			victims.append(v)
	for v: Unit in victims:
		if v.on_board():
			battle._deal_damage(u, v, amount, u.id, true, &"backfire", true, card_id)


func _gutter(f: Fuse) -> void:
	var u: Unit = battle.unit(f.caster_id)
	if u != null and u.hero != null:
		_set_cooldown(u, f, battle.rules.fuse_gutter_cooldown_percent)
	live.erase(f)
	battle._emit(battle.T.FUSE_GUTTERED, f.caster_id, -1, 0, f.card.id if f.card != null else &"")


func _set_cooldown(u: Unit, f: Fuse, percent: int) -> void:
	if f.slot < 0 or u.hero == null or f.slot >= u.hero.hand.clocks.size() or f.card == null:
		return
	var g: GroupState = u.hero.hand.clocks[f.slot]
	var half: int = roundi(f.card.cooldown_seconds * float(battle.rules.tick_rate) * float(u.hero.cooldown_percent * percent) / 10000.0)
	var left: int = maxi(half - (battle.tick - f.lit_tick), 0)
	g.remaining = left * GroupState.SCALE
	if left <= 0:
		g.ready_since = battle.tick


func _drop(f: Fuse, why: String) -> void:
	if not live.has(f):
		return
	live.erase(f)
	var kind: BattleEvent.Type = battle.T.FUSE_FIZZLED if why == "anchor" else battle.T.FUSE_SNUFFED
	battle._emit(kind, f.caster_id, f.clung_id, 0, f.card.id if f.card != null else &"", why)


func _drawbacks_done(f: Fuse) -> bool:
	for paid: bool in f.drawback_paid:
		if not paid:
			return false
	return true


func _next_tick(f: Fuse) -> int:
	var at: int = -1
	if not f.effects_done:
		at = f.resolve_tick
	for i: int in f.drawback_due.size():
		if f.drawback_paid[i]:
			continue
		if at < 0 or f.drawback_due[i] < at:
			at = f.drawback_due[i]
	if at < 0:
		at = battle.tick
	return at


func _telegraph(f: Fuse) -> FuseTelegraph:
	var tg: FuseTelegraph = FuseTelegraph.new()
	var caster: Unit = battle.unit(f.caster_id)
	tg.fuse_id = f.id
	tg.caster_id = f.caster_id
	tg.card_id = f.card.id if f.card != null else &""
	tg.player_slot = clampi((caster.hero.player_id if caster != null and caster.hero != null else 0) + 1, 1, 6)
	tg.colour = FuseTelegraph.colour_for_slot(tg.player_slot)
	var due: int = _next_tick(f)
	tg.countdown_ticks = maxi(due - battle.tick, 0)
	tg.duration_ticks = maxi(due - f.lit_tick, 1)
	tg.hexes = area_hexes(f).duplicate()
	tg.anchor = f.anchor
	tg.sealed = f.sealed
	var pulse: int = battle.rules.seconds_to_ticks(battle.rules.fuse_socket_close_seconds)
	tg.pulsing = tg.countdown_ticks <= pulse
	return tg
