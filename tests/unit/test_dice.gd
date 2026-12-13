extends GutTest
## Criterion 2: dice groups with non-d6 faces and face categories, the Tray,
## Backlash, Doubles and Jackpot, tapping faces (core rules 4).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _battle(dice: Array[DiceData], attune: Array[StringName] = [], c: ClassData = null) -> Battle:
	var cls: ClassData = c if c != null else BF.hero_class([], [], 0, BF.dice_group(dice, 5.0, attune))
	var b: Battle = BF.make([cls])
	b.spawn_monster(BF.enemy(50), Vector2i(3, 0))
	return b


func _labels(h: HeroState) -> Array[String]:
	var out: Array[String] = []
	for f: Face in h.tray:
		out.append(f.label())
	return out


func test_face_tokens_parse_into_categories() -> void:
	assert_eq(Face.from_token("3", &"").kind, Face.Kind.PIPS)
	assert_eq(Face.from_token("3", &"").pips, 3)
	var x: Face = Face.from_token("X", &"brine")
	assert_eq(x.kind, Face.Kind.ESSENCE)
	assert_eq(x.element, &"brine")
	assert_eq(Face.from_token("motion", &"").kind, Face.Kind.MOTION)
	assert_eq(Face.from_token("ward", &"").kind, Face.Kind.WARD)
	assert_eq(Face.from_token("star", &"").kind, Face.Kind.STAR)
	assert_eq(Face.from_token("crack", &"").kind, Face.Kind.CRACK)
	assert_eq(Face.from_token("blank", &"").kind, Face.Kind.BLANK)


func test_rolling_puts_every_category_in_the_tray() -> void:
	var b: Battle = _battle([BF.die(["3"]), BF.die(["X"]), BF.die(["motion"]), BF.die(["blank"])], [&"", &"rust", &"", &""])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(_labels(u.hero), ["3", "essence:rust", "motion"], "Blank is discarded on landing")


func test_plain_d6_faces_are_fair() -> void:
	var die: DiceData = load("res://data/dice/plain_d6.tres") as DiceData
	assert_not_null(die, "plain d6 loads through data/dice")
	assert_eq(die.id, &"plain_d6")
	assert_eq(Array(die.faces), ["1", "2", "3", "4", "5", "6"])
	assert_eq(Array(die.face_weights), [1, 1, 1, 1, 1, 1])
	var starters: StarterUnlocks = load("res://data/progression/starter_unlocks.tres") as StarterUnlocks
	assert_false(starters.base_dice.has(die.id), "not a starter die")
	for file_name: String in DirAccess.get_files_at("res://data/dice_groups"):
		if not file_name.ends_with(".tres"):
			continue
		var group: DiceGroupData = load("res://data/dice_groups".path_join(file_name)) as DiceGroupData
		for slotted: DiceData in group.dice:
			if slotted != null:
				assert_ne(slotted.id, die.id, "%s is not in %s" % [die.id, file_name])
	const ROLLS := 60000
	# Within 1% of 1/6: |share - 1/6| <= 0.01 * (1/6).
	const TOLERANCE := 0.01 / 6.0
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	# Seed 3: 60k rolls of this stream keep every face inside the band above.
	var rng: SimRng = SimRng.new(3)
	for _n: int in ROLLS:
		counts[die.roll_index(rng)] += 1
	for i: int in counts.size():
		assert_almost_eq(float(counts[i]) / float(ROLLS), 1.0 / 6.0, TOLERANCE, "face %d" % (i + 1))


func test_uniform_weights_match_a_uniform_draw() -> void:
	var blank: DiceData = DiceData.new()
	blank.faces = PackedStringArray(["1", "2", "3", "4", "5", "6"])
	var explicit: DiceData = DiceData.new()
	explicit.faces = PackedStringArray(["1", "2", "3", "4", "5", "6"])
	explicit.face_weights = PackedInt32Array([1, 1, 1, 1, 1, 1])
	_assert_matches_uniform(blank)
	_assert_matches_uniform(explicit)
	var brass: DiceData = load("res://data/dice/brass_d6.tres") as DiceData
	assert_eq(brass.face_weights.size(), 0, "shipped dice keep the empty default")
	_assert_matches_uniform(brass)


func _assert_matches_uniform(die: DiceData) -> void:
	var rolled: SimRng = SimRng.new(42)
	var uniform: SimRng = SimRng.new(42)
	for _n: int in 200:
		assert_eq(die.roll_index(rolled), uniform.pick_index(die.face_count()), die.id)


