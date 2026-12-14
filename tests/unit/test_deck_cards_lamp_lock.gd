extends GutTest
## The Lamplighter and Lockkeeper deck cards (docs/classes/lamplighter.md,
## docs/classes/lockkeeper.md) and the engine pieces they brought: lamp lines,
## cards aimed through a lamp, Carry the Flame, Tow Rope, the canal cost,
## Oilskins and Gas Curfew at the Bell. Through the real card data.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _lamp() -> SummonData:
	return load("res://data/summons/lamp.tres") as SummonData


## One hero at (0, 0) holding `cards` (the first `heroes` start at the
## fixture's spawns), at tick 1, with a far monster to keep the fight running.
func _battle(cards: Array[CardData], heroes: int = 1, canal: Array[Vector2i] = []) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		var held: Array[CardData] = []
		if i == 0:
			held = cards
		classes.append(BF.hero_class(held, [], 0, null, 30))
	var a: ArenaData = BF.arena(6)
	a.canal = canal
	var b: Battle = BF.make(classes, 1, a)
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	return b


func _run_seconds(b: Battle, seconds: float) -> void:
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(seconds))


func _play(b: Battle, u: Unit, id: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, dir: int = 0, faces: Array[Face] = []) -> void:
	var cmd: BattleCommand = BattleCommand.play(0, u.id, id, target, hex, dir)
	if not faces.is_empty():
		var uids: PackedInt32Array = PackedInt32Array()
		for f: Face in faces:
			uids.append(f.uid if f != null else -1)
		cmd.face_uids = uids
	BF.act(b, cmd)


func _rejected(b: Battle) -> String:
	var e: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	return e.detail if e != null else ""


func _played(b: Battle, id: StringName) -> bool:
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.CARD_PLAYED):
		if e.key == id:
			return true
	return false


# --- Lamp lines -----------------------------------------------------------------

func test_lamp_lines_run_between_lamps_and_from_the_player() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	b.spawn_summon(u, _lamp(), Vector2i(3, -3))
	var with_her: Array[CardAnchors.Line] = CardAnchors.lines(b, u, &"lamp", true, 6)
	var lamps_only: Array[CardAnchors.Line] = CardAnchors.lines(b, u, &"lamp", false, 6)
	assert_eq(with_her.size(), 3, "her to each lamp, and lamp to lamp")
	assert_eq(lamps_only.size(), 1)
	assert_eq(lamps_only[0].hexes, [Vector2i(3, -1), Vector2i(3, -2)] as Array[Vector2i], "the hexes between, ends left out")


func test_a_wall_breaks_a_lamp_line_and_a_unit_does_not() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	b.spawn_monster(BF.enemy(10), Vector2i(1, 0))
	assert_eq(CardAnchors.lines(b, u, &"lamp", true, 6).size(), 1, "a unit on the line does not break it")
	b.board.set_cell(Vector2i(2, 0), Board.Cell.WALL)
	assert_eq(CardAnchors.lines(b, u, &"lamp", true, 6).size(), 0, "a wall does")


