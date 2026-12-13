extends GutTest
## Tabletop HUD art (art guide section 21) resolves at the paths the table HUD
## loads: the table, landed faces per die category, dice trays, tumble frames,
## face icons and dice sounds.

const DICE_DIR: String = "res://data/dice"
const GROUP_DIR: String = "res://data/dice_groups"
## The table HUD's own paths (ui/fight/table_top.gd and die_view.gd).
const TABLE_SURFACE: String = "res://assets/ui/hud/table_surface.svg"
const LANDED_FACE: String = "res://assets/ui/hud/dice/%s/%s.svg"
const ELEMENTS: Array[String] = ["brine", "cheese", "milk", "steam", "ink", "rust", "gaslight", "ferment"]


func after_each() -> void:
	AssetLookup.enabled = true


func _load_all(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	for file: String in dir.get_files():
		if file.ends_with(".tres"):
			out.append(load(dir_path.path_join(file)))
	return out


## The dice the table HUD draws today: pip dice. Symbol dice (data/symbols) have no HUD art yet.
func _pip_dice(all: Array[Resource]) -> Array[Resource]:
	var out: Array[Resource] = []
	for res: Resource in all:
		if not (res as DiceData).is_symbol_die():
			out.append(res)
	return out


## The die's category folder: its face count, as the table HUD names it.
func _category(die: DiceData) -> String:
	return "d%d" % die.face_count()


func test_table_surface_resolves_at_hud_size() -> void:
	var tex: Texture2D = AssetLookup.find(TABLE_SURFACE) as Texture2D
	assert_not_null(tex, TABLE_SURFACE)
	if tex == null:
		return
	assert_eq(tex.get_size(), Vector2(1920, 320))
	var img: Image = tex.get_image()
	assert_gt(img.get_pixel(5, 5).r, 0.5, "the embedded painting loaded: brass rail at the top")
	assert_lt(img.get_pixel(960, 200).get_luminance(), 0.35, "quiet dark wood under the cards")


func test_every_face_of_every_die_has_landed_art() -> void:
	var dice: Array[Resource] = _pip_dice(_load_all(DICE_DIR))
	# Several die types can share a category (the plain d6 and the Brass d6 are both d6).
	var cats: Dictionary[String, bool] = {}
	for res: Resource in dice:
		cats[_category(res as DiceData)] = true
	assert_eq(cats.size(), AssetLookup.DICE_MATERIAL.size(), "every category has a die type")
	assert_eq(cats.size(), AssetLookup.DICE_MATERIAL.size(), "one material per die category (several dice may share one, e.g. Brass and Plain d6)")
	for res: Resource in dice:
		var die: DiceData = res as DiceData
		var cat: String = _category(die)
		assert_true(AssetLookup.DICE_MATERIAL.has(cat), "%s is a known category" % cat)
		# Every token the die can show, plus Motion (timing.md section 6 turns
		# the Brass d6 Blank into Motion) and every element's Essence.
		var tokens: Array[String] = ["motion", "essence"]
		for token: String in die.faces:
			tokens.append("essence" if token.to_lower() == "x" else token)
		for el: String in ELEMENTS:
			tokens.append("essence_" + el)
		for token: String in tokens:
			var path: String = LANDED_FACE % [cat, token]
			var tex: Texture2D = AssetLookup.find(path) as Texture2D
			assert_not_null(tex, path)
			if tex != null:
				assert_eq(tex.get_size(), Vector2(160, 160), path)


func test_every_die_category_has_tumble_frames() -> void:
	for cat: String in AssetLookup.DICE_MATERIAL:
		var body: Texture2D = AssetLookup.die_body(cat)
		assert_not_null(body, "%s landed body" % cat)
		if body != null:
			assert_eq(body.get_size(), Vector2(160, 160))
			assert_gt(body.get_image().get_pixel(80, 80).a, 0.9, "%s body covers the centre" % cat)
		for i: int in AssetLookup.DIE_TUMBLE_FRAMES:
			assert_not_null(AssetLookup.die_tumble(cat, i), "%s tumble %d" % [cat, i])
		var frames: SpriteFrames = AssetLookup.die_frames(cat)
		assert_not_null(frames, "%s frames" % cat)
		if frames != null:
			assert_eq(frames.get_frame_count(&"tumble"), AssetLookup.DIE_TUMBLE_FRAMES)
			assert_almost_eq(frames.get_frame_count(&"tumble") / frames.get_animation_speed(&"tumble"),
				AssetLookup.DIE_TUMBLE_SECONDS, 0.001, "tumble lasts 0.5 s")
			assert_false(frames.get_animation_loop(&"tumble"))
			assert_eq(frames.get_frame_count(&"landed"), 1)


func test_every_face_label_has_an_icon() -> void:
	var labels: Dictionary[String, bool] = {"motion": true}
	for res: Resource in _load_all(GROUP_DIR):
		var g: DiceGroupData = res as DiceGroupData
		for i: int in g.dice.size():
			for token: String in g.dice[i].faces:
				labels[Face.from_token(token, g.attunement(i)).label()] = true
	for el: String in ELEMENTS:
		labels["essence:" + el] = true
	for label: String in labels:
		var path: String = AssetLookup.FACE_ICON % AssetLookup.face_art_name(label)
		assert_true(ResourceLoader.exists(path), "%s for %s" % [path, label])
		var tex: Texture2D = AssetLookup.face_icon(label)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(80, 80), path)


