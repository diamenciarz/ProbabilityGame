class_name BattleQueries
extends RefCounted
## Command checks, aim preview, card targeting and the Move option.
## These read the fight and change none of it.

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


## Why `cmd` would be refused if it resolved now, or "" if it would be
## accepted. Same checks as the command handlers, in the same order.
func check_command(cmd: BattleCommand) -> String:
	if cmd.type == BattleCommand.Type.PAUSE or cmd.type == BattleCommand.Type.RESUME:
		if cmd.player_id != battle.setup.host_player_id:
			return "not host"
		if cmd.type == BattleCommand.Type.PAUSE:
			return "already paused" if battle.clock.paused and battle.resume_countdown == 0 else ""
		return "not paused" if not battle.clock.paused or battle.resume_countdown > 0 else ""
	if battle.clock.paused:
		return "paused"
	if battle.ended:
		return "ended"
	var u: Unit = battle.unit(cmd.actor_id)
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
			return "" if battle._movement._can_step_to(u, cmd.target_hex) else "blocked"
		BattleCommand.Type.MOVE:
			return battle._movement._plan_move(u, cmd, null).error
		BattleCommand.Type.TAP_FACE:
			return _check_tap(u, cmd)
		BattleCommand.Type.REVIVE:
			var t: Unit = battle.unit(cmd.target_id)
			if battle.no_revive or t == null or t.hero == null or not t.hero.downed or HexCoord.distance_v(u.hex, t.hex) != 1:
				return "cannot revive"
	return ""

func _check_roll(u: Unit, cmd: BattleCommand) -> String:
	var h: HeroState = u.hero
	if not h.dice_group_ids().has(cmd.group):
		return "not a dice group"
	if h.ghost and not h.is_bag(cmd.group):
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
		return battle._movement._plan_move(u, cmd, f).error
	if as_kind == Face.Kind.MOTION:
		return "" if battle._movement._can_step_to(u, cmd.target_hex) else "blocked"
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
	var fills: Array[Face] = battle._cards._fill_sockets(u, card, cmd.face_uids)
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	for i: int in card.sockets.size():
		if fills[i] == null:
			if card.sockets[i].required:
				return "needs socket %d" % i
			continue
		ctx.area_bonus += card.sockets[i].bonus_area
	var targets: Array[Unit] = battle._cards._card_targets(u, card, cmd, ctx, _line_blot(u, card))
	if not ctx.error.is_empty():
		return ctx.error
	return battle._fuses.refuse(u, card, ctx, targets)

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
		elif battle._intents._blocks_own_move(u):
			o.reason = "cannot move"
		var fills: Array[Face] = battle._cards._fill_socket_list(u, md.sockets, PackedInt32Array(), paid, false)
		for i: int in md.sockets.size():
			if fills[i] == null and md.sockets[i].required and o.reason.is_empty():
				o.reason = "needs socket %d" % i
		var held: Dictionary[Vector2i, bool] = battle._intents.grip_hexes(u)
		for c: Battle.MoveChoice in battle._movement._move_choices(u, md, battle._movement._move_bonus(md, fills)):
			if not held.is_empty() and not held.has(c.dest):
				continue
			if not o.paths.has(c.dest):
				o.destinations.append(c.dest)
				o.paths[c.dest] = c.path
	else:
		o.id = &"step"
		o.display_name = "Step"
		o.description = "Step %d hex to a free hex." % battle.rules.step_distance
		o.cost_text = "%s s cooldown" % str(battle.rules.step_cooldown_seconds)
		if paid == null and not h.group(&"move").is_ready():
			o.reason = "cooldown"
		for c: Vector2i in battle.board.hexes():
			if battle._movement._can_step_to(u, c):
				o.destinations.append(c)
				o.paths[c] = [c]
	if o.reason.is_empty() and o.destinations.is_empty() and battle._intents.gripped(u):
		o.reason = "gripped by Dread"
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
		return BattleCommand.tap(battle.tick, u.id, face_uid, hex, Face.Kind.MOTION)
	if u.hero.class_data.move != null:
		return BattleCommand.move(battle.tick, u.id, hex)
	return BattleCommand.step_to(battle.tick, u.id, hex)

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
	t.fills = battle._cards._fill_sockets(u, card, PackedInt32Array())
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
			for c: Vector2i in battle.board.hexes():
				if c != u.hex and HexCoord.distance_v(u.hex, c) <= rad:
					hexes.append(c)
			t.area = [hexes]
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			t.pick = CardTargeting.Pick.UNIT
			for v: Unit in battle.units:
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
				var line: Array[Vector2i] = battle.board.line(u.hex, dir, area)
				t.area.append(line)
				var first: Vector2i = u.hex + HexCoord.DIRECTIONS[d]
				if not battle.board.is_solid(first):
					t.valid_hexes.append_array(battle.board.line(u.hex, d, maxi(area, 1)))
		CardData.Target.EMPTY_HEX:
			t.pick = CardTargeting.Pick.HEX
			for c: Vector2i in battle.board.hexes():
				if HexCoord.distance_v(u.hex, c) <= card.range_hexes and battle.board.cell(c) == Board.Cell.STREET and battle.board.unit_at(c) == null:
					t.valid_hexes.append(c)
			t.area = [t.valid_hexes.duplicate()]
	return t

