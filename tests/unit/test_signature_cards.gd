extends GutTest
## Signature cards from docs/classes/overview.md that need their own engine
## support: one test per card, each loading the card from data.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero at (0, 0) holding `cards` as keepsakes, at tick 1, with a far
## monster keeping the fight running.
func _battle(cards: Array[CardData], a: ArenaData = null, hp: int = 20) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards, [], 0, null, hp)], 1, a if a != null else BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


## Plays `id` now, readying its slot first. Extra command fields via `cmd`.
func _play(b: Battle, id: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, dir: int = 0, option: int = 0, leave_empty: bool = false) -> void:
	var u: Unit = b.heroes()[0]
	for i: int in u.hero.hand.slots.size():
		var k: CardData = u.hero.hand.keepsake_of[i]
		if k != null and k.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	var cmd: BattleCommand = BattleCommand.play(0, u.id, id, target, hex, dir)
	cmd.option = option
	if leave_empty:
		cmd.face_uids = PackedInt32Array([-1, -1, -1])
	BF.act(b, cmd)


func _rejected(b: Battle) -> String:
	var e: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	return e.detail if e != null else ""


func _summons(b: Battle, id: StringName) -> Array[Unit]:
	var out: Array[Unit] = []
	for v: Unit in b.units:
		if v.alive and v.summon != null and v.summon.id == id:
			out.append(v)
	return out


# --- Scrap Shepherd ---------------------------------------------------------

func test_whistle_moves_every_lamb_and_bumps() -> void:
	var b: Battle = _battle([_card("whistle"), _card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	_play(b, &"wind_a_lamb", -1, Vector2i(0, 1))
	var lambs: Array[Unit] = _summons(b, &"tin_lamb")
	assert_eq(lambs.size(), 2)
	var wall: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 1))
	_play(b, &"whistle", -1, Vector2i.ZERO, 0)
	assert_eq(lambs[0].hex, Vector2i(3, 0), "moves 2 east")
	assert_eq(lambs[1].hex, Vector2i(1, 1), "runs into the monster after 1")
	assert_eq(lambs[1].hp, 4, "Bump 1 for the hex it could not move")
	assert_eq(wall.hp, 27, "Bump 1 and Whistle's 2 for the lamb Bump")
	assert_eq(u.hero.card_stat(&"whistle")[1], 3, "both credited to Whistle")
	var hp: int = u.hp
	BF.face(b, u, "motion_1")
	_play(b, &"whistle", -1, Vector2i.ZERO, 3)
	assert_eq(lambs[1].hex, Vector2i(-2, 1), "[M]: 3 hexes west")
	assert_eq(lambs[0].hex, Vector2i(1, 0), "stopped by the Shepherd")
	assert_eq(lambs[0].hp, 4)
	assert_eq(u.hp, hp - 1, "a lamb Bump on an ally adds no Whistle damage")


func test_whistle_deals_2_per_lamb_bump() -> void:
	var b: Battle = _battle([_card("whistle"), _card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	_play(b, &"wind_a_lamb", -1, Vector2i(1, -1))
	var wall_a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var wall_b: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, -1))
	_play(b, &"whistle", -1, Vector2i.ZERO, 0)
	assert_eq(wall_a.hp, 27, "Bump 1 (1 hex left) + Whistle 2")
	assert_eq(wall_b.hp, 27, "each lamb Bump deals its own 2")
	assert_eq(u.hero.card_stat(&"whistle")[1], 6)
	var whistle_hits: int = 0
	for e: BattleEvent in b.events:
		if e.type == BattleEvent.Type.DAMAGE and e.key == &"whistle":
			whistle_hits += 1
			assert_eq(e.source_card, &"whistle", "the event names Whistle as its card")
	assert_eq(whistle_hits, 2)


