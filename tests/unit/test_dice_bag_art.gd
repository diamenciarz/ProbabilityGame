extends GutTest
## Dice bag art (docs/art-audio-guide.md section 24): at least 8 bag styles,
## every dice group has one, every style and die category resolves to files,
## bags 1 to 6 have key numbers, wear overlays resolve, and with the files
## gone the colour still comes from the table so the shape fallback can draw it.

const CATEGORIES: Array[String] = ["d2", "d4", "d6", "d8", "d10", "d12"]


func after_each() -> void:
	AssetLookup.enabled = true


func _ids_in(dir_path: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for f: String in DirAccess.get_files_at(dir_path):
		if f.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(f))
			out.append(StringName(res.get("id")))
	return out


func test_table_loads_with_at_least_eight_distinct_styles() -> void:
	var t: DiceBagArt = DiceBagArt.table()
	assert_not_null(t)
	assert_gte(t.styles.size(), 8)
	var colours: Dictionary = {}
	var patterns: Dictionary = {}
	var glyphs: Dictionary = {}
	for s: StringName in t.styles:
		var e: Dictionary = t.styles[s]
		for key: String in ["name", "cloth", "pattern", "glyph"]:
			assert_true(e.has(key), "%s has %s" % [s, key])
		colours[e["cloth"]] = true
		patterns[e["pattern"]] = true
		glyphs[e["glyph"]] = true
	assert_eq(colours.size(), t.styles.size(), "colours are unique")
	assert_eq(patterns.size(), t.styles.size(), "patterns are unique")
	assert_eq(glyphs.size(), t.styles.size(), "glyphs are unique")
	assert_eq(t.style_order.size(), t.styles.size())


func test_every_dice_group_has_a_style() -> void:
	for gid: StringName in _ids_in("res://data/dice_groups"):
		var s: StringName = DiceBagArt.style_for_group(gid)
		assert_ne(s, &"", "%s has a bag" % gid)
		assert_false(DiceBagArt.style(s).is_empty(), "%s style exists" % gid)


func test_every_die_has_a_glyph_place() -> void:
	var t: DiceBagArt = DiceBagArt.table()
	for f: String in DirAccess.get_files_at("res://data/dice"):
		var die: DiceData = load("res://data/dice".path_join(f)) as DiceData
		if die.is_symbol_die():
			continue  # symbol dice have no HUD art yet
		var cat: String = "d%d" % die.face_count()
		assert_true(t.die_glyph_rect.has(StringName(cat)), "%s (%s) glyph rect" % [die.id, cat])
	for cat: String in CATEGORIES:
		var r: Rect2 = DiceBagArt.glyph_rect(cat)
		assert_true(Rect2(0, 0, 160, 160).encloses(r), "%s glyph on the canvas" % cat)
		# The glyph stays out of the face window (radius 33 around the centre), so numbers stay clear.
		assert_gt(r.get_center().distance_to(Vector2(80, 80)), 33.0 + r.size.x * 0.4, "%s glyph clear of the face" % cat)


func test_table_names_no_missing_files() -> void:
	assert_eq(DiceBagArt.table().missing(), PackedStringArray())


func test_paths_resolve_to_textures() -> void:
	for s: StringName in DiceBagArt.table().styles:
		assert_not_null(DiceBagArt.bag_icon(s), "%s icon" % s)
		assert_not_null(DiceBagArt.tag(s), "%s tag" % s)
		assert_not_null(DiceBagArt.die_glyph(s), "%s die glyph" % s)
		var sprite: Texture2D = DiceBagArt.bag_sprite(s)
		assert_not_null(sprite, "%s sprite" % s)
		if sprite != null:
			assert_eq(sprite.get_size(), Vector2(256, 256), "%s sprite is 2x" % s)
		for cat: String in CATEGORIES:
			assert_not_null(DiceBagArt.die_edge(s, cat), "%s %s edge" % [s, cat])
	assert_not_null(DiceBagArt.weight_plug())


