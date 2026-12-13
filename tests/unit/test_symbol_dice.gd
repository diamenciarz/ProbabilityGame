extends GutTest
## Symbol dice data (dice rules 1 to 3): the nine symbols, the twelve d6 dice, the
## class dice groups in symbols, and the checks that keep a bad face out.

const DICE_DOC: String = "res://docs/rules/dice.md"
const CORE_RULES_DOC: String = "res://docs/rules/core-rules.md"
const RULES_PATH: String = "res://data/rules/core_rules.tres"
const DICE_DIR: String = "res://data/dice/%s.tres"
const GROUP_DIR: String = "res://data/dice_groups/%s.tres"
const SYMBOLS: Array[StringName] = [&"force", &"motion", &"ward", &"spring", &"hook", &"fork", &"poppet", &"key", &"blank"]
const DIE_IDS: Array[StringName] = [&"plain", &"cog", &"brass", &"copper", &"witchbone", &"moon", &"bent_coin", &"clockwork", &"grapnel", &"fork", &"poppet", &"lockpick"]
const LEGACY_DIE_IDS: Array[StringName] = [&"plain_d6", &"cog_d4", &"brass_d6", &"copper_d8", &"witchbone_d10", &"moon_d12", &"bent_coin_d2"]

var _rules: RulesData


func before_each() -> void:
	_rules = load(RULES_PATH) as RulesData


func _die(id: StringName) -> DiceData:
	return load(DICE_DIR % id) as DiceData


## "force x1, hook x1" -> {"force": 1, "hook": 1}; "blank" -> {"blank": 1}.
func _parse_face(text: String) -> Dictionary:
	var out: Dictionary = {}
	for part: String in text.replace("`", "").split(",", false):
		var bits: PackedStringArray = part.strip_edges().split(" x")
		out[bits[0]] = bits[1].to_int() if bits.size() > 1 else 1
	return out


## Rows of the doc's die table: die id -> Array of face dictionaries.
func _doc_dice() -> Dictionary:
	var out: Dictionary = {}
	var in_table: bool = false
	for line: String in FileAccess.get_file_as_string(DICE_DOC).split("\n"):
		if line.begins_with("| Die | Id | Faces |"):
			in_table = true
			continue
		if in_table:
			if not line.begins_with("|"):
				break
			var cells: PackedStringArray = line.split("|", false)
			if cells.size() < 3 or cells[1].strip_edges().begins_with("---"):
				continue
			var faces: Array[Dictionary] = []
			for face_text: String in cells[2].split(";", false):
				faces.append(_parse_face(face_text))
			out[StringName(cells[1].strip_edges().replace("`", ""))] = faces
	return out


## Rows of the doc's dice group table: group id (lowercase last word) -> {dice, cooldown}.
func _doc_groups() -> Dictionary:
	var out: Dictionary = {}
	var in_table: bool = false
	for line: String in FileAccess.get_file_as_string(CORE_RULES_DOC).split("\n"):
		if line.begins_with("| Group | Dice | Cooldown |"):
			in_table = true
			continue
		if in_table:
			if not line.begins_with("|"):
				break
			var cells: PackedStringArray = line.split("|", false)
			if cells.size() < 3 or cells[0].strip_edges().begins_with("---"):
				continue
			var names: PackedStringArray = cells[0].strip_edges().split(", ")
			var id: StringName = &"satchel_starter" if names[0].begins_with("Starter") else StringName(names[names.size() - 1].to_lower())
			var dice: Array[StringName] = []
			for token: String in cells[1].strip_edges().split(", "):
				var words: PackedStringArray = token.split(" ")
				var count: int = 1
				var name_words: PackedStringArray = words
				if words[0].is_valid_int():
					count = words[0].to_int()
					name_words = words.slice(1)
				for _i: int in count:
					dice.append(StringName(" ".join(name_words).to_lower().replace(" ", "_")))
			out[id] = {"dice": dice, "cooldown": cells[2].strip_edges().trim_suffix(" s").to_float()}
	return out


func test_nine_symbols_load_in_rules_order() -> void:
	assert_eq(_rules.symbols.size(), SymbolData.IDS.size())
	for i: int in SYMBOLS.size():
		assert_eq(_rules.symbols[i].id, SYMBOLS[i])
		assert_eq(_rules.symbol(SYMBOLS[i]), _rules.symbols[i])
		assert_not_null(SymbolData.find(SYMBOLS[i]), "data/symbols/%s.tres" % SYMBOLS[i])
	assert_null(_rules.symbol(&"star"))
	assert_null(SymbolData.find(&"star"))