func test_flocking_lambs_nibble_harder_and_ignore_bumps() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("flocking")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.face(b, u, "force_2")
	_play(b, &"flocking")
	assert_true(u.has_status(&"flocking_rust"), "a Force 2 face picks the Corroded 2 version")
	assert_true(u.hero.hand.clocks[0].is_ready(), "no drawback: the other slot stays ready")
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	_play(b, &"wind_a_lamb", -1, Vector2i(0, 1))
	_play(b, &"wind_a_lamb", -1, Vector2i(-1, 0))
	var flocked: Unit = b.board.unit_at(Vector2i(1, 0))
	b._bump(flocked, null, 2, u.id, &"bump")
	assert_eq(flocked.hp, 5, "no Bump damage with 2 lambs side by side")
	var pair: Unit = b.board.unit_at(Vector2i(0, 1))
	b._bump(pair, null, 2, u.id, &"bump")
	assert_eq(pair.hp, 5, "both lambs of the pair are flocked")
	var alone: Unit = b.board.unit_at(Vector2i(-1, 0))
	b._bump(alone, null, 1, u.id, &"bump")
	assert_eq(alone.hp, 4, "a lamb with no lamb beside it still Bumps")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(m.hp, 27, "a lamb beside 1 other nibbles for 3")
	assert_eq(m.stacks(&"corroded"), 1, "Corroded 2 from the nibble, less 1 decay at the Bell")