func test_face_weights_walk_a_whole_number_draw() -> void:
	var die: DiceData = DiceData.new()
	die.id = &"heavy_one"
	die.faces = PackedStringArray(["1", "2", "3", "4", "5", "6"])
	die.face_weights = PackedInt32Array([2, 1, 1, 1, 1, 1])
	var weights: Array[int] = [2, 1, 1, 1, 1, 1]
	var rng: SimRng = SimRng.new(11)
	var mirror: SimRng = SimRng.new(11)
	for _n: int in 400:
		var draw: int = mirror.range_int(0, 6)
		var acc: int = 0
		var expected: int = 0
		for i: int in weights.size():
			acc += weights[i]
			if draw < acc:
				expected = i
				break
		assert_eq(die.roll_index(rng), expected)


func test_real_dice_roll_only_their_faces() -> void:
	var d12: DiceData = load("res://data/dice/moon_d12.tres") as DiceData
	var rng: SimRng = SimRng.new(5)
	var seen: Dictionary[String, bool] = {}
	for i: int in 400:
		seen[d12.faces[d12.roll_index(rng)]] = true
	assert_eq(seen.size(), 9, "1 to 6, X, star and crack all appear")


func test_crack_causes_backlash_damage_and_longer_cooldown() -> void:
	var b: Battle = _battle([BF.die(["crack"]), BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(u.hp, u.max_hp - 1)
	assert_eq(BF.events_of(b, BattleEvent.Type.BACKLASH).size(), 1)
	BF.advance_to(b, 181)
	var ready: BattleEvent = BF.last_of(b, BattleEvent.Type.COOLDOWN_READY)
	assert_eq(ready.tick, 180, "5 s cooldown + 1 s Backlash")


func test_gauge_class_turns_cracks_into_gauge_without_backlash() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres").duplicate() as ClassData
	c.class_dice = BF.dice_group([BF.die(["crack"]), BF.die(["crack"])], 5.0)
	var b: Battle = _battle([], [], c)
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(u.hero.gauge, 4, "+2 Boiler per Crack")
	assert_eq(u.hp, u.max_hp)
	assert_eq(BF.events_of(b, BattleEvent.Type.BACKLASH).size(), 0)


func test_tray_overflow_discards_the_oldest_face() -> void:
	var b: Battle = _battle([BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	var first: Face = b.give_face(u, Face.Kind.PIPS, 1)
	for i: int in 6:
		b.give_face(u, Face.Kind.PIPS, 2)
	assert_eq(u.hero.tray.size(), 6)
	assert_false(u.hero.tray.has(first))


func test_faces_expire_after_eight_seconds() -> void:
	var b: Battle = _battle([BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.PIPS, 3)
	BF.advance_to(b, 240)
	assert_eq(u.hero.tray.size(), 1)
	b.step()
	assert_eq(u.hero.tray.size(), 0)
	assert_eq(BF.last_of(b, BattleEvent.Type.FACE_EXPIRED).tick, 240)


func test_doubles_give_a_star() -> void:
	var b: Battle = _battle([BF.die(["4"]), BF.die(["4"]), BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(BF.events_of(b, BattleEvent.Type.DOUBLES).size(), 1)
	assert_has(_labels(u.hero), "star")


func test_low_pips_and_motion_do_not_count_as_doubles() -> void:
	var b: Battle = _battle([BF.die(["2"]), BF.die(["2"]), BF.die(["motion"]), BF.die(["motion"])])
	BF.act(b, BattleCommand.roll(0, b.heroes()[0].id, &"class_dice"))
	assert_eq(BF.events_of(b, BattleEvent.Type.DOUBLES).size(), 0)


func test_jackpot_gives_two_stars_and_resets_the_group() -> void:
	var b: Battle = _battle([BF.die(["X"]), BF.die(["X"]), BF.die(["X"])], [&"ink", &"ink", &"ink"])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(BF.events_of(b, BattleEvent.Type.JACKPOT).size(), 1)
	assert_eq(_labels(u.hero).count("star"), 2)
	assert_true(u.hero.group(&"class_dice").is_ready())


func test_tapping_motion_steps_without_using_step() -> void:
	var b: Battle = _battle([BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	var f: Face = b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.tap(0, u.id, f.uid, Vector2i(0, 1)))
	assert_eq(u.hex, Vector2i(0, 1))
	assert_true(u.hero.group(&"move").is_ready())
	assert_eq(u.hero.tray.size(), 0)


func test_tapping_ward_or_star_gains_ward_which_falls_off_on_the_bell() -> void:
	var b: Battle = _battle([BF.die(["1"])])
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 5)
	var w: Face = b.give_face(u, Face.Kind.WARD)
	var s: Face = b.give_face(u, Face.Kind.STAR)
	BF.act(b, BattleCommand.tap(0, u.id, w.uid))
	BF.act(b, BattleCommand.tap(0, u.id, s.uid, Vector2i.ZERO, Face.Kind.WARD))
	assert_eq(u.ward, 4)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.ward, 0)


func test_step_has_its_own_cooldown() -> void:
	var b: Battle = _battle([BF.die(["1"])])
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
