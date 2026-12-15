class_name BattleDice
extends RefCounted
## Rolls, taps, Tray faces and cooldown clocks.

var battle: Battle


func _init(p_battle: Battle) -> void:
	battle = p_battle


func _advance_clocks(t: int) -> void:
	for u: Unit in battle.units:
		if u.hero == null or not u.alive or u.hero.downed:
			continue
		var h: HeroState = u.hero
		var speed: int = GroupState.SCALE + u.status_sum(&"cooldown_speed_percent")
		var refund: int = 0
		for gid: StringName in h.group_ids():
			var g: GroupState = h.group(gid)
			var before: int = g.remaining
			if g.advance(speed, t):
				battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, gid)
			refund += battle._dice._speed_extra(before, g.remaining)
		for gid: StringName in h.dice_group_ids():
			var dg_state: GroupState = h.group(gid)
			if dg_state.reroll_tick >= 0 and dg_state.reroll_tick <= t:
				_reroll_blanks(u, gid)
		for i: int in h.hand.clocks.size():
			var clock: GroupState = h.hand.clocks[i]
			var before_clock: int = clock.remaining
			if clock.advance(speed, t):
				battle._emit(battle.T.COOLDOWN_READY, u.id, -1, i, clock.id)
				battle._cards._fill_slot(u, i)
			refund += battle._dice._speed_extra(before_clock, clock.remaining)
		battle._dice._log_speed_refund(u, refund)
		for k: int in h.socketed.size():
			var held: Face = h.socketed[k]
			if held != null and held.expires_tick <= t:
				h.socketed[k] = null
				h.faces_expired += 1
				_note_face_left(u, held)
				battle._emit(battle.T.FACE_EXPIRED, u.id, -1, held.uid, StringName(held.label()))
		if h.socket_slot >= 0 and (h.socket_slot >= h.hand.slots.size() or h.hand.slots[h.socket_slot] == null or not h.hand.clocks[h.socket_slot].is_ready()):
			battle._cards._return_socketed(u)
		var i: int = 0
		while i < h.tray.size():
			var f: Face = h.tray[i]
			if f.expires_tick <= t:
				h.tray.remove_at(i)
				h.faces_expired += 1
				_note_face_left(u, f)
				battle._emit(battle.T.FACE_EXPIRED, u.id, -1, f.uid, StringName(f.label()))
			else:
				i += 1

## Hundredths of a tick removed beyond a normal (100%) tick.
func _speed_extra(before: int, after: int) -> int:
	if before <= 0:
		return 0
	return maxi(before - after - mini(before, GroupState.SCALE), 0)


## Logs cooldown time a speed status gave back, split by source card.
## `extra` is hundredths of a tick. Clocks themselves are unchanged.
func _log_speed_refund(u: Unit, extra: int) -> void:
	if extra <= 0:
		return
	var sources: Array[Battle.Share] = []
	var weight: int = 0
	for inst: StatusInstance in u.statuses.values():
		var percent: int = inst.data.cooldown_speed_percent
		if percent <= 0:
			continue
		weight += percent
		sources.append(Battle.Share.new(inst.source_id, inst.source_card, percent))
	if weight <= 0:
		return
	var left: int = extra
	for i: int in sources.size():
		var part: int = left
		if i < sources.size() - 1:
			part = extra * sources[i].amount / weight
			left -= part
		if part <= 0:
			continue
		var ev: BattleEvent = battle._emit(battle.T.COOLDOWN_REFUND, u.id, -1, part)
		ev.source_card = sources[i].card
		ev.source_hero = battle._damage._credit_unit(sources[i].credit)


## `percent` replaces the hero's cooldown percent. Cards pass the bag-adjusted percent
## so hand slots slow down and dice groups do not.
func _start_cooldown(u: Unit, g: GroupState, seconds: float, percent: int = -1) -> void:
	var pct: int = u.hero.cooldown_percent if percent < 0 else percent
	var ticks: int = roundi(seconds * float(battle.rules.tick_rate) * float(pct) / 100.0)
	g.start(ticks, battle.tick)
	battle._emit(battle.T.COOLDOWN_STARTED, u.id, -1, ticks, g.id)


