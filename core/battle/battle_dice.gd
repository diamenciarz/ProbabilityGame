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
		for gid: StringName in h.group_ids():
			if h.group(gid).advance(speed, t):
				battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, gid)
		for i: int in h.hand.clocks.size():
			if h.hand.clocks[i].advance(speed, t):
				battle._emit(battle.T.COOLDOWN_READY, u.id, -1, i, h.hand.clocks[i].id)
				battle._cards._fill_slot(u, i)
		var i: int = 0
		while i < h.tray.size():
			var f: Face = h.tray[i]
			if f.expires_tick <= t:
				h.tray.remove_at(i)
				h.faces_expired += 1
				battle._emit(battle.T.FACE_EXPIRED, u.id, -1, f.uid, StringName(f.label()))
			else:
				i += 1

func _start_cooldown(u: Unit, g: GroupState, seconds: float) -> void:
	var ticks: int = roundi(seconds * float(battle.rules.tick_rate) * float(u.hero.cooldown_percent) / 100.0)
	g.start(ticks, battle.tick)
	battle._emit(battle.T.COOLDOWN_STARTED, u.id, -1, ticks, g.id)

func _cmd_roll(u: Unit, cmd: BattleCommand) -> void:
	var h: HeroState = u.hero
	if not h.dice_group_ids().has(cmd.group):
		battle._reject(cmd, "not a dice group")
		return
	if h.ghost and cmd.group != &"satchel":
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
		secs *= float(battle.rules.ghost_satchel_cooldown_percent) / 100.0
	_start_cooldown(u, g, secs)
	h.rolls += 1
	h.faces_rolled += rolled.size()
	var labels: PackedStringArray = PackedStringArray()
	for f: Face in rolled:
		labels.append(f.label())
	battle._emit(battle.T.DICE_ROLLED, u.id, -1, rolled.size(), cmd.group, ",".join(labels))
	var counts: Dictionary[String, int] = {}
	for f: Face in rolled:
		var k: String = f.match_key(battle.rules.doubles_min_pips)
		if not k.is_empty():
			counts[k] = counts.get(k, 0) + 1
	for f: Face in rolled:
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
		battle._emit(battle.T.JACKPOT, u.id, -1, battle.rules.jackpot_stars, cmd.group)
		_add_stars(u, battle.rules.jackpot_stars)
		g.reset(battle.tick)
		battle._emit(battle.T.COOLDOWN_READY, u.id, -1, 0, cmd.group)
	elif best == 2:
		battle._emit(battle.T.DOUBLES, u.id, -1, battle.rules.doubles_stars, cmd.group)
		_add_stars(u, battle.rules.doubles_stars)

func _roll_die(die: DiceData, element: StringName, loaded: bool) -> Face:
	var f: Face = Face.from_token(die.faces[die.roll_index(battle.rng)], element)
	if loaded:
		var second: Face = Face.from_token(die.faces[die.roll_index(battle.rng)], element)
		if second.worth() > f.worth():
			f = second
	f.die = die
	f.die_element = element
	return f

func _crack(u: Unit, g: GroupState, f: Face) -> void:
	var gauge: GaugeData = u.hero.class_data.gauge
	if gauge != null and gauge.per_crack > 0:
		battle._gain_gauge(u, gauge.per_crack)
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