func test_wear_levels() -> void:
	var t: DiceBagArt = DiceBagArt.table()
	assert_eq(t.wear_levels, PackedStringArray(["new", "used", "battered"]))
	assert_null(DiceBagArt.bag_wear("new"), "new has no overlay")
	assert_eq(DiceBagArt.bag_wear_path("new"), "")
	for level: String in ["used", "battered"]:
		assert_not_null(DiceBagArt.bag_wear(level), "bag %s" % level)
		for cat: String in CATEGORIES:
			assert_not_null(DiceBagArt.die_wear(cat, level), "%s %s" % [cat, level])
	assert_eq(DiceBagArt.pip_opacity("new"), 1.0)
	assert_lt(DiceBagArt.pip_opacity("battered"), DiceBagArt.pip_opacity("used"))
	assert_gte(DiceBagArt.pip_opacity("battered"), 0.75, "worn pips stay readable")


func test_belt_never_repeats_a_style() -> void:
	# Firebox and Flock share Russet; the later bag moves to a free style.
	var belt: Array[StringName] = DiceBagArt.belt_styles([&"satchel_starter", &"firebox", &"flock", &"pantry", &"unknown_group"])
	assert_eq(belt.size(), 5)
	assert_eq(belt[0], DiceBagArt.style_for_group(&"satchel_starter"))
	assert_eq(belt[1], DiceBagArt.style_for_group(&"firebox"))
	var seen: Dictionary = {}
	for s: StringName in belt:
		assert_ne(s, &"")
		seen[s] = true
	assert_eq(seen.size(), belt.size(), "all styles differ")


func test_bags_one_to_six_show_their_key() -> void:
	for slot: int in 8:
		var key: int = DiceBagArt.key_for_slot(slot)
		if slot < 6:
			assert_eq(key, slot + 1)
			assert_not_null(DiceBagArt.bag_key(key), "bag key %d" % key)
			assert_not_null(DiceBagArt.tag_key(key), "tag key %d" % key)
		else:
			assert_eq(key, 0, "bag %d has no key" % (slot + 1))
			assert_null(DiceBagArt.bag_key(key))
			assert_eq(DiceBagArt.tag_key_path(key), "")


func test_style_index_covers_eight_and_wraps() -> void:
	var seen: Dictionary = {}
	for i: int in 8:
		seen[DiceBagArt.style_for_index(i)] = true
	assert_eq(seen.size(), 8, "eight bags, eight styles")
	assert_eq(DiceBagArt.style_for_index(8), DiceBagArt.style_for_index(0))
	assert_eq(DiceBagArt.style_for_index(0), DiceBagArt.style_for_group(&"satchel_starter"), "the starter bag is style 0")


func test_eight_bag_belt_has_eight_styles() -> void:
	var belt: Array[StringName] = DiceBagArt.belt_styles([&"satchel_starter", &"firebox", &"flock", &"pantry", &"wick", &"sluice", &"undertow", &"seal"])
	var seen: Dictionary = {}
	for s: StringName in belt:
		seen[s] = true
	assert_eq(seen.size(), 8)


func test_starter_classes_have_different_bags() -> void:
	var a: StringName = DiceBagArt.style_for_group(&"firebox")
	var b: StringName = DiceBagArt.style_for_group(&"pantry")
	var c: StringName = DiceBagArt.style_for_group(&"satchel_starter")
	assert_ne(a, b)
	assert_ne(a, c)
	assert_ne(b, c)


func test_shape_fallback_keeps_the_colour() -> void:
	AssetLookup.enabled = false
	var s: StringName = DiceBagArt.style_for_group(&"pantry")
	assert_null(DiceBagArt.bag_icon(s))
	assert_null(DiceBagArt.die_edge(s, "d12"))
	assert_null(DiceBagArt.bag_key(1))
	assert_null(DiceBagArt.weight_plug())
	assert_eq(DiceBagArt.colour(s), Color(String(DiceBagArt.style(s)["cloth"])))
	assert_eq(DiceBagArt.colour(&"no_such_style"), DiceBagArt.FALLBACK_COLOUR)
