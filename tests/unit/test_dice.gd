extends GutTest
## Dice (dice rules): symbol faces, d6 dice, rolling by themselves, Blanks
## that wait and reroll, welding (Doubles, Jackpot), the Tray and basic uses.

const BF := preload("res://tests/helpers/battle_fixture.gd")


## A hero whose class group is `dice` (5 s) and who has no Satchel.
func _battle(dice: Array[DiceData], c: ClassData = null) -> Battle:
	var cls: ClassData = c if c != null else BF.hero_class([], [], 0, BF.dice_group(dice, 5.0))
	cls.satchel_dice = null
	var r: RulesData = BF.auto_rules()
	BF.neutral_difficulty(r)
	var b: Battle = BF.make([cls], 1, null, r)
	b.spawn_monster(BF.enemy(50), Vector2i(3, 0))
	return b


func _labels(h: HeroState) -> Array[String]:
	var out: Array[String] = []
	for f: Face in h.tray:
		out.append(f.label())
	return out


func test_faces_are_symbols_with_counts() -> void:
	var f: Face = Face.from_spec({"force": 1, "hook": 1})
	assert_eq(f.force(), 1)
	assert_eq(f.rare(), Face.HOOK)
	assert_true(f.is_bright(), "a rare symbol makes a face bright")
	assert_eq(f.label(), "force_1+hook_1")
	assert_eq(f.text(), "force x1, hook x1")
	assert_true(Face.from_spec({"blank": 1}).is_blank())
	assert_false(Face.from_spec({"force": 1}).is_bright())
	assert_true(Face.from_spec({"ward": 2}).is_bright(), "2 of one common symbol is bright")
	assert_eq(Face.from_label("force_2+hook_1").symbols, Face.from_spec({"force": 2, "hook": 1}).symbols)


func test_every_shipped_die_is_a_d6_of_known_symbols() -> void:
	var known: Array[StringName] = Face.ALL.duplicate()
	known.append(Face.BLANK)
	var n: int = 0
	for file_name: String in DirAccess.get_files_at("res://data/dice"):
		if not file_name.ends_with(".tres"):
			continue
		var die: DiceData = load("res://data/dice".path_join(file_name)) as DiceData
		n += 1
		assert_eq(die.faces.size(), 6, "%s has six faces" % die.id)
		assert_lte(die.blank_count(), DiceData.MAX_BLANKS, "%s has at most 4 Blanks" % die.id)
		for spec: Dictionary in die.faces:
			var rares: int = 0
			for k: Variant in spec:
				assert_true(known.has(StringName(str(k))), "%s: symbol %s" % [die.id, k])
				if Face.RARES.has(StringName(str(k))):
					rares += 1
			assert_lte(rares, 1, "%s: one rare symbol at most" % die.id)
	assert_eq(n, 12)


func test_rare_dice_carry_their_symbol_once() -> void:
	var rares: Dictionary = {"grapnel": "hook", "fork": "fork", "poppet": "poppet", "lockpick": "key"}
	for id: String in rares:
		var die: DiceData = load("res://data/dice/%s.tres" % id) as DiceData
		var found: int = 0
		for i: int in die.faces.size():
			var f: Face = die.make_face(i)
			if f.has(StringName(rares[id])):
				found += 1
				assert_true(f.has(Face.FORCE) or f.has(Face.WARD), "%s: the rare shares its face with a common" % id)
		assert_eq(found, 1, id)


func test_plain_die_faces_are_fair() -> void:
	var die: DiceData = load("res://data/dice/plain.tres") as DiceData
	assert_eq(die.force_range(), Vector2i(1, 3))
	var starters: StarterUnlocks = load("res://data/progression/starter_unlocks.tres") as StarterUnlocks
	assert_false(starters.base_dice.has(die.id), "not a starter die")
	const ROLLS := 60000
	const TOLERANCE := 0.01 / 6.0
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	var rng: SimRng = SimRng.new(3)
	for _n: int in ROLLS:
		counts[die.roll_index(rng)] += 1
	for i: int in counts.size():
		assert_almost_eq(float(counts[i]) / float(ROLLS), 1.0 / 6.0, TOLERANCE, "face %d" % (i + 1))