func test_killed_lamb_drops_one_motion_face() -> void:
	var data: SummonData = load("res://data/summons/tin_lamb.tres") as SummonData
	assert_eq(data.on_death_faces, 1)
	assert_eq(data.on_death_symbol, Face.MOTION)
	assert_eq(data.cap, 5)
	var b: Battle = _battle([_card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	var lamb: Unit = b.board.unit_at(Vector2i(1, 0))
	assert_eq(u.hero.tray.size(), 0, "winding a lamb adds no face")
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b._deal_damage(m, lamb, lamb.hp, m.id, false, &"bite")
	assert_false(lamb.alive)
	assert_eq(u.hero.tray.size(), 1, "the owner gains the face, whoever struck the lamb")
	var f: Face = u.hero.tray[0]
	assert_eq(f.label(), "motion_1")
	assert_null(f.die, "a dropped Motion face has no die")
	assert_eq(f.expires_tick, b.tick + b.face_life_ticks, "it lasts as long as any Tray face")
	assert_eq(BF.last_of(b, BattleEvent.Type.FACE_ADDED).key, &"motion_1")
	var lamb2: Unit = b.spawn_summon(u, data, Vector2i(0, 1))
	b._deal_damage(m, lamb2, lamb2.hp, m.id, false, &"bite")
	assert_eq(u.hero.tray.size(), 2)
	assert_eq(u.hero.tray[1].label(), "motion_1")


func test_full_tray_discards_the_oldest_face_for_a_lamb() -> void:
	var b: Battle = _battle([_card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	var lamb: Unit = b.board.unit_at(Vector2i(1, 0))
	var oldest: Face = BF.face(b, u, "ward_1")
	while u.hero.tray.size() < u.hero.tray_size:
		BF.face(b, u, "force_1")
	b._deal_damage(u, lamb, lamb.hp, u.id, false, &"test")
	assert_null(u.hero.find_face(oldest.uid), "a full Tray discards the oldest face")
	assert_eq(u.hero.tray.size(), u.hero.tray_size)
	assert_eq(u.hero.tray[u.hero.tray.size() - 1].label(), "motion_1")


func test_lamb_timeout_and_other_summons_drop_no_face() -> void:
	var b: Battle = _battle([_card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	var lamb: Unit = b.board.unit_at(Vector2i(1, 0))
	lamb.bells_left = 1
	BF.advance_to(b, b.bell_ticks + 1)
	assert_false(lamb.alive)
	assert_eq(BF.last_of(b, BattleEvent.Type.SUMMON_EXPIRED).target, lamb.id)
	assert_eq(u.hero.tray.size(), 0, "running out of Bells is not a death")
	var wheel: SummonData = load("res://data/summons/cheese_wheel.tres") as SummonData
	assert_eq(wheel.on_death_faces, 0)
	var w: Unit = b.spawn_summon(u, wheel, Vector2i(-1, 0))
	b._deal_damage(u, w, w.hp, u.id, false, &"test")
	assert_false(w.alive)
	assert_eq(u.hero.tray.size(), 0, "a summon without on_death_faces drops nothing")
	var again: Unit = b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(1, 0))
	u.hero.last_breath = false
	b._deal_damage(null, u, u.hp, -1, false, &"test")
	assert_true(u.hero.downed)
	b._deal_damage(null, again, again.hp, -1, false, &"test")
	assert_false(again.alive)
	assert_eq(u.hero.tray.size(), 0, "a downed shepherd gains none")
	u.hero.downed = false
	u.hero.ghost = true
	var ghost_lamb: Unit = b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(1, 0))
	b._deal_damage(null, ghost_lamb, ghost_lamb.hp, -1, false, &"test")
	assert_eq(u.hero.tray.size(), 0, "a ghost shepherd gains none")


func test_spanning_summon_drops_its_death_face_once() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var loaded: SummonData = load("res://data/summons/cheese_wheel.tres") as SummonData
	var data: SummonData = loaded.duplicate() as SummonData
	data.on_death_faces = 1
	data.on_death_symbol = Face.WARD
	assert_eq(loaded.on_death_faces, 0, "the shipped wheel is unchanged")
	var a: Unit = b.spawn_summon(u, data, Vector2i(1, 0))
	var c: Unit = b.spawn_summon(u, data, Vector2i(2, 0))
	a.link_id = c.id
	c.link_id = a.id
	b._deal_damage(u, a, a.hp, u.id, false, &"test")
	assert_false(a.alive)
	assert_false(c.alive)
	assert_eq(u.hero.tray.size(), 1, "a 2-hex object grants the face once")
	assert_eq(u.hero.tray[0].label(), "ward_1", "the symbol comes from the summon")


# --- Bellringer --------------------------------------------------------------

func test_early_bell_rings_the_next_bell_early() -> void:
	var b: Battle = _battle([_card("early_bell"), BF.strike()])
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	var due: int = b.next_bell_tick
	var t: int = b.tick
	_play(b, &"early_bell")
	assert_eq(_rejected(b), "", "no dice needed")
	assert_eq(b.next_bell_tick, due - 60, "2 s sooner")
	assert_true(b._intents.loud_bell, "the moved Bell is a Loud Bell")
	assert_true(u.hero.hand.clocks[1].is_ready(), "no drawback: the next slot stays ready")
	BF.advance_to(b, due - 59)
	assert_eq(b.bell_index, 1)
	assert_false(b._intents.loud_bell, "only one Bell is loud")
	assert_eq(b.next_bell_tick, due - 60 + b.bell_ticks, "Bells continue at the normal interval from that one")
	BF.advance_to(b, b.next_bell_tick - 30)
	t = b.tick
	_play(b, &"early_bell")
	assert_eq(b.next_bell_tick, t + 3, "due within 2 s: it rings at once")


func test_loud_bell_doubles_growth_and_summon_attacks() -> void:
	var b: Battle = _battle([_card("early_bell"), _card("wind_a_lamb")])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var quiet: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-3, 0))
	# Lasts 3 Bells here so Loud growth is still on the monster after the Bell.
	b._apply_status(quiet, b.rules.status(&"knell"), 1, null, 3)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(quiet.stacks(&"knell"), 2, "a normal Bell grows Knell by 1")
	_play(b, &"wind_a_lamb", -1, Vector2i(1, 0))
	_play(b, &"early_bell")
	var hp: int = m.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(quiet.stacks(&"knell"), 3, "a Loud Bell grows it twice (max 3)")
	assert_eq(hp - m.hp, 1 + b.rules.loud_bell_summon_damage, "the lamb's nibble deals +2")


# --- Notary of the Deep ------------------------------------------------------

func test_amend_the_clause_enrages_the_blotted_monster() -> void:
	var b: Battle = _battle([_card("amend_the_clause")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	_play(b, &"amend_the_clause", m.id)
	assert_eq(m.enrage, 3, "Enrage: its next intent deals +3")
	assert_eq(BF.last_of(b, BattleEvent.Type.ENRAGED).target, m.id)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp, "the amended intent misses the Notary")
	assert_eq(m.enrage, 0)


# --- Underwriter -------------------------------------------------------------

func test_adjust_the_odds_flip_set_or_gift() -> void:
	var adjust: CardData = _card("adjust_the_odds")
	assert_eq(adjust.options, PackedStringArray(["flip", "set", "gift"]))
	var b: Battle = BF.make([BF.hero_class([adjust]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var ward: Face = BF.face(b, u, "ward_1")
	_play(b, &"adjust_the_odds", u.id, Vector2i.ZERO, 0, 0, true)
	assert_eq(ward.label(), "spring_1", "Flip: Ward becomes Spring")
	u.hero.tray.clear()
	var gift: Face = BF.face(b, u, "force_1")
	_play(b, &"adjust_the_odds", ally.id, Vector2i.ZERO, 0, 2, true)
	assert_not_null(ally.hero.find_face(gift.uid), "Gift: the face moves to the ally")
	u.hero.tray.clear()
	var low: Face = BF.face(b, u, "force_1")
	low.die = BF.die(["force_1", "blank", "force_3", "motion_1"])
	_play(b, &"adjust_the_odds", u.id, Vector2i.ZERO, 0, 1, true)
	assert_eq(low.label(), "force_3", "Set: the best other face of its die, never a Blank")
	_play(b, &"adjust_the_odds", u.id, Vector2i.ZERO, 0, 3)
	assert_eq(_rejected(b), "no such option")


func test_double_or_nothing_heads_and_tails() -> void:
	var seen_heads: bool = false
	var seen_tails: bool = false
	for seed_value: int in range(1, 30):
		var b: Battle = BF.make([BF.hero_class([_card("double_or_nothing")])], seed_value, BF.arena(6))
		b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
		BF.advance_to(b, 1)
		var u: Unit = b.heroes()[0]
		var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
		var two: Face = BF.face(b, u, "force_2")
		var one: Face = BF.face(b, u, "force_1")
		var three: Face = BF.face(b, u, "force_3")
		var ward: Face = BF.face(b, u, "ward_1")
		_play(b, &"double_or_nothing", u.id)
		var heads: bool = BF.last_of(b, BattleEvent.Type.COIN_TOSSED).amount == 1
		assert_eq(ward.label(), "ward_1", "faces without Force are untouched")
		if heads:
			seen_heads = true
			assert_eq([two.force(), one.force(), three.force()], [3, 2, 3], "+1 Force, max 3")
			assert_eq(m.hp, 30 - 2 * 2, "a monster takes 2 per Force gained")
			assert_eq(u.hp, u.max_hp)
		else:
			seen_tails = true
			assert_eq([two.force(), one.force(), three.force()], [1, 1, 2], "faces with 2+ Force lose 1")
			assert_eq(u.hp, u.max_hp - 2, "tails: Recoil 2")
			assert_eq(m.hp, 30)
		if seen_heads and seen_tails:
			break
	assert_true(seen_heads and seen_tails)


# --- Lockkeeper --------------------------------------------------------------

func _canal_arena() -> ArenaData:
	var a: ArenaData = BF.arena(6)
	for q: int in range(-6, 4):
		a.canal.append(Vector2i(q, 3))
	return a


func test_high_water_floods_and_drowns() -> void:
	var b: Battle = _battle([_card("high_water")], _canal_arena())
	var u: Unit = b.heroes()[0]
	var small: Unit = b.spawn_monster(BF.enemy(5), Vector2i(1, 2))
	var big: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-1, 2))
	_play(b, &"high_water", -1, Vector2i(0, 0))
	assert_eq(_rejected(b), "not beside the canal")
	_play(b, &"high_water", -1, Vector2i(0, 2))
	for h: Vector2i in [Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 2)]:
		assert_eq(b.board.cell(h), Board.Cell.CANAL, "%s floods" % h)
	assert_eq(b.board.flood.size(), 3)
	assert_false(small.alive, "a small monster drowns")
	assert_eq(big.hp, 27, "canal damage")
	assert_eq(b.board.cell(big.hex), Board.Cell.STREET, "climbs out")
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(b.board.cell(Vector2i(0, 2)), Board.Cell.CANAL)
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_eq(b.board.cell(Vector2i(0, 2)), Board.Cell.STREET, "dry after 3 Bells")


func test_high_water_force_floods_five() -> void:
	var b: Battle = _battle([_card("high_water")], _canal_arena())
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "force_2")
	_play(b, &"high_water", -1, Vector2i(0, 2))
	assert_eq(b.board.flood.size(), 5)


func test_rusted_lock_gate_spans_two_hexes_blocks_and_corrodes() -> void:
	var b: Battle = _battle([_card("rusted_lock_gate")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], 5)), Vector2i(3, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	var it: Intent = b.live_intents_of(m)[0]
	assert_true(b.intent_hexes(it).has(Vector2i(0, 0)), "aimed at the hero")
	_play(b, &"rusted_lock_gate", -1, Vector2i(1, 0), 0)
	var gate: Array[Unit] = _summons(b, &"rusted_lock_gate")
	assert_eq(gate.size(), 2, "2 hexes")
	assert_eq(gate[1].hex, Vector2i(1, -1), "the second hex stays beside the Lockkeeper")
	assert_false(b.intent_hexes(it).has(Vector2i(0, 0)), "the gate blocks the line")
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp)
	assert_eq(gate[0].hp, 5, "the gate took the hit")
	assert_eq(gate[1].hp, 5, "one HP pool")
	var pushed: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b._push(pushed, 3, 1, u.id)
	assert_eq(pushed.hp, 28, "Bump 1 + 1 extra")
	assert_eq(pushed.stacks(&"corroded"), 1)
	assert_eq(gate[0].hp, 4)


# --- Lamplighter -------------------------------------------------------------

func test_light_a_lamp_exposes_adjacent_monsters() -> void:
	var b: Battle = _battle([_card("light_a_lamp")])
	var u: Unit = b.heroes()[0]
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	b.lay_butter(u, [Vector2i(2, -1)] as Array[Vector2i])
	_play(b, &"light_a_lamp", -1, Vector2i(2, 0))
	assert_eq(_summons(b, &"lamp").size(), 1)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_true(near.has_status(&"exposed"), "adjacent to the lamp")
	assert_false(far.has_status(&"exposed"))
	assert_false(b.board.butter.has(Vector2i(2, -1)), "the lamp melts adjacent butter")


func test_pilot_flame_widens_lamps_and_adds_pressure() -> void:
	var b: Battle = _battle([_card("light_a_lamp"), _card("pilot_flame")])
	var u: Unit = b.heroes()[0]
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	_play(b, &"light_a_lamp", -1, Vector2i(2, 0))
	_play(b, &"pilot_flame")
	assert_eq(u.hp, u.max_hp - 1, "Recoil 1")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_true(far.has_status(&"exposed"), "radius 2")
	assert_eq(far.stacks(&"pressure"), 1, "+1 Pressure per Bell")


# --- Affineur ----------------------------------------------------------------

func test_roll_out_a_wheel_lands_blocks_and_stays() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel")])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, &"roll_out_a_wheel", -1, Vector2i(1, 0))
	assert_eq(m.hp, 28, "lands for 2 on adjacent monsters")
	assert_eq(b.board.line(Vector2i(0, 0), 0, 4), [Vector2i(1, 0)] as Array[Vector2i], "blocks lines")
	BF.advance_to(b, 1201)
	assert_eq(_summons(b, &"cheese_wheel").size(), 1, "stays until destroyed")


# --- The Half-Drowned --------------------------------------------------------

func _drowned(cards: Array[CardData]) -> Battle:
	var c: ClassData = BF.hero_class(cards)
	c.gauge = (load("res://data/classes/the_half_drowned.tres") as ClassData).gauge
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func test_let_it_in() -> void:
	var b: Battle = _drowned([_card("let_it_in"), BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	u.hp = 10
	_play(b, &"let_it_in")
	assert_eq(u.hero.gauge, 2, "gain 2 Corruption now")
	assert_eq(u.hp, 10, "Let It In leaves HP where it was")
	_play(b, &"strike", m.id)
	assert_eq(m.stacks(&"proving"), 1, "your hits apply 1 Proving")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, 10, "Corruption 2 does not drain, and the rite does not heal")


func test_let_it_in_does_not_heal_beside_the_canal() -> void:
	var a: ArenaData = BF.arena(6)
	a.canal = [Vector2i(0, 1), Vector2i(1, 1)]
	var c: ClassData = BF.hero_class([_card("let_it_in")])
	c.gauge = (load("res://data/classes/the_half_drowned.tres") as ClassData).gauge
	var b: Battle = BF.make([c], 1, a)
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	u.hp = 10
	_play(b, &"let_it_in")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, 10, "standing beside the canal adds no heal")


func test_spore_bloom_marks_a_patch_and_spends_corruption() -> void:
	var b: Battle = _drowned([_card("spore_bloom")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var beside: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var outside: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	b._gain_gauge(u, 4)
	BF.face(b, u, "force_2")
	_play(b, &"spore_bloom", -1, Vector2i(2, 0))
	assert_eq(b._fuses.live.size(), 1, "Fuse 3, Set: the patch waits")
	assert_eq(m.hp, 30, "nothing lands at once")
	assert_eq(u.hero.gauge, 4, "Corruption is spent when it bursts")
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(3.0) + 1)
	assert_eq(u.hero.gauge, 0, "the burst spends all Corruption")
	assert_eq(30 - m.hp, 6, "Proving 3, +2 for 4 Corruption, +1 for a 2-Force face")
	assert_eq(30 - beside.hp, 6, "every monster in the patch")
	assert_eq(outside.hp, 30, "the patch is the aimed hex and the hexes around it")
	assert_false(m.has_status(&"proving"), "Proving is removed")


func test_spore_bloom_hits_a_hero_left_in_the_patch() -> void:
	var b: Battle = _drowned([_card("spore_bloom")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_play(b, &"spore_bloom", -1, Vector2i(1, 0))
	var mark: int = b.events.size()
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(3.0) + 1)
	var own: int = 0
	for i: int in range(mark, b.events.size()):
		var e: BattleEvent = b.events[i]
		if e.type == BattleEvent.Type.DAMAGE and e.target == u.id and e.key == &"effect":
			own += e.amount
	assert_eq(own, 2, "the player standing in the patch takes 2")
	assert_false(m.has_status(&"proving"), "the monster's Proving burst too")


func test_corruption_adds_arts_damage_and_takes_hold() -> void:
	var b: Battle = _drowned([BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b._gain_gauge(u, 4)
	_play(b, &"strike", m.id)
	assert_eq(m.hp, 26, "2 + 1 per 2 Corruption")
	b._gain_gauge(u, 6)
	assert_eq(u.hero.held_by, 0, "at 10 the deep takes hold at the next Bell")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_gt(u.hero.held_by, 0)
	_play(b, &"strike", m.id)
	assert_eq(_rejected(b), "taken hold")
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(m.hp, 20, "its intent hits the nearest unit for 6")
	assert_eq(u.hero.held_by, -1)
	assert_eq(u.hero.gauge, 0)


func test_take_hold_aims_at_enemies_and_skips_allies() -> void:
	var c: ClassData = BF.hero_class([BF.strike(&"strike", 2)])
	c.gauge = (load("res://data/classes/the_half_drowned.tres") as ClassData).gauge
	var b: Battle = BF.make([c, BF.hero_class([BF.strike()])], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(u, Vector2i(0, 0))
	b.board.place(ally, Vector2i(-1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var ally_hp: int = ally.hp
	b._gain_gauge(u, 10)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_gt(u.hero.held_by, 0, "threshold 10 still takes hold")
	b.board.place(ally, Vector2i(1, 0))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(m.hp, 24, "aimed past the nearer ally at the nearest enemy, 6 damage")
	assert_eq(ally.hp, ally_hp, "the ally in the line is not hit")
	assert_eq(u.hero.gauge, 0)