## The bag's last face has left, or the roll put nothing in the Tray.
## A Jackpot flagged for this Bell skips the reload once.
func _begin_bag_reload(u: Unit, g: GroupState) -> void:
	var extra: int = g.remaining
	var skip: bool = g.skip_reload
	var dg: DiceGroupData = u.hero.dice_group_data(g.id)
	var secs: float = dg.reload_seconds(battle.rules) if dg != null else BagPrice.reload_seconds(battle.rules, 1)
	if u.hero.ghost:
		secs *= float(battle.rules.ghost_satchel_cooldown_percent) / 100.0
	if skip:
		g.skip_reload = false
		g.holding = false
		g.pending_faces = 0
		g.remaining = 0
		g.ready_since = battle.tick
		battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, g.id)
		return
	_start_cooldown(u, g, secs)
	if extra > 0:
		g.remaining += extra
		g.ready_since = -1


## A face from a dice group's roll has left the Tray. Once the roll is spent,
## its waiting Blanks reroll; once none wait, a bag starts its reload.
func _note_face_left(u: Unit, f: Face) -> void:
	if u.hero == null or f.source_group == &"" or not u.hero.groups.has(f.source_group):
		return
	var g: GroupState = u.hero.group(f.source_group)
	if g == null or g.pending_faces <= 0:
		return
	g.pending_faces -= 1
	if g.pending_faces > 0:
		return
	_roll_spent(u, f.source_group)


## Every face of the group's latest roll is spent: tumble the waiting Blanks,
## or start a bag's reload.
func _roll_spent(u: Unit, gid: StringName) -> void:
	var g: GroupState = u.hero.group(gid)
	if not g.waiting.is_empty():
		if g.reroll_tick < 0:
			g.reroll_tick = battle.tick + maxi(battle.rules.seconds_to_ticks(battle.rules.blank_reroll_seconds), 1)
		return
	if u.hero.is_bag(gid) and g.holding:
		_begin_bag_reload(u, g)

## Whether a ready dice group rolls by itself now (dice rules 4.1). A Ghost's
## class group does not roll; a bag holding faces or Blanks is not ready.
func _rolls_now(h: HeroState, gid: StringName) -> bool:
	if h.ghost and not h.is_bag(gid):
		return false
	var dg: DiceGroupData = h.dice_group_data(gid)
	return dg != null and not dg.dice.is_empty()


func _cmd_roll(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	if battle.rules.auto_roll_dice:
		battle._reject(cmd, "dice roll themselves")
		return
	if not h.dice_group_ids().has(cmd.group):
		battle._reject(cmd, "not a dice group")
		return
	if h.ghost and not h.is_bag(cmd.group):
		battle._reject(cmd, "ghost")
		return
	var g: GroupState = h.group(cmd.group)
	if not g.is_ready():
		battle._reject(cmd, "cooldown")
		return
	var dg: DiceGroupData = h.dice_group_data(cmd.group)
	if dg == null or dg.dice.is_empty():
		battle._reject(cmd, "no dice")
		return
	battle._interrupt_channel(u)
	roll_group(u, cmd.group)


## Auto-roll (dice.md section 4.1): every dice group that is ready rolls at
## once (a bag is ready only after its last face has left and its reload
## has run). Runs after the clocks and before player commands each tick, so
## a card played on the same tick already sees the new faces. Rolling is
## not an action: it never interrupts a revive channel and ignores Taken Hold.
func auto_roll() -> void:
	for u: Unit in battle.units:
		if u.hero == null or not u.alive or u.hero.downed:
			continue
		var h: HeroState = u.hero
		for gid: StringName in h.dice_group_ids():
			if h.ghost and not h.is_bag(gid):
				continue
			if h.group(gid).is_ready() and _rolls_now(h, gid):
				roll_group(u, gid)


## Rolls a dice group now: every die lands, Blanks wait on their die, identical
## bright faces weld (Doubles, Jackpot) and the rest go to the Tray.
func roll_group(u: Unit, gid: StringName) -> void:
	var h: HeroState = u.hero
	var g: GroupState = h.group(gid)
	var dg: DiceGroupData = h.dice_group_data(gid)
	var dice: Array[DiceData] = dg.dice.duplicate()
	dice.append_array(g.extra_dice)
	g.extra_dice.clear()
	var loaded: bool = g.load_next
	g.load_next = false
	# A class group's new roll replaces Blanks still waiting from the last one.
	g.waiting.clear()
	g.reroll_tick = -1
	var bag: bool = h.is_bag(gid)
	if not bag:
		_start_cooldown(u, g, dg.cooldown_seconds)
	var rolled: Array[Face] = []
	var script: PackedStringArray = g.scripted_faces
	g.scripted_faces = PackedStringArray()
	for i: int in dice.size():
		if i < script.size():
			var sf: Face = Face.from_label(script[i])
			sf.die = dice[i]
			rolled.append(sf)
		else:
			rolled.append(_roll_die(u, dice[i], loaded and i == 0))
	h.rolls += 1
	h.faces_rolled += rolled.size()
	_emit_roll(u, gid, rolled)
	var landed: Array[Face] = []
	for f: Face in rolled:
		if f.is_blank():
			landed.append(f)
	var best: int = _weld(rolled)
	for f: Face in rolled:
		if not landed.has(f):
			landed.append(f)
	_land(u, gid, landed)
	if best >= 3:
		battle._emit(battle.T.JACKPOT, u.id, -1, best, gid)
		# Once per Bell: a bag skips its next reload, a class group resets. The
		# class group rolls by itself when ready, so without the cap a group of
		# identical dice would roll again every tick.
		if g.jackpot_bell != battle.bell_index:
			g.jackpot_bell = battle.bell_index
			if bag:
				g.skip_reload = true
			else:
				g.reset(battle.tick)
				battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, gid)
	elif best == 2:
		battle._emit(battle.T.DOUBLES, u.id, -1, best, gid)
	if bag:
		g.begin_hold(battle.tick)
	if g.pending_faces == 0:
		_roll_spent(u, gid)


