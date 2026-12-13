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


## A face that came from a bag has left the Tray. The reload starts at zero pending.
func _note_face_left(u: Unit, f: Face) -> void:
	if u.hero == null or f.source_group == &"" or not u.hero.is_bag(f.source_group):
		return
	var g: GroupState = u.hero.group(f.source_group)
	if g == null or not g.holding or g.pending_faces <= 0:
		return
	g.pending_faces -= 1
	if g.pending_faces == 0:
		_begin_bag_reload(u, g)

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
	_roll_group(u, cmd.group)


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
			var dg: DiceGroupData = h.dice_group_data(gid)
			if dg == null or dg.dice.is_empty() or not h.group(gid).is_ready():
				continue
			_roll_group(u, gid)


func _roll_group(u: Unit, gid: StringName) -> void:
	var h: HeroState = u.hero
	var g: GroupState = h.group(gid)
	var dg: DiceGroupData = h.dice_group_data(gid)
	var rolled: Array[Face] = []
	for i: int in dg.dice.size():
		var att: StringName = dg.attunement(i)
		rolled.append(_roll_die(dg.dice[i], att, g.load_next and i == 0))
	for i: int in g.extra_dice.size():
		rolled.append(_roll_die(g.extra_dice[i], g.extra_elements[i], false))
	g.extra_dice.clear()
	g.extra_elements.clear()
	g.load_next = false
	var bag: bool = h.is_bag(gid)
	if not bag:
		_start_cooldown(u, g, dg.cooldown_seconds)
	h.rolls += 1
	h.faces_rolled += rolled.size()
	var labels: PackedStringArray = PackedStringArray()
	for f: Face in rolled:
		labels.append(f.label())
	battle._emit(battle.T.DICE_ROLLED, u.id, -1, rolled.size(), gid, ",".join(labels))
	var counts: Dictionary[String, int] = {}
	for f: Face in rolled:
		var k: String = f.match_key(battle.rules.doubles_min_pips)
		if not k.is_empty():
			counts[k] = counts.get(k, 0) + 1
	for f: Face in rolled:
		f.source_group = gid
		if f.kind == Face.Kind.BLANK and h.blanks_are_cracks:
			f.kind = Face.Kind.CRACK
		match f.kind:
			Face.Kind.BLANK:
				battle._emit(battle.T.FACE_DISCARDED, u.id, -1, 0, &"blank")
			Face.Kind.CRACK:
				_crack(u, g, f)
			_:
				_add_face(u, f)
	var best: int = 0
	for k: String in counts:
		best = maxi(best, counts[k])
	if best >= 3:
		battle._emit(battle.T.JACKPOT, u.id, -1, battle.rules.jackpot_stars, gid)
		_add_stars(u, battle.rules.jackpot_stars)
		if bag:
			if g.jackpot_bell != battle.bell_index:
				g.skip_reload = true
				g.jackpot_bell = battle.bell_index
		else:
			g.reset(battle.tick)
			battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, gid)
	elif best == 2:
		battle._emit(battle.T.DOUBLES, u.id, -1, battle.rules.doubles_stars, gid)
		_add_stars(u, battle.rules.doubles_stars)
	if bag:
		var pending: int = 0
		for f: Face in h.tray:
			if f.source_group == gid:
				pending += 1
		g.pending_faces = pending
		if pending == 0:
			_begin_bag_reload(u, g)
		else:
			g.begin_hold(battle.tick)

func _roll_die(die: DiceData, element: StringName, loaded: bool) -> Face:
	var f: Face = Face.from_token(die.faces[die.roll_index(battle.rng)], element)
	if loaded:
		var second: Face = Face.from_token(die.faces[die.roll_index(battle.rng)], element)
		if second.worth() > f.worth():
			f = second
	f.die = die
	f.die_element = element
	return f

## Backlash from a card effect, capped per hero per Bell when `cap` is positive.
func apply_capped_backlash(u: Unit, amount: int, cap: int) -> void:
	if u.hero == null or amount <= 0:
		return
	var h: HeroState = u.hero
	if h.backlash_bell != battle.bell_index:
		h.backlash_bell = battle.bell_index
		h.backlash_hp = 0
	var room: int = amount
	if cap > 0:
		room = mini(amount, maxi(0, cap - h.backlash_hp))
	if room <= 0:
		return
	h.backlash_hp += room
	battle._emit(battle.T.BACKLASH, u.id, u.id, room, &"flip")
	battle._deal_damage(u, u, room, -1, false, &"backlash")


func _crack(u: Unit, g: GroupState, f: Face) -> void:
	var gauge: GaugeData = u.hero.class_data.gauge
	if gauge != null and gauge.per_crack > 0:
		battle._gain_gauge(u, gauge.per_crack)
	var data: ClassData = u.hero.class_data
	if data.crack_debt:
		if data.crack_debt_time:
			var penalty: int = battle.rules.seconds_to_ticks(battle.rules.backlash_cooldown_seconds)
			g.add_ticks(penalty, battle.tick)
		if data.crack_debt_hp:
			battle._emit(battle.T.BACKLASH, u.id, u.id, battle.backlash_damage, g.id)
			battle._deal_damage(u, u, battle.backlash_damage, -1, false, &"backlash")
		_add_face(u, f)
		return
	if gauge != null and gauge.cracks_skip_backlash:
		if gauge.cracks_stay_in_tray:
			_add_face(u, f)
		else:
			battle._emit(battle.T.FACE_DISCARDED, u.id, -1, 0, &"crack")
		return
	var extra: int = battle.rules.seconds_to_ticks(battle.rules.backlash_cooldown_seconds)
	g.add_ticks(extra, battle.tick)
	battle._emit(battle.T.BACKLASH, u.id, u.id, battle.backlash_damage, g.id)
	battle._deal_damage(u, u, battle.backlash_damage, -1, false, &"backlash")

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

func _add_stars(u: Unit, count: int) -> void:
	if u.hero == null or u.hero.downed or u.hero.ghost:
		return
	for i: int in count:
		var f: Face = Face.new()
		f.kind = Face.Kind.STAR
		_add_face(u, f)

func _spend_face(u: Unit, f: Face) -> void:
	u.hero.tray.erase(f)
	_note_face_left(u, f)
	battle._emit(battle.T.FACE_SPENT, u.id, -1, f.uid, StringName(f.label()))

func _cmd_tap(u: Unit, cmd: BattleCommand) -> void:
	var f: Face = u.hero.find_face(cmd.face_uid)
	if f == null:
		battle._reject(cmd, "no such face")
		return
	var as_kind: Face.Kind = f.kind
	if f.kind == Face.Kind.STAR:
		as_kind = cmd.star_as
	if as_kind == Face.Kind.MOTION and u.hero.class_data.move != null:
		battle._movement._cmd_move(u, cmd, f)
	elif as_kind == Face.Kind.MOTION:
		if not battle._movement._can_step_to(u, cmd.target_hex):
			battle._reject(cmd, "blocked")
			return
		_spend_face(u, f)
		battle._interrupt_channel(u)
		battle._movement._move(u, cmd.target_hex)
	elif as_kind == Face.Kind.WARD:
		_spend_face(u, f)
		battle._damage._gain_ward(u, battle.rules.ward_tap)
	else:
		battle._reject(cmd, "face cannot be tapped")