## The command that plays slot `slot` aimed at `hex` (ignored when the card
## needs no pick): the unit there, that hex, or the direction towards it.
func play_command(u: Unit, slot: int, hex: Vector2i) -> BattleCommand:
	var card: CardData = u.hero.hand.slots[slot] if slot >= 0 and slot < u.hero.hand.slots.size() else null
	var c: BattleCommand = BattleCommand.play(battle.tick, u.id, card.id if card != null else &"")
	c.slot = slot
	if card == null:
		return c
	match card.target:
		CardData.Target.UNIT, CardData.Target.ALLY_OR_SELF:
			var v: Unit = battle.board.unit_at(hex)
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
	var fills: Array[Face] = battle._cards._fill_sockets(u, card, PackedInt32Array())
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	for i: int in card.sockets.size():
		if fills[i] != null:
			battle._effects._apply_socket(u, card.sockets[i], fills[i], ctx)
	var targets: Array[Unit] = []
	var kick_dir: int = -1
	if p.aimed:
		targets = battle._cards._card_targets(u, card, cmd, ctx, _line_blot(u, card))
		if ctx.error.is_empty():
			kick_dir = battle._movement._kick_direction(u, card, ctx, targets)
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
func _reflected(u: Unit, card: CardData, ctx: Battle.PlayContext, v: Unit) -> int:
	if battle.parries(u, v):
		return v.riposte.parry_damage
	if v.shell <= 0 or v.team == u.team or v.shell_guard == null:
		return 0
	var dmg: int = battle._effects._card_damage(u, card, ctx, v)
	if dmg <= 0 or dmg >= v.shell_guard.break_damage or dmg > v.shell:
		return 0
	return v.shell_guard.reflect_damage

## Whether the card would damage, push or pull ally `v`.
func _harms_ally(u: Unit, card: CardData, ctx: Battle.PlayContext, v: Unit) -> bool:
	if battle.friendly_percent > 0 and battle._effects._card_damage(u, card, ctx, v) > 0:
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
	for it: Intent in battle.intents:
		var owner: Unit = battle.unit(it.owner_id)
		if owner == null or owner.team == u.team:
			continue
		for h: Vector2i in battle.intent_hexes(it):
			out[h] = true
	return out

