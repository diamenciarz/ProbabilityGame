extends GutTest
## The bag generator (docs/rules/dice.md section 8): seeded and reproducible,
## legal, on its value target, and in the docs' rarity weights.

var _cfg: BagGenData


func before_each() -> void:
	_cfg = BagGenData.load_default()


## Docs 8.5: share of each class among drops, in percent, by Night.
const WEIGHTS: Dictionary[int, Array] = {
	1: [44, 38, 13, 4, 1, 0],
	3: [28, 35, 21, 11, 5, 0],
	5: [11, 25, 26, 21, 15, 1],
}


func _histogram(night: int, fathom: int, draws: int, seed_value: int) -> Array[int]:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(seed_value))
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for i: int in draws:
		var score: int = gen.roll_score(_cfg.night_centre(night, fathom))
		counts[BagData.RARITIES.find(_cfg.rarity_for_score(score).id)] += 1
	return counts


func test_the_data_file_matches_the_docs() -> void:
	assert_not_null(_cfg)
	assert_eq(_cfg.rarity_classes.size(), 6)
	var mins: Array[int] = []
	for r: BagRarityData in _cfg.rarity_classes:
		mins.append(r.min_score)
		assert_eq(r.rivets, mins.size(), "%s rivets" % r.id)
	assert_eq(mins, [0, 1400, 1650, 1850, 2050, 2400] as Array[int])
	assert_eq(mins, BagData.MIN_SCORES)
	assert_eq(_cfg.starter_score, 1310)
	assert_eq(_cfg.starter_bag.id, BagData.STARTER_ID)
	assert_eq(_cfg.night_centre(1), 1350.0)
	assert_eq(_cfg.night_centre(5), 1750.0)
	assert_eq(_cfg.night_centre(1, 2), 1450.0, "+50 per Fathom level")
	assert_eq(_cfg.long_night_centre(10), 1870.0)
	assert_eq(_cfg.long_night_centre(500), 2700.0, "capped")


func test_the_same_seed_gives_the_same_bags() -> void:
	var a: Array[BagData] = BagAwards.for_night(_cfg, 3, 6, 1, SimRng.new(77))
	var b: Array[BagData] = BagAwards.for_night(_cfg, 3, 6, 1, SimRng.new(77))
	var c: Array[BagData] = BagAwards.for_night(_cfg, 3, 6, 1, SimRng.new(78))
	assert_eq(a.size(), 6)
	var same: bool = true
	var other: bool = false
	for i: int in a.size():
		same = same and a[i].to_dict() == b[i].to_dict()
		other = other or a[i].to_dict() != c[i].to_dict()
	assert_true(same, "one seed, one set of bags")
	assert_true(other, "another seed, other bags")


func test_rarity_over_1000_draws_is_in_the_docs_weights() -> void:
	for night: int in WEIGHTS:
		var counts: Array[int] = _histogram(night, 0, 1000, 1000 + night)
		var want: Array = WEIGHTS[night]
		for i: int in 6:
			var pct: float = float(counts[i]) / 10.0
			assert_almost_eq(pct, float(want[i]), 5.0, "Night %d %s: %.1f%% against the docs' %d%%" % [night, BagData.RARITIES[i], pct, want[i]])


func test_awards_are_drawn_through_the_generator() -> void:
	# Night 5 awards: the generated bags' classes follow the curve, and every bag is legal.
	var bags: Array[BagData] = BagAwards.for_night(_cfg, 5, 150, 0, SimRng.new(5))
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(1))
	var total: int = 0
	for b: BagData in bags:
		assert_eq(gen.legal_problems(b), PackedStringArray(), "bag %s" % b.id)
		assert_eq(b.rarity, BagData.rarity_for_score(b.score))
		assert_eq(b.rarity, _cfg.rarity_for_score(b.score).id)
		total += b.score
	assert_between(float(total) / 150.0, 1650.0, 1900.0, "Night 5's mean score is near its centre")


func test_fathom_moves_the_curve_up() -> void:
	var low: Array[int] = _histogram(1, 0, 1000, 5)
	var high: Array[int] = _histogram(1, 8, 1000, 5)
	assert_gt(high[4] + high[5] + high[3], low[4] + low[5] + low[3], "Fathom 8 drops far more Gilded and better")


func test_long_night_curve_reaches_eldritch() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(3))
	var eldritch: int = 0
	for i: int in 400:
		if _cfg.rarity_for_score(gen.roll_score(_cfg.long_night_centre(80))).id == &"eldritch":
			eldritch += 1
	assert_gt(eldritch, 280, "docs: 84% Eldritch by wave 80")
	var early: int = 0
	for i: int in 400:
		if _cfg.rarity_for_score(gen.roll_score(_cfg.long_night_centre(10))).id == &"eldritch":
			early += 1
	assert_lt(early, 60, "docs: about 4% by wave 10")