## Welds identical bright faces of one roll (dice rules 4.5). Welded faces
## leave `rolled`; the survivor carries every symbol. Returns the most faces
## welded into one (0 or 1 when none).
func _weld(rolled: Array[Face]) -> int:
	var groups: Dictionary[String, Array] = {}
	var order: Array[String] = []
	for f: Face in rolled:
		var k: String = f.match_key(battle.rules.bright_count_min)
		if k.is_empty():
			continue
		if not groups.has(k):
			groups[k] = []
			order.append(k)
		groups[k].append(f)
	var best: int = 0
	for k: String in order:
		var same: Array = groups[k]
		best = maxi(best, same.size())
		if same.size() < 2:
			continue
		var keep: Face = same[0]
		for j: int in range(1, same.size()):
			var other: Face = same[j]
			keep.weld(other)
			rolled.erase(other)
	return best


## Rolled faces go in: Blanks wait on their die, the rest join the Tray as
## this roll's pending faces.
func _land(u: Unit, gid: StringName, faces: Array[Face]) -> void:
	var g: GroupState = u.hero.group(gid)
	g.pending_faces = 0
	for f: Face in faces:
		if f.is_blank():
			g.waiting.append(f.die)
			battle._emit(battle.T.FACE_DISCARDED, u.id, -1, 0, &"blank")
			continue
		f.source_group = gid
		_add_face(u, f)
	var pending: int = 0
	for f: Face in u.hero.tray:
		if f.source_group == gid:
			pending += 1
	g.pending_faces = pending


## The group's waiting Blanks have tumbled: each die rolls again. Blanks that
## land again wait for this reroll to be spent (Interest: a face that lands
## gains 1 of its first symbol).
## Rerolls every Blank waiting on `gid` now. `source_card` names the card that
## forced it (Riddle the Grate), so the roll is credited to that card.
func _reroll_blanks(u: Unit, gid: StringName, source_card: StringName = &"") -> void:
	var g: GroupState = u.hero.group(gid)
	g.reroll_tick = -1
	var dice: Array[DiceData] = g.waiting.duplicate()
	g.waiting.clear()
	if dice.is_empty():
		return
	var rolled: Array[Face] = []
	for d: DiceData in dice:
		var f: Face = _roll_die(u, d, false)
		if not f.is_blank() and u.hero.class_data.blank_interest:
			_add_interest(f)
		rolled.append(f)
	_emit_roll(u, gid, rolled).source_card = source_card
	_land(u, gid, rolled)
	if g.pending_faces == 0:
		_roll_spent(u, gid)