func test_arc_the_wick_needs_a_lamp_line() -> void:
	var b: Battle = _battle([_card("arc_the_wick")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"arc_the_wick", -1, Vector2i(1, 0))
	assert_eq(_rejected(b), "no lamp line")


func test_arc_the_wick_burns_every_unit_on_the_line_and_exposes_monsters() -> void:
	var b: Battle = _battle([_card("arc_the_wick")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.spawn_summon(u, _lamp(), Vector2i(-4, 0))
	b.board.place(ally, Vector2i(-1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(-3, 0))
	var ally_hp: int = ally.hp
	_play(b, u, &"arc_the_wick", -1, Vector2i(-2, 0))
	assert_eq(m.hp, 19, "1 damage")
	assert_true(m.has_status(&"exposed"), "Gaslight")
	assert_eq(ally.hp, ally_hp - 1, "an ally on the line is burnt too")


func test_arc_the_wick_ward_spares_allies_on_the_line() -> void:
	var b: Battle = _battle([_card("arc_the_wick")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.spawn_summon(u, _lamp(), Vector2i(-4, 0))
	b.board.place(ally, Vector2i(-1, 0))
	var ally_hp: int = ally.hp
	var w: Face = BF.face(b, u, "ward_1")
	_play(b, u, &"arc_the_wick", -1, Vector2i(-2, 0), 0, [null, w])
	assert_eq(ally.hp, ally_hp, "spared")
	assert_eq(u.ward, 3, "3 Ward per Ward")


func test_a_fourth_lamp_puts_out_the_oldest() -> void:
	var b: Battle = _battle([_card("light_a_lamp")])
	var u: Unit = b.heroes()[0]
	var first: Unit = b.spawn_summon(u, _lamp(), Vector2i(2, 0))
	b.spawn_summon(u, _lamp(), Vector2i(0, 2))
	b.spawn_summon(u, _lamp(), Vector2i(-2, 2))
	_play(b, u, &"light_a_lamp", -1, Vector2i(1, -1))
	assert_true(_played(b, &"light_a_lamp"), "not refused at the cap")
	assert_false(first.alive, "the oldest lamp goes out")
	assert_eq(CardAnchors.own(b, u, &"lamp").size(), 3)


func test_pilot_flame_widens_the_lamp_landing_damage() -> void:
	var b: Battle = _battle([_card("pilot_flame"), _card("light_a_lamp")])
	var u: Unit = b.heroes()[0]
	var far: Unit = b.spawn_monster(BF.enemy(10), Vector2i(4, 0))
	_play(b, u, &"pilot_flame", u.id)
	_play(b, u, &"light_a_lamp", -1, Vector2i(2, 0))
	assert_eq(far.hp, 9, "2 hexes from the new lamp is in reach under Pilot Flame")


# --- Lamp-anchored cards --------------------------------------------------------

func test_long_wick_flares_round_the_lamp_after_its_fuse() -> void:
	var b: Battle = _battle([_card("long_wick")])
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(4, 0))
	var f: Face = BF.face(b, u, "force_2")
	_play(b, u, &"long_wick", lamp.id, lamp.hex, 0, [f])
	assert_eq(m.hp, 20, "nothing until the Fuse ends")
	_run_seconds(b, 3.1)
	assert_eq(m.hp, 16, "2 damage, +1 per Force on the open [F] 2+")
	assert_eq(m.stacks(&"pressure"), 3, "Steam, and 2 more Pressure")
	assert_eq(lamp.hp, lamp.max_hp, "the lamp itself is not in the ring")


func test_long_wick_needs_one_of_her_lamps() -> void:
	var b: Battle = _battle([_card("long_wick")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 0))
	_play(b, u, &"long_wick", m.id, m.hex)
	assert_ne(_rejected(b), "", "a monster is not a lamp")


func test_gas_main_blasts_the_line_between_two_lamps_with_its_spark() -> void:
	var b: Battle = _battle([_card("gas_main")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(0, -3))
	b.spawn_summon(u, _lamp(), Vector2i(5, -3))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, -3))
	var f: Face = BF.face(b, u, "force_1")
	_play(b, u, &"gas_main", -1, Vector2i(3, -3), 0, [f])
	assert_eq(m.hp, 20, "the gas waits")
	_run_seconds(b, 5.1)
	assert_eq(m.hp, 15, "5 damage with the spark in")
	assert_true(m.has_status(&"exposed"))


func test_gas_main_without_a_spark_gutters() -> void:
	var b: Battle = _battle([_card("gas_main")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(1, -3))
	b.spawn_summon(u, _lamp(), Vector2i(4, -3))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, -3))
	_play(b, u, &"gas_main", -1, Vector2i(3, -3))
	_run_seconds(b, 5.1)
	assert_eq(m.hp, 20, "no spark, no blast")
	assert_false(BF.events_of(b, BattleEvent.Type.FUSE_GUTTERED).is_empty())


func test_gas_main_needs_two_lamps_not_her() -> void:
	var b: Battle = _battle([_card("gas_main")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	_play(b, u, &"gas_main", -1, Vector2i(1, 0))
	assert_eq(_rejected(b), "no lamp line", "her own line to a lamp does not count")


func test_will_o_the_wick_fires_from_beside_a_lamp() -> void:
	var b: Battle = _battle([_card("will_o_the_wick")])
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, _lamp(), Vector2i(0, -3))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(3, -3))
	_play(b, u, &"will_o_the_wick", lamp.id, Vector2i.ZERO, 0)
	var launched: BattleEvent = BF.last_of(b, BattleEvent.Type.PROJECTILE_LAUNCHED)
	assert_not_null(launched)
	assert_eq(launched.hex, Vector2i(1, -3), "the muzzle is the hex beside the lamp")
	_run_seconds(b, 6.0)
	assert_eq(m.hp, 18, "2 damage on the first unit in its way")
	assert_true(m.has_status(&"exposed"))


func test_will_o_the_wick_motion_gives_a_head_start() -> void:
	var b: Battle = _battle([_card("will_o_the_wick")])
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, _lamp(), Vector2i(0, -3))
	var mo: Face = BF.face(b, u, "motion_1")
	_play(b, u, &"will_o_the_wick", lamp.id, Vector2i.ZERO, 0, [null, mo])
	assert_eq(BF.last_of(b, BattleEvent.Type.PROJECTILE_LAUNCHED).hex, Vector2i(2, -3), "1 hex further per Motion")
	assert_eq(u.hero.steps_ready, 1, "and a Step")


func test_carry_the_flame_moves_the_lamp_and_hits_round_its_new_hex() -> void:
	var b: Battle = _battle([_card("carry_the_flame")])
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, _lamp(), Vector2i(1, 0))
	lamp.hp = 2
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(-3, 0))
	var w: Face = BF.face(b, u, "ward_1")
	_play(b, u, &"carry_the_flame", lamp.id, Vector2i(-2, 0), 0, [null, w])
	assert_eq(lamp.hex, Vector2i(-2, 0), "planted on the new hex")
	assert_eq(m.hp, 19, "1 damage as it lands")
	assert_true(m.has_status(&"exposed"))
	assert_eq(lamp.hp, 6, "4 HP per Ward")