func test_symbol_numbers_match_the_data_formats_table() -> void:
	# Kind, socket, basic use, basic amount / cap / range, card amount / range, price.
	var table: Dictionary = {
		&"force": [SymbolData.Kind.COMMON, SymbolData.Fills.FORCE, SymbolData.BasicUse.CHARGE, 1.0, 3, 0, 0.0, 0, 2.4],
		&"motion": [SymbolData.Kind.COMMON, SymbolData.Fills.MOTION, SymbolData.BasicUse.STEP, 0.0, 0, 0, 0.0, 0, 1.0],
		&"ward": [SymbolData.Kind.COMMON, SymbolData.Fills.WARD, SymbolData.BasicUse.COVER, 2.0, 0, 0, 0.0, 0, 0.5],
		&"spring": [SymbolData.Kind.COMMON, SymbolData.Fills.SPRING, SymbolData.BasicUse.WIND, 1.0, 0, 0, 0.0, 0, 1.0],
		&"hook": [SymbolData.Kind.RARE, SymbolData.Fills.RARE, SymbolData.BasicUse.HAUL, 1.0, 0, 3, 1.0, 0, 2.0],
		&"fork": [SymbolData.Kind.RARE, SymbolData.Fills.RARE, SymbolData.BasicUse.SPARK, 1.0, 0, 2, 50.0, 2, 2.0],
		&"poppet": [SymbolData.Kind.RARE, SymbolData.Fills.RARE, SymbolData.BasicUse.STAND_IN, 3.0, 0, 4, 3.0, 0, 1.5],
		&"key": [SymbolData.Kind.RARE, SymbolData.Fills.RARE, SymbolData.BasicUse.PICK, 0.0, 0, 3, 0.0, 0, 1.5],
		&"blank": [SymbolData.Kind.BLANK, SymbolData.Fills.NONE, SymbolData.BasicUse.NONE, 0.0, 0, 0, 0.0, 0, 0.0],
	}
	for id: StringName in table:
		var s: SymbolData = _rules.symbol(id)
		var want: Array = table[id]
		assert_eq([s.kind, s.socket, s.basic_use, s.basic_amount, s.basic_cap, s.basic_range, s.card_amount, s.card_range, s.price], want, str(id))
		assert_eq(s.display_name == "", false, "%s has a name" % id)


func test_symbol_prices_give_the_worth_table() -> void:
	var force: float = SymbolData.price_of(&"force")
	assert_almost_eq(SymbolData.price_of(&"motion") / force, 0.42, 0.005)
	assert_almost_eq(SymbolData.price_of(&"ward") / force, 0.21, 0.005)
	assert_almost_eq(SymbolData.price_of(&"hook") / force, 0.83, 0.005)
	assert_almost_eq(SymbolData.price_of(&"poppet") / force, 0.63, 0.005)
	assert_eq(SymbolData.price_of(&"blank"), 0.0)
	assert_eq(SymbolData.price_of(&"star"), 0.0)


func test_twelve_dice_match_the_dice_doc() -> void:
	var doc: Dictionary = _doc_dice()
	assert_eq(doc.size(), DIE_IDS.size(), "the doc lists twelve dice")
	for id: StringName in DIE_IDS:
		var die: DiceData = _die(id)
		assert_not_null(die, str(id))
		assert_eq(die.id, id)
		assert_eq(die.symbol_faces, doc[id], "%s faces" % id)


func test_every_symbol_die_is_valid() -> void:
	for id: StringName in DIE_IDS:
		var die: DiceData = _die(id)
		assert_true(die.is_symbol_die())
		assert_eq(die.symbol_faces.size(), DiceData.FACE_COUNT)
		assert_eq(Array(die.symbol_problems(_rules)), [], str(id))
		assert_true(die.faces.is_empty() and die.face_weights.is_empty(), "%s has no pip faces" % id)


func test_blank_counts_and_bright_faces() -> void:
	var blanks: Dictionary = {&"plain": 0, &"cog": 1, &"brass": 1, &"copper": 0, &"witchbone": 2, &"moon": 0, &"bent_coin": 3, &"clockwork": 0, &"grapnel": 0, &"fork": 1, &"poppet": 1, &"lockpick": 1}
	for id: StringName in blanks:
		assert_eq(_die(id).blank_count(), blanks[id], str(id))
	# Bright: a rare symbol, or 2+ of one common symbol (dice rules 1.3).
	var plain: DiceData = _die(&"plain")
	assert_false(plain.is_bright(0, _rules))
	assert_true(plain.is_bright(3, _rules))
	assert_true(plain.is_bright(5, _rules))
	var grapnel: DiceData = _die(&"grapnel")
	assert_true(grapnel.is_bright(5, _rules), "force x1, hook x1 is bright")
	assert_false(grapnel.is_bright(2, _rules))
	assert_false(_die(&"cog").is_bright(5, _rules), "a Blank is not bright")


