extends GutTest
## Symbol dice faces (art guide, "Symbol faces"): every face a die can show,
## from the data dice and from the bag generator, has a d6 face file, and
## AssetLookup.symbol_face resolves it.

const DICE_DIR: String = "res://data/dice/"
## Generator runs: seeds per score, and the scores (the whole score range).
const SEEDS: int = 40
const SCORES: Array[int] = [1200, 1310, 1500, 1800, 2100, 2400, 2800, 3400]


func after_each() -> void:
	AssetLookup.enabled = true


func _assert_face_art(face: Dictionary, where: String) -> void:
	var name: String = AssetLookup.symbol_face_file(face)
	var path: String = AssetLookup.DICE_FACE % ["d6", name]
	assert_true(FileAccess.file_exists(path), "%s: file %s" % [where, path])
	assert_not_null(AssetLookup.symbol_face(face), "%s: symbol_face(%s)" % [where, name])


func _data_dice() -> Array[DiceData]:
	var out: Array[DiceData] = []
	for file: String in DirAccess.get_files_at(DICE_DIR):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			var die: DiceData = load(DICE_DIR + name) as DiceData
			if die != null and not die.symbol_faces.is_empty():
				out.append(die)
	return out


func test_every_data_die_face_has_art() -> void:
	var dice: Array[DiceData] = _data_dice()
	assert_gt(dice.size(), 0, "symbol dice in data/dice")
	for die: DiceData in dice:
		for face: Dictionary in die.symbol_faces:
			_assert_face_art(face, String(die.id))


func test_every_starter_bag_face_has_art() -> void:
	var cfg: BagGenData = BagGenData.load_default()
	assert_not_null(cfg, "bag generator data")
	if cfg == null or cfg.starter_bag == null:
		return
	for die: DiceData in cfg.starter_bag.dice:
		for face: Dictionary in die.symbol_faces:
			_assert_face_art(face, "starter bag")


func test_every_generated_face_has_art() -> void:
	var cfg: BagGenData = BagGenData.load_default()
	assert_not_null(cfg, "bag generator data")
	if cfg == null:
		return
	var seen: Dictionary[String, bool] = {}
	for score: int in SCORES:
		for s: int in SEEDS:
			var gen: BagGenerator = BagGenerator.new(cfg, SimRng.new(score * 1000 + s))
			var bag: BagData = gen.generate(score, "test", s)
			for die: DiceData in bag.dice:
				for face: Dictionary in die.symbol_faces:
					var name: String = AssetLookup.symbol_face_file(face)
					if not seen.has(name):
						seen[name] = true
						_assert_face_art(face, "generated bag")
	assert_gt(seen.size(), 20, "the runs reach many different faces")


## Every face the generator's caps allow (dice rules section 8): 1 to
## face_count_max common symbols, with or without one rare symbol at a count of 1.
func test_every_face_within_the_generator_caps_has_art() -> void:
	var cfg: BagGenData = BagGenData.load_default()
	var cap: int = cfg.face_count_max if cfg != null else 3
	var commons: Array[String] = ["force", "motion", "ward", "spring"]
	var rares: Array[String] = ["hook", "fork", "poppet", "key"]
	var faces: Array[Dictionary] = []
	_grow({}, 0, cap, commons, faces)
	assert_eq(faces.size(), 34, "4 + 10 + 20 common mixes at a cap of 3")
	for face: Dictionary in faces:
		_assert_face_art(face, "commons")
		for r: String in rares:
			var with_rare: Dictionary = face.duplicate()
			with_rare[r] = 1
			_assert_face_art(with_rare, "commons and a rare")
	_assert_face_art({}, "blank")
	_assert_face_art({DiceData.BLANK: 1}, "blank")


func _grow(face: Dictionary, start: int, left: int, commons: Array[String], out: Array[Dictionary]) -> void:
	if not face.is_empty():
		out.append(face.duplicate())
	if left == 0:
		return
	for i: int in range(start, commons.size()):
		var k: String = commons[i]
		face[k] = int(face.get(k, 0)) + 1
		_grow(face, i, left - 1, commons, out)
		face[k] = int(face[k]) - 1
		if int(face[k]) == 0:
			face.erase(k)


func test_face_file_names() -> void:
	assert_eq(AssetLookup.symbol_face_file({"hook": 1, "force": 2}), "force_2+hook_1")
	assert_eq(AssetLookup.symbol_face_file({"key": 1, "spring": 1, "motion": 1}), "motion_1+spring_1+key_1")
	assert_eq(AssetLookup.symbol_face_file({DiceData.BLANK: 1}), "blank")
	assert_eq(AssetLookup.symbol_face_file({}), "blank")


func test_faces_are_the_landed_d6_size() -> void:
	var tex: Texture2D = AssetLookup.symbol_face({"force": 1})
	assert_not_null(tex, "force_1")
	if tex != null:
		assert_eq(tex.get_size(), Vector2(160, 160))


func test_missing_faces_give_null() -> void:
	assert_null(AssetLookup.symbol_face({"force": 9}), "a weld past the drawn counts has no file")
	AssetLookup.enabled = false
	assert_null(AssetLookup.symbol_face({"force": 1}), "lookups off")