func test_carry_the_flame_needs_a_lamp_within_2() -> void:
	var b: Battle = _battle([_card("carry_the_flame")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	_play(b, u, &"carry_the_flame", -1, Vector2i(-1, 0))
	assert_eq(_rejected(b), "no lamp in reach")


func test_mantle_glare_hits_monsters_round_the_lamp_and_wards_allies() -> void:
	var b: Battle = _battle([_card("mantle_glare")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var lamp: Unit = b.spawn_summon(u, _lamp(), Vector2i(-3, 2))
	var near: Unit = b.spawn_monster(BF.enemy(20), Vector2i(-4, 4))
	var far: Unit = b.spawn_monster(BF.enemy(20), Vector2i(-3, 5))
	var w: Face = BF.face(b, u, "ward_1")
	var ally_hp: int = ally.hp
	_play(b, u, &"mantle_glare", lamp.id, lamp.hex, 0, [null, w])
	assert_eq(near.hp, 19, "1 damage within 2 of the lamp")
	assert_true(near.has_status(&"exposed"))
	assert_eq(far.hp, 20, "3 away is out of the glare")
	assert_eq(ally.hp, ally_hp, "the glare hurts monsters only")
	assert_eq(ally.ward, 3, "an ally within 2 gains 3 Ward per Ward")


func test_gas_curfew_needs_two_lamps() -> void:
	var b: Battle = _battle([_card("gas_curfew")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(3, 0))
	_play(b, u, &"gas_curfew", u.id)
	assert_eq(_rejected(b), "needs 2 lamps")


func test_gas_curfew_burns_monsters_on_lamp_lines_at_each_bell() -> void:
	var b: Battle = _battle([_card("gas_curfew")])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _lamp(), Vector2i(0, -3))
	b.spawn_summon(u, _lamp(), Vector2i(5, -3))
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, -3))
	var f: Face = BF.face(b, u, "force_1")
	_play(b, u, &"gas_curfew", u.id, Vector2i.ZERO, 0, [f])
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(m.hp, 18, "1 damage +1 per Force")
	assert_eq(m.stacks(&"pressure"), 1, "1 Pressure")
	assert_true(m.has_status(&"exposed"), "[F]: Exposed too")


# --- Glass Chimney ----------------------------------------------------------------

func test_glass_chimney_gives_more_ward_beside_a_lamp() -> void:
	var b: Battle = _battle([_card("glass_chimney")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	_play(b, u, &"glass_chimney", ally.id, ally.hex)
	assert_eq(ally.ward, 3)
	var b2: Battle = _battle([_card("glass_chimney")])
	var u2: Unit = b2.heroes()[0]
	b2.spawn_summon(u2, _lamp(), Vector2i(1, 0))
	_play(b2, u2, &"glass_chimney", u2.id, u2.hex)
	assert_eq(u2.ward, 5, "5 Ward beside one of her lamps")


# --- Lockkeeper -----------------------------------------------------------------

func test_floodgate_hook_pushes_the_unit_its_chosen_way_after_the_fuse() -> void:
	var b: Battle = _battle([_card("floodgate_hook")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 0))
	_play(b, u, &"floodgate_hook", m.id, m.hex, 2)
	assert_eq(m.hex, Vector2i(2, 0), "the chain waits")
	_run_seconds(b, 3.1)
	assert_eq(m.hex, Vector2i(2, -2), "2 hexes in direction 2, not away from her")


func test_floodgate_hook_open_force_corrodes() -> void:
	var b: Battle = _battle([_card("floodgate_hook")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 0))
	var f: Face = BF.face(b, u, "force_2")
	_play(b, u, &"floodgate_hook", m.id, m.hex, 0, [f])
	_run_seconds(b, 3.1)
	assert_true(m.has_status(&"corroded"))


func test_sluice_timer_pushes_the_line_then_she_falls_back() -> void:
	var b: Battle = _battle([_card("sluice_timer")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 0))
	_play(b, u, &"sluice_timer", -1, Vector2i.ZERO, 0)
	assert_eq(u.hex, Vector2i(0, 0), "no Fall Back when it is lit")
	_run_seconds(b, 4.1)
	assert_eq(m.hex, Vector2i(4, 0), "pushed 2 along the line")
	assert_eq(m.hp, 18, "1 damage per hex moved")
	assert_eq(u.hex, Vector2i(-1, 0), "then she falls back 1, straight back")


func test_drift_log_rams_the_first_unit_and_pushes_it_along_the_line() -> void:
	var b: Battle = _battle([_card("drift_log")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(3, 0))
	_play(b, u, &"drift_log", -1, Vector2i.ZERO, 0)
	assert_eq(u.hex, Vector2i(-1, 0), "she pushes off the log: Fall Back 1")
	_run_seconds(b, 7.5)
	assert_eq(m.hp, 19, "1 damage")
	assert_eq(m.hex, Vector2i(5, 0), "pushed 2 along the line")
	assert_true(m.has_status(&"salted"))


func test_quant_pole_pushes_a_monster_hard_and_an_ally_unharmed() -> void:
	var b: Battle = _battle([_card("quant_pole")], 2)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	_play(b, u, &"quant_pole", m.id, m.hex)
	assert_eq(m.hex, Vector2i(3, 0), "2 hexes away from her")
	assert_eq(m.hp, 18, "1 damage per hex moved")
	assert_true(m.has_status(&"corroded"))
	var b2: Battle = _battle([_card("quant_pole")], 2)
	var u2: Unit = b2.heroes()[0]
	var ally2: Unit = b2.heroes()[1]
	b2.board.place(ally2, Vector2i(0, 1))
	var hp: int = ally2.hp
	_play(b2, u2, &"quant_pole", ally2.id, ally2.hex)
	assert_eq(ally2.hex, Vector2i(0, 3))
	assert_eq(ally2.hp, hp, "an ally takes no damage")


func test_quant_pole_needs_a_straight_line() -> void:
	var b: Battle = _battle([_card("quant_pole")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(1, 1))
	_play(b, u, &"quant_pole", m.id, m.hex)
	assert_eq(_rejected(b), "not in line")


func test_tow_rope_hauls_a_monster_in_and_wards_her() -> void:
	var b: Battle = _battle([_card("tow_rope")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(4, 0))
	var w: Face = BF.face(b, u, "ward_1")
	_play(b, u, &"tow_rope", m.id, m.hex, 0, [null, w])
	assert_eq(m.hex, Vector2i(1, 0), "3 hexes towards her")
	assert_eq(m.hp, 17, "1 damage per hex moved")
	assert_true(m.has_status(&"salted"))
	assert_eq(u.ward, 3, "she gains the Ward when she pulls a monster")


func test_tow_rope_never_leaves_an_ally_in_the_canal() -> void:
	var b: Battle = _battle([_card("tow_rope")], 2, [Vector2i(1, 0), Vector2i(2, 0)])
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(4, 0))
	var hp: int = ally.hp
	_play(b, u, &"tow_rope", ally.id, ally.hex)
	assert_eq(ally.hex, Vector2i(3, 0), "stops short of the canal")
	assert_eq(ally.hp, hp, "an ally takes no damage")


func test_bow_wave_needs_her_in_the_canal() -> void:
	var b: Battle = _battle([_card("bow_wave")])
	var u: Unit = b.heroes()[0]
	b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	_play(b, u, &"bow_wave", u.id)
	assert_eq(_rejected(b), "not in the canal")


func test_bow_wave_shoves_everyone_beside_her() -> void:
	var b: Battle = _battle([_card("bow_wave")], 1, [Vector2i(0, 0)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	_play(b, u, &"bow_wave", u.id)
	assert_eq(m.hex, Vector2i(2, 0), "1 directly away")
	assert_eq(m.hp, 19, "1 damage per hex moved")
	assert_true(m.has_status(&"salted"))


func test_oilskins_cut_hits_only_by_the_canal_and_ward_her_in_it() -> void:
	var b: Battle = _battle([_card("oilskins")], 1, [Vector2i(1, 0)])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"oilskins", u.id)
	assert_true(u.has_status(&"oilskins"))
	var hp: int = u.hp
	b._deal_damage(null, u, 3, -1, false, &"test")
	assert_eq(u.hp, hp - 2, "1 less beside the canal")
	b.board.place(u, Vector2i(-3, 0))
	hp = u.hp
	b._deal_damage(null, u, 3, -1, false, &"test")
	assert_eq(u.hp, hp - 3, "full damage away from it")
	b.board.place(u, Vector2i(1, 0))
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.ward, 2, "2 Ward at a Bell she ends in the canal")


func test_every_new_card_is_in_its_class_deck() -> void:
	var lamp_ids: Array[String] = ["light_a_lamp", "arc_the_wick", "pilot_flame", "long_wick", "gas_main", "will_o_the_wick", "carry_the_flame", "mantle_glare", "gas_curfew", "glass_chimney"]
	var lock_ids: Array[String] = ["open_the_sluice", "high_water", "rusted_lock_gate", "floodgate_hook", "sluice_timer", "drift_log", "quant_pole", "tow_rope", "bow_wave", "oilskins"]
	for pair: Array in [["lamplighter", lamp_ids], ["lockkeeper", lock_ids]]:
		var c: ClassData = load("res://data/classes/%s.tres" % pair[0]) as ClassData
		var have: Array[String] = []
		for card: CardData in c.keepsakes + c.deck:
			if not have.has(String(card.id)):
				have.append(String(card.id))
		have.sort()
		var want: Array[String] = []
		want.assign(pair[1])
		want.sort()
		assert_eq(have, want, String(pair[0]))
		assert_eq(c.deck.size(), (want.size() - c.keepsakes.size()) * 2, "two copies of each drawn card")