func test_each_named_rare_sits_on_one_die() -> void:
	var rare_on: Dictionary = {&"hook": &"grapnel", &"fork": &"fork", &"poppet": &"poppet", &"key": &"lockpick"}
	for rare: StringName in rare_on:
		var holders: Array[StringName] = []
		for id: StringName in DIE_IDS:
			for spec: Dictionary in _die(id).symbol_faces:
				if spec.has(String(rare)) and not holders.has(id):
					holders.append(id)
		assert_eq(holders, [rare_on[rare]], str(rare))


func test_roll_is_uniform_over_six_faces_and_deterministic() -> void:
	var die: DiceData = _die(&"brass")
	var rng_a: SimRng = SimRng.new(7)
	var rng_b: SimRng = SimRng.new(7)
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for _i: int in 1200:
		var a: int = die.roll_symbol_index(rng_a)
		assert_eq(a, die.roll_symbol_index(rng_b), "same seed, same faces")
		assert_between(a, 0, 5)
		counts[a] += 1
	for n: int in counts:
		assert_between(n, 140, 260, "every face turns up about 1 time in 6")


func test_bad_faces_are_caught() -> void:
	var good: Array[Dictionary] = [{"force": 1}, {"force": 1}, {"motion": 1}, {"ward": 1}, {"spring": 1}, {"blank": 1}]
	var cases: Dictionary = {
		"five faces": good.slice(0, 5),
		"seven faces": good + [{"force": 1}],
		"unknown symbol": _with_face(good, 0, {"star": 1}),
		"count zero": _with_face(good, 0, {"force": 0}),
		"float count": _with_face(good, 0, {"force": 1.5}),
		"empty face": _with_face(good, 0, {}),
		"rare alone": _with_face(good, 0, {"hook": 1}),
		"two rares": _with_face(good, 0, {"force": 1, "hook": 1, "fork": 1}),
		"blank with force": _with_face(good, 0, {"blank": 1, "force": 1}),
		"blank x2": _with_face(good, 5, {"blank": 2}),
		"two rare faces": _with_face(_with_face(good, 0, {"force": 1, "hook": 1}), 1, {"force": 1, "fork": 1}),
		"five blanks": [{"force": 1}, {"blank": 1}, {"blank": 1}, {"blank": 1}, {"blank": 1}, {"blank": 1}],
	}
	for label: String in cases:
		var die: DiceData = DiceData.new()
		die.id = &"test"
		var faces: Array[Dictionary] = []
		faces.assign(cases[label] as Array)
		die.symbol_faces = faces
		assert_gt(die.symbol_problems(_rules).size(), 0, label)
	var ok: DiceData = DiceData.new()
	ok.id = &"test"
	ok.symbol_faces = good
	assert_eq(Array(ok.symbol_problems(_rules)), [], "the control die is valid")


func _with_face(faces: Array[Dictionary], index: int, spec: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = faces.duplicate(true)
	out[index] = spec
	return out


func test_class_groups_match_core_rules_16_2() -> void:
	var doc: Dictionary = _doc_groups()
	assert_eq(doc.size(), 11, "the doc lists the starter bag and ten class groups")
	for group_id: StringName in doc:
		var group: DiceGroupData = load(GROUP_DIR % group_id) as DiceGroupData
		assert_not_null(group, str(group_id))
		var ids: Array[StringName] = []
		for die: DiceData in group.symbol_dice:
			ids.append(die.id)
		assert_eq(ids, doc[group_id]["dice"], "%s dice" % group_id)
		if group_id != &"satchel_starter":
			# The starter bag's 3.7 s lives in data/bags/starter.tres; this group is the pip engine's Satchel.
			assert_eq(group.cooldown_seconds, doc[group_id]["cooldown"], "%s cooldown" % group_id)
		assert_eq(group.symbol_dice.size(), group.dice.size(), "%s keeps its dice count in both tables" % group_id)


func test_pip_dice_stay_pip_dice() -> void:
	for id: StringName in LEGACY_DIE_IDS:
		var die: DiceData = _die(id)
		assert_not_null(die, str(id))
		assert_false(die.is_symbol_die(), str(id))
		assert_false(die.faces.is_empty(), str(id))