## Interest (the Underwriter): +1 of the face's first symbol.
func _add_interest(f: Face) -> void:
	for k: StringName in Face.ALL:
		if f.has(k):
			f.symbols[k] += 1
			return


func _emit_roll(u: Unit, gid: StringName, rolled: Array[Face]) -> BattleEvent:
	var labels: PackedStringArray = PackedStringArray()
	for f: Face in rolled:
		labels.append(f.label())
	return battle._emit(battle.T.DICE_ROLLED, u.id, -1, rolled.size(), gid, ",".join(labels))


## One die lands. Load rolls it twice and keeps the face with more symbols.
## Bad Luck turns the die's last face into a Blank.
func _roll_die(u: Unit, die: DiceData, loaded: bool) -> Face:
	var f: Face = _land_face(u, die)
	if loaded:
		var second: Face = _land_face(u, die)
		if second.total() > f.total():
			f = second
	return f


func _land_face(u: Unit, die: DiceData) -> Face:
	var i: int = die.roll_index(battle.hero_rng)
	if u.hero.last_face_blank and i == die.faces.size() - 1:
		var b: Face = Face.new()
		b.die = die
		return b
	return die.make_face(i)


func _add_face(u: Unit, f: Face) -> void:
	var h: HeroState = u.hero
	f.uid = battle._next_uid
	battle._next_uid += 1
	f.added_tick = battle.tick
	f.expires_tick = battle.tick + battle.face_life_ticks
	while h.tray.size() >= h.tray_size:
		var old: Face = h.tray.pop_front()
		h.faces_expired += 1
		_note_face_left(u, old)
		battle._emit(battle.T.FACE_DISCARDED, u.id, -1, old.uid, &"overflow")
	h.tray.append(f)
	battle._emit(battle.T.FACE_ADDED, u.id, -1, f.uid, StringName(f.label()))


## Puts `count` new faces carrying `force` Force in the hero's Tray (Turnabout).
func add_force_faces(u: Unit, count: int, force: int) -> void:
	if u.hero == null or u.hero.downed or u.hero.ghost:
		return
	for i: int in count:
		_add_face(u, Face.of(Face.FORCE, force))


func _spend_face(u: Unit, f: Face) -> void:
	u.hero.tray.erase(f)
	_note_face_left(u, f)
	battle._emit(battle.T.FACE_SPENT, u.id, -1, f.uid, StringName(f.label()))


# --- Basic uses (dice rules 1.1) ---------------------------------------------

## A face clicked with no card selected: every symbol on it takes its basic
## use. A Motion face makes the class Move (Step); `cmd.group` "move" points a
## Spring face at the Move instead of the locked hand slot with most time left.
func _cmd_tap(u: Unit, cmd: BattleCommand) -> void:
	var f: Face = u.hero.find_face(cmd.face_uid)
	if f == null:
		battle._reject(cmd, "no such face")
		return
	if f.has(Face.MOTION):
		if u.hero.class_data.move != null:
			# The Move spends the face, then the face's other symbols act.
			var before: int = u.hero.tray.size()
			battle._movement._cmd_move(u, cmd, f)
			if u.hero.tray.size() < before:
				_other_basic_uses(u, f, cmd, Face.MOTION)
			return
		if not battle._movement._can_step_to(u, cmd.target_hex):
			battle._reject(cmd, "blocked")
			return
		_spend_face(u, f)
		battle._interrupt_channel(u)
		battle._movement._move(u, cmd.target_hex)
		_other_basic_uses(u, f, cmd, Face.MOTION)
		return
	_spend_face(u, f)
	_other_basic_uses(u, f, cmd, &"")


func _other_basic_uses(u: Unit, f: Face, cmd: BattleCommand, skip: StringName) -> void:
	for k: StringName in Face.ALL:
		if k != skip and f.has(k):
			_basic_use(u, k, f.count(k), cmd)