func test_scores_are_never_below_the_floor() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(9))
	for i: int in 500:
		var s: int = gen.roll_score(1350.0)
		assert_between(s, _cfg.score_min, _cfg.score_max)


func test_generated_bags_are_legal_and_on_target() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(21))
	var worst: float = 0.0
	for score: int in [1200, 1300, 1500, 1700, 1900, 2100, 2500, 3000, 3400]:
		for i: int in 8:
			var b: BagData = gen.generate(score)
			assert_eq(gen.legal_problems(b), PackedStringArray(), "%d: %s" % [score, b.id])
			assert_eq(b.rarity, _cfg.rarity_for_score(score).id)
			assert_eq(b.id, b.content_id())
			var err: float = absf(gen.value_of(b) / gen.target(float(score)) - 1.0)
			worst = maxf(worst, err)
			assert_lt(err, 0.012, "score %d lands within 1.2%% of its value" % score)
			for die: DiceData in b.dice:
				assert_true(die.is_symbol_die())
				assert_true(die.faces.is_empty() and die.face_weights.is_empty(), "a generated die is a symbol die with no pip faces")
				assert_eq(die.symbol_faces.size(), 6)
				assert_eq(die.symbol_problems(gen.rules), PackedStringArray())
				for f: Dictionary in die.symbol_faces:
					for symbol: Variant in f:
						assert_true(SymbolData.IDS.has(StringName(str(symbol))), "symbol ids are #134's: %s" % symbol)
	gut.p("worst miss %.2f%%" % (worst * 100.0))


func test_the_starter_anchors_the_curve() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(1))
	assert_almost_eq(gen.target(1310.0), gen.value_of(_cfg.starter_bag), 0.0001)
	assert_almost_eq(gen.target(1200.0) / gen.target(1310.0), 0.90, 0.01, "docs 8.2: a 1200 bag is 0.90 of the starter")
	assert_almost_eq(gen.target(1500.0) / gen.target(1310.0), 1.21, 0.01, "docs 8.2: a 1500 bag is 1.21")
	assert_almost_eq(gen.target(3000.0) / gen.target(1310.0), 5.4, 0.1, "docs 8.2: a 3000 bag is 5.4")
	assert_almost_eq(gen.target(1800.0) / gen.target(1310.0), 1.63, 0.005, "docs 8.2: an 1800 bag is 1.63")
	assert_almost_eq(gen.target(2200.0) / gen.target(1310.0), 2.42, 0.005, "docs 8.2: a 2200 bag is 2.42")


func test_class_shape_follows_the_score() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(4))
	var blanks_low: int = 0
	var blanks_high: int = 0
	for i: int in 20:
		for die: DiceData in gen.generate(1250).dice:
			blanks_low += die.blank_count()
		for die: DiceData in gen.generate(2300).dice:
			blanks_high += die.blank_count()
	assert_gt(blanks_low, 0)
	assert_eq(blanks_high, 0, "no Blanks from score 2050")


func test_a_fight_rolls_pip_dice_lowered_from_the_symbol_dice() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(12))
	var b: BagData = gen.generate(1900)
	var g: DiceGroupData = b.to_group()
	assert_eq(g.dice.size(), b.dice.size())
	assert_true(g.own_cooldown)
	for i: int in g.dice.size():
		assert_eq(g.dice[i].faces.size(), 6, "the engine meets a whole pip die")
		assert_false(g.dice[i].is_symbol_die())
		assert_true(b.dice[i].is_symbol_die(), "the stored die is untouched")
		assert_true(b.dice[i].faces.is_empty())
	assert_eq(BagData.lower_face({"force": 2}), "2")
	assert_eq(BagData.lower_face({"blank": 1}), "blank")
	assert_eq(BagData.lower_face({"force": 1, "hook": 1}), "star")
	assert_eq(BagData.lower_face({"spring": 1}), "1")
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	var deck: RunDeck = RunDeck.from_class(load("res://data/classes/stoker.tres") as ClassData, rules)
	var bags: Array[BagData] = [gen.generate(1250), gen.generate(2600)]
	assert_true(deck.apply_loadout(bags), "a generated bag can be equipped for a fight")
	assert_eq(deck.validate(), PackedStringArray())


func test_a_bag_round_trips_through_its_dict() -> void:
	var gen: BagGenerator = BagGenerator.new(_cfg, SimRng.new(6))
	var b: BagData = gen.generate(1800)
	var back: BagData = BagData.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_not_null(back)
	assert_eq(back.to_dict(), b.to_dict())
	assert_null(BagData.from_dict({"id": "x", "dice": [[{"force": 1}]]}), "a die needs six faces")