## What drawback `d` would cost if the card in `slot` were played now
## (core rules 5.8, "Costs nothing when").
func _drawback_cost(u: Unit, card: CardData, slot: int, d: DrawbackData, fills: Array[Face], ctx: Battle.PlayContext, targets: Array[Unit], aimed: bool, kick_dir: int) -> AimPreview.DrawbackCost:
	var c: AimPreview.DrawbackCost = AimPreview.DrawbackCost.new()
	c.data = d
	var h: HeroState = u.hero
	match d.kind:
		DrawbackData.Kind.SPOIL:
			var soon: int = battle.tick + battle.rules.seconds_to_ticks(battle.rules.spoil_free_seconds)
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
				var need: int = battle.rules.seconds_to_ticks(float(d.amount)) * GroupState.SCALE
				var have: int = h.hand.clocks[c.jam_slot].remaining
				if c.jam_slot == slot:
					var pct: int = battle.rules.card_cooldown_percent(h.bag_count(), h.cooldown_percent)
					have = roundi(card.cooldown_seconds * float(battle.rules.tick_rate) * float(pct) / 100.0) * GroupState.SCALE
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
				if v.hp + v.ward + v.rind > battle._effects._card_damage(u, card, ctx, v):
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
		DrawbackData.Kind.BACKFIRE:
			var secs: float = d.fuse_seconds if d.fuse_seconds > 0.0 else battle.rules.backfire_seconds
			c.text = "Backfire %d: %.1f s later, you and adjacent units take %d." % [d.amount, secs, d.amount]
		DrawbackData.Kind.KICK:
			if not aimed or kick_dir < 0:
				c.text = "Kick %d: pushed %d hex%s away from the target." % [d.amount, d.amount, "" if d.amount == 1 else "es"]
			else:
				var from: Vector2i = ctx.lunge_to if ctx.lunge else u.hex
				var kicked: PathForecast = battle._movement.predict_push(u, from, kick_dir, d.amount, null, PathForecast.Source.CARD, u.id)
				c.kick_path = kicked.path
				var hostile: Dictionary[Vector2i, bool] = _hostile_hexes(u)
				c.kick_danger = kicked.has_bump or kicked.canal
				for kh: Vector2i in kicked.path:
					if hostile.has(kh):
						c.kick_danger = true
				c.free = not c.kick_danger
				c.text = "Kick %d: %s." % [d.amount, "you land clear" if c.free else ("you land in the canal" if kicked.canal else ("you hit something behind you" if kicked.has_bump else "you land in a telegraph"))]
	if d.fuse_seconds > 0.0 and d.kind != DrawbackData.Kind.BACKFIRE and not c.text.is_empty():
		c.text = "Fuse %.1f s. %s" % [d.fuse_seconds, c.text]
	return c


## Push and skid paths of every live monster telegraph, in the order the
## Bell resolves them. A later path sees units an earlier one would move.
## Pure.
func telegraph_paths() -> Array[PathForecast]:
	var out: Array[PathForecast] = []
	var ordered: Array[Intent] = []
	ordered.assign(battle.intents)
	ordered.sort_custom(func(a: Intent, b: Intent) -> bool:
		return a.order < b.order if a.declared_tick == b.declared_tick else a.declared_tick < b.declared_tick)
	var shift: PathForecast.Shift = PathForecast.Shift.new()
	for it: Intent in ordered:
		if (it.push <= 0 and it.data.pull <= 0) or not battle.hostile(it):
			continue
		var owner: Unit = battle.unit(it.owner_id)
		if owner == null or not owner.alive or owner.team != Unit.Team.MONSTERS:
			continue
		var aimed: bool = it.data.anchor == IntentData.Anchor.AIMED
		for h: Vector2i in battle.intent_hexes(it):
			var v: Unit = battle._movement._occupant(h, shift)
			if v == null or v == owner or not v.on_board():
				continue
			if it.data.spares_allies and v.team == owner.team:
				continue
			if it.push > 0:
				var dir: int = it.facing if aimed else HexCoord.direction_between(battle._movement.standing(owner, shift), h)
				var bump_credit: int = it.redirected_by if v.team == Unit.Team.MONSTERS else -1
				var f: PathForecast = battle._movement.predict_push(v, h, dir, it.push, shift, PathForecast.Source.ENEMY, bump_credit)
				if not f.empty():
					out.append(f)
					shift.commit(f, v)
			if it.data.pull > 0:
				var pulled: PathForecast = battle.predict_pull(v, owner, it.data.pull, shift, PathForecast.Source.ENEMY)
				if pulled != null and not pulled.empty():
					out.append(pulled)
					shift.commit(pulled, v)
	return out