func _basic_use(u: Unit, symbol_id: StringName, n: int, cmd: BattleCommand) -> void:
	var sd: SymbolData = battle.rules.symbol(symbol_id)
	if sd == null:
		return
	var amount: int = roundi(sd.basic_amount * float(n))
	match sd.basic_use:
		SymbolData.BasicUse.CHARGE:
			var cap: int = sd.basic_cap if sd.basic_cap > 0 else 1000000
			u.hero.charge = mini(u.hero.charge + amount, cap)
			battle._emit(battle.T.CHARGE, u.id, -1, u.hero.charge)
		SymbolData.BasicUse.COVER:
			battle._damage._gain_ward(u, amount)
		SymbolData.BasicUse.WIND:
			_wind(u, sd.basic_amount * float(n), cmd.group == &"move")
		SymbolData.BasicUse.HAUL:
			var m: Unit = _nearest_monster(u, sd.basic_range, false)
			if m != null:
				battle._movement._pull(m, u, amount)
		SymbolData.BasicUse.SPARK:
			var m: Unit = _nearest_monster(u, sd.basic_range, false)
			if m != null:
				battle._deal_damage(u, m, amount, u.id, false, &"spark")
		SymbolData.BasicUse.STAND_IN:
			var best: Unit = null
			for a: Unit in battle.heroes():
				if a.on_board() and HexCoord.distance_v(u.hex, a.hex) <= sd.basic_range and (best == null or a.hp < best.hp):
					best = a
			if best != null:
				battle._damage._gain_ward(best, amount)
		SymbolData.BasicUse.PICK:
			var m: Unit = _nearest_monster(u, sd.basic_range, true)
			if m != null:
				battle._damage.pick_guards(m)


## Wind: `seconds` off the Move, or off the locked hand slot with the most time left.
func _wind(u: Unit, seconds: float, on_move: bool) -> void:
	var ticks: int = battle.rules.seconds_to_ticks(seconds)
	var h: HeroState = u.hero
	if on_move:
		if h.groups.has(&"move") and h.group(&"move").cut_ticks(ticks, battle.tick):
			battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, &"move")
		return
	var best: int = -1
	for i: int in h.hand.clocks.size():
		var c: GroupState = h.hand.clocks[i]
		if c.remaining > 0 and (best < 0 or c.remaining > h.hand.clocks[best].remaining):
			best = i
	if best >= 0 and h.hand.clocks[best].cut_ticks(ticks, battle.tick):
		battle._emit(battle.T.COOLDOWN_READY, u.id, -1, best, h.hand.clocks[best].id)
		battle._cards._fill_slot(u, best)


## Nearest monster within `reach` (lowest id on a tie); `guarded` wants one in Riposte or with a Barnacle shell.
func _nearest_monster(u: Unit, reach: int, guarded: bool) -> Unit:
	var best: Unit = null
	var best_d: int = 0
	for m: Unit in battle.monsters():
		if not m.on_board():
			continue
		if guarded and not battle._damage.is_guarded(m):
			continue
		var d: int = HexCoord.distance_v(u.hex, m.hex)
		if d > reach:
			continue
		if best == null or d < best_d or (d == best_d and m.id < best.id):
			best = m
			best_d = d
	return best


# --- Collateral (the Underwriter) --------------------------------------------

## Holds up to `count` of `u`'s oldest Tray faces as Collateral: they leave
## the Tray and stop draining until the next Bell. Returns how many were held.
func hold_collateral(u: Unit, count: int) -> int:
	if u.hero == null:
		return 0
	var held: int = 0
	while held < count and not u.hero.tray.is_empty():
		var f: Face = u.hero.tray.pop_front()
		_note_face_left(u, f)
		f.source_group = &""
		u.hero.escrow.append(f)
		held += 1
		battle._emit(battle.T.FACE_SPENT, u.id, -1, f.uid, StringName(f.label()))
	return held


## At the Bell, every held face returns to its Tray with 1 more of its first
## symbol and a full lifetime. A full Tray drops its oldest face as usual.
func return_collateral() -> void:
	for u: Unit in battle.heroes():
		var h: HeroState = u.hero
		if h.escrow.is_empty():
			continue
		var back: Array[Face] = h.escrow.duplicate()
		h.escrow.clear()
		if h.ghost:
			continue
		for f: Face in back:
			_add_interest(f)
			_add_face(u, f)