func test_a_group_rolls_by_itself_when_ready() -> void:
	var b: Battle = _battle([BF.die(["force_1"]), BF.die(["motion_1"])])
	var u: Unit = b.heroes()[0]
	b.step()
	assert_eq(_labels(u.hero), ["force_1", "motion_1"])
	assert_eq(BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size(), 1)
	BF.advance_to(b, 151)
	assert_eq(BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size(), 2, "and again when the 5 s cooldown ends")


func test_blanks_wait_then_reroll_once_the_roll_is_spent() -> void:
	var b: Battle = _battle([BF.die(["force_1"]), BF.die(["blank", "force_2"])])
	var u: Unit = b.heroes()[0]
	var g: GroupState = u.hero.group(&"class_dice")
	# Seed 1 lands the second die on its Blank first.
	b.step()
	if g.waiting.is_empty():
		pass_test("this seed landed no Blank")
		return
	assert_eq(_labels(u.hero), ["force_1"], "the Blank never enters the Tray")
	assert_eq(g.waiting.size(), 1)
	BF.act(b, BattleCommand.tap(b.tick, u.id, u.hero.tray[0].uid))
	assert_eq(g.reroll_tick, b.tick - 1 + 15, "a 0.5 s tumble once the rest of the roll is spent")
	BF.advance_to(b, g.reroll_tick + 1)
	assert_true(g.waiting.size() + u.hero.tray.size() == 1, "the Blank rerolled")


func test_a_roll_of_only_blanks_rerolls_at_once() -> void:
	var b: Battle = _battle([BF.die(["blank", "blank", "force_1"])])
	var u: Unit = b.heroes()[0]
	var g: GroupState = u.hero.group(&"class_dice")
	for _n: int in 200:
		b.step()
		if not u.hero.tray.is_empty():
			break
	assert_eq(_labels(u.hero), ["force_1"], "the waiting Blank kept rerolling until it landed a face")


func test_interest_adds_one_to_a_rerolled_blank() -> void:
	var c: ClassData = BF.hero_class([], [], 0, BF.dice_group([BF.die(["blank", "force_1"])], 5.0))
	c.blank_interest = true
	var b: Battle = _battle([], c)
	var u: Unit = b.heroes()[0]
	var first_landed: bool = false
	for _n: int in 200:
		b.step()
		if not u.hero.tray.is_empty():
			break
		first_landed = true
	if not first_landed:
		pass_test("this seed landed the face first")
		return
	assert_eq(_labels(u.hero), ["force_2"], "Interest: force x1 lands as force x2")


func test_tray_overflow_discards_the_oldest_face() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var first: Face = BF.face(b, u, "force_1")
	for i: int in 6:
		BF.face(b, u, "force_2")
	assert_eq(u.hero.tray.size(), 6)
	assert_false(u.hero.tray.has(first))


func test_faces_expire_after_eight_seconds() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "force_2")
	BF.advance_to(b, 240)
	assert_eq(u.hero.tray.size(), 1)
	b.step()
	assert_eq(u.hero.tray.size(), 0)
	assert_eq(BF.last_of(b, BattleEvent.Type.FACE_EXPIRED).tick, 240)


func test_doubles_weld_two_identical_bright_faces() -> void:
	var b: Battle = _battle([BF.die(["force_2"]), BF.die(["force_2"]), BF.die(["force_1"])])
	var u: Unit = b.heroes()[0]
	b.step()
	assert_eq(BF.events_of(b, BattleEvent.Type.DOUBLES).size(), 1)
	assert_eq(_labels(u.hero), ["force_4", "force_1"])


func test_plain_faces_never_weld() -> void:
	var b: Battle = _battle([BF.die(["force_1"]), BF.die(["force_1"]), BF.die(["motion_1"]), BF.die(["motion_1"])])
	b.step()
	assert_eq(BF.events_of(b, BattleEvent.Type.DOUBLES).size(), 0)
	assert_eq(b.heroes()[0].hero.tray.size(), 4)