## Push, pull, Kick and skid paths of playing `slot` at `hex`, in the order
## the card resolves them (a line push moves the far end first). Pure.
func card_paths(u: Unit, slot: int, hex: Vector2i) -> Array[PathForecast]:
	var out: Array[PathForecast] = []
	if u == null or u.hero == null:
		return out
	var t: CardTargeting = card_targeting(u, slot)
	if t.card == null or not t.reason.is_empty() or t.area.is_empty():
		return out
	var card: CardData = t.card
	var cmd: BattleCommand = play_command(u, slot, hex)
	var aimed: bool = false
	match t.pick:
		CardTargeting.Pick.NONE:
			aimed = true
		CardTargeting.Pick.DIRECTION:
			var dir: int = HexCoord.direction_between(u.hex, hex)
			aimed = hex != u.hex and t.valid_hexes.has(hex) and dir < t.area.size()
		_:
			aimed = t.valid_hexes.has(hex)
	if not aimed:
		return out
	var fills: Array[Face] = battle._cards._fill_sockets(u, card, PackedInt32Array())
	var ctx: Battle.PlayContext = Battle.PlayContext.new()
	for i: int in card.sockets.size():
		if fills[i] != null:
			battle._effects._apply_socket(u, card.sockets[i], fills[i], ctx)
	var targets: Array[Unit] = battle._cards._card_targets(u, card, cmd, ctx, _line_blot(u, card))
	if not ctx.error.is_empty():
		return out
	if card.target == CardData.Target.LINE and battle._effects._effect_of(card, EffectData.Kind.PUSH) != null:
		targets.reverse()
	var shift: PathForecast.Shift = PathForecast.Shift.new()
	for v: Unit in targets:
		var parry: bool = battle.parries(u, v)
		for e: EffectData in ctx.extra:
			_forecast_hit(out, shift, e, u, v, ctx, parry, false)
		for e: EffectData in card.effects:
			_forecast_hit(out, shift, e, u, v, ctx, parry, true)
	for e: EffectData in card.effects:
		if e.on_self:
			_forecast_one(out, shift, e, u, u, ctx)
	for e: EffectData in ctx.self_extra:
		_forecast_one(out, shift, e, u, u, ctx)
	var kick_dir: int = battle._movement._kick_direction(u, card, ctx, targets)
	if kick_dir >= 0 and u.on_board():
		for d: DrawbackData in card.drawbacks:
			if d.kind != DrawbackData.Kind.KICK:
				continue
			var from: Vector2i = battle._movement.standing(u, shift)
			if ctx.lunge and from == u.hex:
				from = ctx.lunge_to
			var kicked: PathForecast = battle._movement.predict_push(u, from, kick_dir, d.amount, shift, PathForecast.Source.CARD, u.id)
			if not kicked.empty():
				out.append(kicked)
				shift.commit(kicked, u)
	return out


func _forecast_hit(out: Array[PathForecast], shift: PathForecast.Shift, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext, parry: bool, from_card: bool) -> void:
	if parry and e.kind != EffectData.Kind.PUSH and e.kind != EffectData.Kind.PULL:
		return
	if e.on_self or not target.on_board():
		return
	if (e.monsters_only and target.team == source.team) or (e.allies_only and target.team != source.team):
		return
	if from_card and (e.kind == EffectData.Kind.DAMAGE or e.kind == EffectData.Kind.DAMAGE_FROM_GAUGE or e.kind == EffectData.Kind.STEP_TO_TARGET):
		return
	_forecast_one(out, shift, e, source, target, ctx)


func _forecast_one(out: Array[PathForecast], shift: PathForecast.Shift, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if not battle._effects._effect_applies(e, ctx) or not target.on_board():
		return
	var f: PathForecast = EffectRegistry.forecast(battle, e, source, target, ctx, shift)
	if f == null or f.empty():
		return
	out.append(f)
	shift.commit(f, target)
