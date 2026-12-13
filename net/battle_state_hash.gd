class_name BattleStateHash
extends RefCounted
## SHA-256 of a canonical battle snapshot.
##
## The same state produces the same hex string on every run and every peer.
## Snapshot version is the first line (`v1`).

const SNAPSHOT_VERSION: String = "v1"


static func of(battle: Battle) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(snapshot(battle).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func snapshot(battle: Battle) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append(SNAPSHOT_VERSION)
	_clock(lines, battle)
	_counters(lines, battle)
	_setup(lines, battle)
	_board(lines, battle)
	_units(lines, battle)
	_intents(lines, battle)
	_fuses(lines, battle)
	_spawns(lines, battle, battle._spawn_queue, "spawn")
	_spawns(lines, battle, battle._bubbling, "bubble")
	_pending(lines, battle)
	_private(lines, battle)
	_events(lines, battle)
	return "\n".join(lines)


static func _clock(lines: PackedStringArray, battle: Battle) -> void:
	lines.append("tick %d" % battle.tick)
	lines.append("paused %s" % _yn(battle.clock.paused))
	lines.append("tick_rate %d" % battle.clock.tick_rate)
	lines.append("rng_seed %d" % battle.rng.get_seed())
	lines.append("rng_state %d" % battle.rng.get_state())


static func _counters(lines: PackedStringArray, battle: Battle) -> void:
	lines.append("ended %s" % _yn(battle.ended))
	lines.append("outcome %s" % _esc(battle.outcome))
	lines.append("bell_index %d" % battle.bell_index)
	lines.append("next_bell %d" % battle.next_bell_tick)
	lines.append("half_bell %d" % battle.half_bell_tick)
	lines.append("last_bell %d" % battle.last_bell_tick)
	lines.append("resume %d" % battle.resume_countdown)
	lines.append("paused_steps %d" % battle.paused_steps)
	lines.append("bell_ticks %d" % battle.bell_ticks)
	lines.append("half_ticks %d" % battle.half_ticks)
	lines.append("face_life %d" % battle.face_life_ticks)
	lines.append("backlash %d" % battle.backlash_damage)
	lines.append("friendly %d" % battle.friendly_percent)
	lines.append("no_harmful %s" % _yn(battle.no_harmful_ally_status))
	lines.append("no_revive %s" % _yn(battle.no_revive))
	lines.append("revive_ticks %d" % battle.revive_ticks)
	lines.append("revive_hp %d" % battle.revive_hp)
	lines.append("undamaged_heal %d" % battle.undamaged_heal)
	lines.append("wellsprings %d" % battle.wellspring_count)
	lines.append("intent_bonus %d" % battle.intent_damage_bonus)
	lines.append("max_ticks %d" % battle.max_ticks)
	lines.append("threat %d" % battle.threat_budget)
	lines.append("party_at_start %d" % battle.party_at_start)
	lines.append("reward %d" % battle.reward_percent)
	lines.append("monster_damage %d" % battle.monster_damage_dealt)
	lines.append("killed %d" % battle.monsters_killed)
	lines.append("buildings_start %d" % battle.buildings_at_start)
	lines.append("buildings_fallen %d" % battle.buildings_fallen)
	lines.append("fled %d" % battle.monsters_fled)
	lines.append("wave %d %d %d" % [battle.wave_index, battle.wave_start_bell, battle.wave_roster])
	lines.append("sealed %s" % _yn(battle.wellsprings_sealed))
	lines.append("combos %d %d" % [battle.combos_fired, battle.combos_fizzled])
	lines.append("skids %d %d" % [battle.skids, battle.skid_collisions])


static func _setup(lines: PackedStringArray, battle: Battle) -> void:
	var setup: BattleSetup = battle.setup
	lines.append("rules %s" % _rid(setup.rules))
	lines.append("encounter %s" % _rid(setup.encounter))
	lines.append("seed %d" % setup.rng_seed)
	lines.append("fathom %d" % setup.fathom)
	lines.append("host_player %d" % setup.host_player_id)
	for m: ModifierData in setup.modifiers:
		lines.append("modifier %s" % _rid(m))
	for hs: HeroSetup in setup.heroes:
		lines.append("hero_setup %s %d" % [_rid(hs.class_data), hs.player_id])


static func _board(lines: PackedStringArray, battle: Battle) -> void:
	var board: Board = battle.board
	lines.append("arena %s" % _rid(board.arena))
	for h: Vector2i in board.hexes():
		lines.append("cell %s %d" % [_hex(h), int(board.cell(h))])
	for h: Vector2i in _hex_keys(board.terrain):
		var bells: int = int(_lookup(board.terrain_bells, h))
		var data: StatusData = _lookup(board.terrain, h) as StatusData
		lines.append("terrain %s %s %d" % [_hex(h), _rid(data), bells])
	for h: Vector2i in _hex_keys(board.butter):
		lines.append("butter %s %d %d %s %d" % [
			_hex(h),
			int(_lookup(board.butter, h)),
			int(_lookup(board.butter_owner, h)),
			_esc(String(_lookup(board.butter_card, h))),
			int(_lookup(board.butter_order, h)),
		])
	for h: Vector2i in _hex_keys(board.flood):
		lines.append("flood %s %d" % [_hex(h), int(_lookup(board.flood, h))])
	for h: Vector2i in _hex_keys(board.building_hp):
		lines.append("building %s %d %d" % [
			_hex(h),
			int(_lookup(board.building_hp, h)),
			int(_lookup(board.building_max_hp, h)),
		])


static func _units(lines: PackedStringArray, battle: Battle) -> void:
	for u: Unit in battle.units:
		lines.append(_row([
			"unit", u.id, int(u.team), int(u.kind), _esc(String(u.name)), _hex(u.hex),
			u.hp, u.max_hp, u.ward, u.rind, _yn(u.alive),
			_yn(u.canal_born), _yn(u.canal_bound), _yn(u.push_immune), _yn(u.canal_walker),
			u.move, _yn(u.damaged_since_bell), u.owner_id, u.link_id, u.bump_stacks,
			u.enrage, u.last_snap_bell, u.phase_index, u.facing, u.shell, u.wave,
			_rid(u.riposte), _rid(u.shell_guard),
			_esc(String(u.summon_card)), _esc(String(u.summon_element)), u.bells_left,
			_rid(u.enemy), _rid(u.summon), _yn(u.alternate_next), _yn(u.riposte_due),
			_esc(String(u.routine.id) if u.routine != null else ""), u.routine_step, u.routine_waits,
			u.routine_target_id, u.routine_facing, _hex(u.routine_centre), _yn(u.routine_has_centre),
			u.routine_order, _esc(String(u.last_routine_id)), u.routine_intent_uid,
			_yn(u.retreated_last_step),
		]))
		for key: String in _name_keys(u.statuses):
			var inst: StatusInstance = _lookup(u.statuses, StringName(key)) as StatusInstance
			lines.append("status %d %s %d %d %d %d %s %d %s %s" % [
				u.id, _esc(key), inst.stacks, inst.bells_left, inst.order,
				inst.source_id, _esc(String(inst.source_card)), inst.partner_id,
				_int_list(inst.stack_credits), _names(inst.stack_cards),
			])
		if u.hero != null:
			_hero(lines, u)


static func _hero(lines: PackedStringArray, u: Unit) -> void:
	var h: HeroState = u.hero
	lines.append(_row([
		"hero", u.id, _rid(h.class_data), h.player_id, h.gauge, h.tray_size, h.cooldown_percent,
		_yn(h.blanks_are_cracks), _yn(h.downed), _yn(h.ghost), h.bleed_bells,
		_yn(h.last_breath), h.turnabout_this_bell, h.cracks_spared, h.backlash_bell, h.backlash_hp, h.held_by, h.channel_target, h.channel_end,
		h.volley_start, _ints_join(h.volley_units), h.volley_count,
		h.damage_dealt, h.support_damage, h.damage_taken, h.healing_done,
		h.cards_played, h.answers, h.volleys, h.moves, h.spoiled, h.jams,
		h.volley_bonus_cards, h.volley_bonus_damage, h.staggered, h.braced,
		h.parried, h.guard_damage_taken, h.rolls, h.faces_rolled, h.faces_expired,
		h.times_downed, h.canal_swims,
	]))
	for gid: String in _name_keys(h.groups):
		lines.append("group %d %s" % [u.id, _group(h.group(StringName(gid)))])
	for key: String in _name_keys(h.card_stats):
		lines.append("card_stat %d %s %s" % [u.id, _esc(key), _variant_list(_lookup(h.card_stats, StringName(key)))])
	for rec: HeroState.RiteRecord in h.rites:
		lines.append("rite %d %s %s %s %s" % [
			u.id, _esc(String(rec.card_id)), _esc(String(rec.status_id)),
			_ints_join(rec.target_ids), _ints_join(rec.summon_ids),
		])
	for f: Face in h.tray:
		lines.append("face %d %d %d %d %s %s %s %d %d %s" % [
			u.id, f.uid, int(f.kind), f.pips, _esc(String(f.element)),
			_rid(f.die), _esc(String(f.die_element)), f.added_tick, f.expires_tick,
			_esc(String(f.source_group)),
		])
	var hand: CardHand = h.hand
	lines.append("hand %d %d" % [u.id, hand.draws])
	for i: int in hand.slots.size():
		var card: CardData = hand.slots[i]
		var keep: CardData = hand.keepsake_of[i]
		lines.append("slot %d %d %s %s %s" % [u.id, i, _rid(card), _rid(keep), _group(hand.clocks[i])])
	lines.append("pile %d %s" % [u.id, _cards(hand.pile)])
	lines.append("discard %d %s" % [u.id, _cards(hand.discard)])


static func _intents(lines: PackedStringArray, battle: Battle) -> void:
	for it: Intent in battle.intents:
		var marked: PackedStringArray = PackedStringArray()
		for h: Vector2i in it.marked_hexes:
			marked.append(_hex(h))
		lines.append(_row([
			"intent", it.uid, it.owner_id, _rid(it.data), it.order, it.declared_tick,
			it.declared_bell, it.due_bell, _yn(it.snap), it.facing, ",".join(marked),
			it.damage, it.push, _yn(it.lulled), it.redirected_by,
			_esc(String(it.redirect_card)), it.bonus_vs_monsters, it.reward_stars, _yn(it.canal),
			_esc(String(it.routine_id)), it.routine_step, it.routine_steps, _hex(it.leap_hex),
			it.due_tick, _ints_join(it.strike_facings), it.self_hit_percent, _yn(it.answered),
		]))


static func _fuses(lines: PackedStringArray, battle: Battle) -> void:
	var book: BattleFuses = battle._fuses
	if book.live.is_empty() and book.next_id == 1 and book.next_order == 0:
		return
	lines.append("fuse_seq %d %d" % [book.next_id, book.next_order])
	for f: Fuse in book.live:
		var hexes: PackedStringArray = PackedStringArray()
		for h: Vector2i in book.area_hexes(f):
			hexes.append(_hex(h))
		var dues: PackedStringArray = PackedStringArray()
		for i: int in f.drawback_due.size():
			dues.append("%d:%s" % [f.drawback_due[i], _yn(f.drawback_paid[i])])
		lines.append(_row([
			"fuse", f.id, f.order, f.caster_id, _rid(f.card), f.lit_tick, f.resolve_tick,
			int(f.anchor), f.clung_id, _yn(f.effects_done), ",".join(hexes), ",".join(dues),
		]))


static func _spawns(lines: PackedStringArray, _battle: Battle, queue: Array[Battle.Spawn], label: String) -> void:
	for s: Battle.Spawn in queue:
		lines.append("%s %d %s %s %d" % [label, s.bell, _rid(s.enemy), _hex(s.hex), s.wave])


static func _pending(lines: PackedStringArray, battle: Battle) -> void:
	for c: BattleCommand in battle._pending:
		lines.append("pending %s" % _cmd(c))


static func _private(lines: PackedStringArray, battle: Battle) -> void:
	lines.append("seq %d" % battle._seq)
	lines.append("next_id %d" % battle._next_id)
	lines.append("next_uid %d" % battle._next_uid)
	lines.append("status_order %d" % battle._status_order)
	lines.append("order_counter %d" % battle._order_counter)
	lines.append("ws_cursor %d" % battle._ws_cursor)
	lines.append("butter_seq %d" % battle._butter_seq)
	lines.append("add_shares %s" % _int_list(battle._add_shares))
	var hits: PackedStringArray = PackedStringArray()
	for id: int in _int_keys(battle._last_card_hit):
		var at: Vector2i = _lookup(battle._last_card_hit, id) as Vector2i
		hits.append("%d@%s" % [id, _hex(at)])
	lines.append("last_hits %s" % ",".join(hits))
	lines.append("card_in_play %s" % _esc(String(battle._card_in_play)))
	lines.append("card_override %s" % _esc(String(battle._card_override)))
	lines.append("card_hero %d" % _hero_unit(battle, battle._card_hero))
	lines.append("resolved_indirect %s" % _yn(battle._resolved_indirect))
	lines.append("sharing %s" % _yn(battle._sharing))
	lines.append("vent %s" % _rid(battle._vent_status))
	lines.append("primer %s" % _primer(battle._combo_primer))
	lines.append("by_id %s" % _int_list(_int_keys(battle._by_id)))


static func _events(lines: PackedStringArray, battle: Battle) -> void:
	var logged: Array[BattleEvent] = []
	for e: BattleEvent in battle.events:
		# The +1 pop, the answered notice and the chill notice are presentation.
		# The answered flag and the Chilled status are hashed with the units.
		if e.type == BattleEvent.Type.ANSWER_TRIGGERED or e.type == BattleEvent.Type.TELEGRAPH_ANSWERED or e.type == BattleEvent.Type.CHILL_APPLIED:
			continue
		logged.append(e)
	lines.append("events %d" % logged.size())
	for e: BattleEvent in logged:
		var hexes: PackedStringArray = PackedStringArray()
		for h: Vector2i in e.hexes:
			hexes.append(_hex(h))
		lines.append("event %d %d %d %d %d %s %s %s %s %d %s %s" % [
			int(e.type), e.tick, e.actor, e.target, e.amount, _esc(String(e.key)),
			_hex(e.hex), ",".join(hexes), _esc(e.detail), e.source_hero,
			_esc(String(e.source_card)), _shares(e),
		])


static func _cmd(c: BattleCommand) -> String:
	var faces: PackedStringArray = PackedStringArray()
	for uid: int in c.face_uids:
		faces.append(str(uid))
	return "%d %d %d %d %s %s %d %d %s %d %s %d %d %d %d" % [
		int(c.type), c.tick, c.actor_id, c.seq, _esc(String(c.group)), _esc(String(c.card_id)),
		c.slot, c.target_id, _hex(c.target_hex), c.direction, ",".join(faces),
		c.face_uid, int(c.star_as), c.option, c.player_id,
	]


static func _group(g: GroupState) -> String:
	var dice: PackedStringArray = PackedStringArray()
	for d: DiceData in g.extra_dice:
		dice.append(_rid(d))
	return "%s %d %d %d %d %s %s %s %s %s %d %d %s" % [
		_esc(String(g.id)), g.remaining, g.ready_since, g.idle_ticks, g.uses,
		_yn(g.load_next), ",".join(dice), _names(g.extra_elements), _names(g.exhausted),
		_yn(g.holding), g.pending_faces, g.jackpot_bell, _yn(g.skip_reload),
	]


static func _shares(e: BattleEvent) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for share: Dictionary in e.shares:
		var hero: int = int(share.get("hero", -1))
		var card: String = str(share.get("card", ""))
		var amount: int = int(share.get("amount", 0))
		parts.append("%d:%s:%d" % [hero, _esc(card), amount])
	return "|".join(parts)


static func _primer(rows: Array[Array]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for row: Array in rows:
		var cells: PackedStringArray = PackedStringArray()
		for cell: Variant in row:
			cells.append(_cell(cell))
		parts.append(",".join(cells))
	return ";".join(parts)


static func _cell(v: Variant) -> String:
	if v is int or v is float or v is bool or v is String or v is StringName:
		return _esc(str(v))
	return "?"


static func _hero_unit(battle: Battle, h: HeroState) -> int:
	if h == null:
		return -1
	for u: Unit in battle.units:
		if u.hero == h:
			return u.id
	return -1


static func _hex_keys(d: Variant) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	if not (d is Dictionary):
		return keys
	for item: Variant in (d as Dictionary).keys():
		keys.append(item as Vector2i)
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.x == b.x:
			return a.y < b.y
		return a.x < b.x)
	return keys


static func _int_keys(d: Variant) -> Array[int]:
	var keys: Array[int] = []
	if not (d is Dictionary):
		return keys
	for item: Variant in (d as Dictionary).keys():
		keys.append(int(item))
	keys.sort()
	return keys


static func _name_keys(d: Variant) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	if not (d is Dictionary):
		return names
	for item: Variant in (d as Dictionary).keys():
		names.append(String(item))
	names.sort()
	return names


static func _lookup(d: Variant, key: Variant) -> Variant:
	return (d as Dictionary).get(key)


static func _rid(res: Resource) -> String:
	if res == null:
		return "-"
	if "id" in res:
		return _esc(String(res.get("id")))
	return "-"


static func _cards(cards: Array[CardData]) -> String:
	var ids: PackedStringArray = PackedStringArray()
	for c: CardData in cards:
		ids.append(_rid(c))
	return ",".join(ids)


static func _names(values: Array[StringName]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for item: StringName in values:
		parts.append(_esc(String(item)))
	return ",".join(parts)


static func _int_list(values: Array[int]) -> String:
	return _ints_join(values)


static func _ints_join(values: Array[int]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for n: int in values:
		parts.append(str(n))
	return ",".join(parts)


static func _variant_list(v: Variant) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if v is Array:
		for item: Variant in (v as Array):
			parts.append(_cell(item))
	return ",".join(parts)


static func _row(parts: Array) -> String:
	var out: PackedStringArray = PackedStringArray()
	for p: Variant in parts:
		out.append(str(p))
	return " ".join(out)


static func _hex(h: Vector2i) -> String:
	return "%d,%d" % [h.x, h.y]


static func _yn(flag: bool) -> String:
	return "1" if flag else "0"


static func _esc(s: String) -> String:
	return s.replace("\\", "\\\\").replace("\n", "\\n").replace(" ", "\\s")