func test_every_dice_group_has_its_own_tray() -> void:
	var groups: Array[Resource] = _load_all(GROUP_DIR)
	assert_gt(groups.size(), 0)
	for res: Resource in groups:
		var g: DiceGroupData = res as DiceGroupData
		var path: String = AssetLookup.DICE_TRAY % g.id
		assert_true(ResourceLoader.exists(path), "own tray for %s" % g.id)
		var tex: Texture2D = AssetLookup.dice_tray(g.id)
		assert_not_null(tex, path)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(240, 240), path)


func test_every_material_has_tumble_and_land_variants() -> void:
	assert_not_null(AssetLookup.sfx("dice_tumble"), "generic tumble at res://assets/sfx/dice_tumble.wav")
	assert_not_null(AssetLookup.sfx("dice_land"), "generic land at res://assets/sfx/dice_land.wav")
	for cat: String in AssetLookup.DICE_MATERIAL:
		var material: StringName = AssetLookup.DICE_MATERIAL[cat]
		for kind: String in ["tumble", "land"]:
			for v: int in range(1, AssetLookup.DICE_SOUND_VARIANTS + 1):
				var path: String = AssetLookup.DICE_SOUND % [material, kind, v]
				var s: AudioStream = AssetLookup.find(path) as AudioStream
				assert_not_null(s, path)
				if s == null:
					continue
				assert_eq(AssetLookup.dice_sound(cat, StringName(kind), v), s)
				if kind == "tumble":
					assert_between(s.get_length(), 0.5, 0.7, "%s fits a 0.5 s tumble" % path)
				else:
					assert_between(s.get_length(), 0.2, 0.45, "%s is a short settle" % path)


func test_material_table_matches_the_sound_generator() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_dice_sfx.py")
	for cat: String in AssetLookup.DICE_MATERIAL:
		assert_true(src.contains('"%s": "%s"' % [cat, AssetLookup.DICE_MATERIAL[cat]]), "%s material" % cat)
	assert_true(src.contains("VARIANTS = %d" % AssetLookup.DICE_SOUND_VARIANTS))


func test_face_art_names() -> void:
	assert_eq(AssetLookup.face_art_name("4"), "4")
	assert_eq(AssetLookup.face_art_name("essence:steam"), "essence_steam")
	assert_eq(AssetLookup.face_art_name("essence:"), "essence")
	assert_eq(AssetLookup.face_art_name("X"), "essence")
	assert_eq(AssetLookup.face_art_name("crack"), "crack")


func test_missing_art_falls_back() -> void:
	assert_eq(AssetLookup.dice_sound("d7", &"tumble", 1), AssetLookup.sfx("dice_tumble"), "unknown category: generic tumble")
	assert_eq(AssetLookup.dice_sound("d7", &"land", 1), AssetLookup.sfx("dice_land"), "unknown category: generic land")
	assert_eq(AssetLookup.face_icon("essence:no_such_element"), AssetLookup.face_icon("essence"), "unknown element: plain Essence")
	assert_null(AssetLookup.face_icon("99"), "no icon: the HUD writes the face")
	assert_eq(AssetLookup.dice_tray(&"no_such_group"), AssetLookup.find(AssetLookup.DICE_TRAY_FALLBACK), "plain tray")
	assert_null(AssetLookup.die_body("d7"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.find(TABLE_SURFACE))
	assert_null(AssetLookup.dice_tray(&"firebox"))
	assert_null(AssetLookup.die_body("d6"))
	assert_null(AssetLookup.die_frames("d6"))
	assert_null(AssetLookup.face_icon("1"))
	assert_null(AssetLookup.dice_sound("d6", &"land", 1))
