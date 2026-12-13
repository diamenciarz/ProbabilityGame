extends GutTest
## Symbol face icons (art guide, "Symbol faces"): every symbol id in
## data/symbols/ has an SVG and a PNG face, and AssetLookup.symbol_face
## resolves each one.

const SYMBOL_DIR: String = "res://data/symbols/"


func after_each() -> void:
	AssetLookup.enabled = true


## The symbol ids, read from the SymbolData files on disk.
func _symbol_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for file: String in DirAccess.get_files_at(SYMBOL_DIR):
		var name: String = file.trim_suffix(".remap")
		if not name.ends_with(".tres"):
			continue
		var data: SymbolData = load(SYMBOL_DIR + name) as SymbolData
		assert_not_null(data, "symbol %s loads" % name)
		if data != null:
			ids.append(data.id)
	return ids


func test_symbol_folder_matches_the_symbol_list() -> void:
	var ids: Array[StringName] = _symbol_ids()
	assert_eq(ids.size(), SymbolData.IDS.size(), "one SymbolData file per symbol id")
	for id: StringName in SymbolData.IDS:
		assert_true(ids.has(id), "data/symbols has %s" % id)


func test_every_symbol_has_a_face_file() -> void:
	for id: StringName in _symbol_ids():
		var svg: String = AssetLookup.SYMBOL_FACE % id
		var png: String = AssetLookup.SYMBOL_FACE_PNG % id
		assert_true(FileAccess.file_exists(svg), "file %s" % svg)
		assert_true(FileAccess.file_exists(png), "file %s" % png)
		assert_true(ResourceLoader.exists(png), "png %s imports" % png)


func test_accessor_resolves_every_symbol() -> void:
	for id: StringName in _symbol_ids():
		var tex: Texture2D = AssetLookup.symbol_face(id)
		assert_not_null(tex, "symbol_face(%s)" % id)
		if tex != null:
			assert_eq(tex.get_size(), AssetLookup.SYMBOL_FACE_SIZE, "%s face size" % id)


func test_faces_are_the_size_of_the_dice_face_icons() -> void:
	var dice_face: Texture2D = AssetLookup.face_icon("motion")
	assert_not_null(dice_face, "existing motion face icon")
	if dice_face != null:
		assert_eq(AssetLookup.SYMBOL_FACE_SIZE, dice_face.get_size())


func test_missing_or_unknown_give_null() -> void:
	assert_null(AssetLookup.symbol_face(&"no_such_symbol"), "unknown id")
	assert_null(AssetLookup.symbol_face(&""), "empty id")
	AssetLookup.enabled = false
	assert_null(AssetLookup.symbol_face(&"force"), "lookups off")
