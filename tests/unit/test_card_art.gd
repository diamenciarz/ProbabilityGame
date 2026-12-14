extends GutTest
## Class card frames and Night 1 card art (art guide section 23) resolve
## through AssetLookup, and the frame slots match the generator.

const CLASS_DIR: String = "res://data/classes"
## Night 1 is played with the two starter classes (docs/campaign/first-night.md).
const NIGHT1_CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch"]


func after_each() -> void:
	AssetLookup.enabled = true


func _classes() -> Array[ClassData]:
	var out: Array[ClassData] = []
	var dir := DirAccess.open(CLASS_DIR)
	for file: String in dir.get_files():
		if file.ends_with(".tres"):
			out.append(load(CLASS_DIR.path_join(file)) as ClassData)
	return out


func test_every_class_has_a_frame_with_an_open_art_window() -> void:
	var classes: Array[ClassData] = _classes()
	assert_eq(classes.size(), 10)
	for cls: ClassData in classes:
		var tex: Texture2D = AssetLookup.card_frame(cls.id)
		assert_not_null(tex, "frame for %s" % cls.id)
		if tex == null:
			continue
		assert_eq(tex.get_size(), AssetLookup.CARD_FRAME_SIZE, "%s frame size" % cls.id)
		var img: Image = tex.get_image()
		var art: Rect2 = AssetLookup.CARD_SLOTS[&"art"]
		assert_lt(img.get_pixelv(Vector2i(art.get_center())).a, 0.05, "%s art window is a hole" % cls.id)
		var text: Rect2 = AssetLookup.CARD_SLOTS[&"text"]
		assert_gt(img.get_pixelv(Vector2i(text.get_center())).a, 0.95, "%s text box is solid" % cls.id)


func test_every_night1_card_has_art() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for cls: ClassData in _classes():
		if not NIGHT1_CLASSES.has(cls.id):
			continue
		for card: CardData in cls.keepsakes + cls.deck:
			seen[card.id] = true
	assert_eq(seen.size(), 20, "20 distinct Night 1 cards")
	for card_id: StringName in seen:
		var tex: Texture2D = AssetLookup.card_art(card_id)
		assert_not_null(tex, "art for %s" % card_id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(512, 360), "%s art size" % card_id)
			assert_almost_eq(tex.get_size().aspect(), AssetLookup.CARD_SLOTS[&"art"].size.aspect(), 0.01)


func test_slots_match_the_generator() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_cards.py")
	for key: StringName in AssetLookup.CARD_SLOTS:
		var r: Rect2 = AssetLookup.CARD_SLOTS[key]
		var line: String = '"%s": (%d, %d, %d, %d),' % [key, int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
		assert_true(src.contains(line), "gen_cards.py has %s" % line)


func test_missing_art_falls_back() -> void:
	assert_null(AssetLookup.card_frame(&"no_such_class"))
	assert_not_null(AssetLookup.card_category_frame(0), "Arts placeholder frame")
	assert_not_null(AssetLookup.card_category_frame(2), "Calls placeholder frame")
	assert_null(AssetLookup.card_category_frame(7))
	assert_null(AssetLookup.card_art(&"no_such_card"), "no art: the window stays dark")
	AssetLookup.enabled = false
	assert_null(AssetLookup.card_frame(&"stoker"))
	assert_null(AssetLookup.card_art(&"shovel"))