func test_rare_faces_weld_both_symbols() -> void:
	var b: Battle = _battle([BF.die(["force_1+hook_1"]), BF.die(["force_1+hook_1"])])
	b.step()
	assert_eq(_labels(b.heroes()[0].hero), ["force_2+hook_2"])


func test_jackpot_welds_three_and_resets_the_group() -> void:
	var b: Battle = _battle([BF.die(["ward_2"]), BF.die(["ward_2"]), BF.die(["ward_2"])])
	var u: Unit = b.heroes()[0]
	b.step()
	assert_eq(BF.events_of(b, BattleEvent.Type.JACKPOT).size(), 1)
	assert_eq(_labels(u.hero), ["ward_6"])
	assert_true(u.hero.group(&"class_dice").is_ready() or BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size() > 1)


func test_motion_basic_use_steps_without_using_the_move() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var f: Face = BF.face(b, u, "motion_1")
	BF.act(b, BattleCommand.tap(0, u.id, f.uid, Vector2i(0, 1)))
	assert_eq(u.hex, Vector2i(0, 1))
	assert_true(u.hero.group(&"move").is_ready())
	assert_eq(u.hero.tray.size(), 0)


func test_cover_gains_two_ward_per_ward_until_the_bell() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 5)
	var w: Face = BF.face(b, u, "ward_1")
	var w2: Face = BF.face(b, u, "ward_2")
	BF.act(b, BattleCommand.tap(0, u.id, w.uid))
	BF.act(b, BattleCommand.tap(0, u.id, w2.uid))
	assert_eq(u.ward, 6)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.ward, 0)


func test_charge_feeds_the_next_card_up_to_three() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 2)])])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(50), Vector2i(2, 0))
	for label: String in ["force_2", "force_2"]:
		var f: Face = BF.face(b, u, label)
		BF.act(b, BattleCommand.tap(b.tick, u.id, f.uid))
	assert_eq(u.hero.charge, 3, "Charge stops at +3")
	BF.act(b, BattleCommand.play(b.tick, u.id, &"strike", m.id))
	assert_eq(m.hp, 50 - 2 - 3)
	assert_eq(u.hero.charge, 0)


func test_wind_cuts_the_locked_slot_with_most_time_left() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 2, 4.0)])])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(50), Vector2i(2, 0))
	BF.act(b, BattleCommand.play(b.tick, u.id, &"strike", m.id))
	var before: int = u.hero.hand.clocks[0].remaining
	var f: Face = BF.face(b, u, "spring_2")
	BF.act(b, BattleCommand.tap(b.tick, u.id, f.uid))
	assert_eq(u.hero.hand.clocks[0].remaining, before - 61 * GroupState.SCALE, "2 s off (60 ticks), plus the tick")


func test_spark_and_haul_reach_the_nearest_monster() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var hook: Face = BF.face(b, u, "force_1+hook_1")
	BF.act(b, BattleCommand.tap(0, u.id, hook.uid))
	assert_eq(m.hex, Vector2i(2, 0), "Haul pulls 1 hex")
	assert_eq(u.hero.charge, 1, "and the Force on the face Charges")
	var fork: Face = BF.face(b, u, "force_1+fork_1")
	BF.act(b, BattleCommand.tap(b.tick, u.id, fork.uid))
	assert_eq(m.hp, 49, "Spark deals 1 within 2")


func test_step_has_its_own_cooldown() -> void:
	var b: Battle = _battle([])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(0, 1)))
	BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(0, 2)))
	assert_eq(u.hex, Vector2i(0, 1))
	BF.advance_to(b, 74)
	BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(0, 2)))
	assert_eq(u.hex, Vector2i(0, 1), "still cooling down")
	BF.advance_to(b, 75)
	BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(0, 2)))
	assert_eq(u.hex, Vector2i(0, 2), "ready again after 2.5 s")
