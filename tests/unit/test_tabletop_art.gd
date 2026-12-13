extends GutTest
## Tabletop HUD art (art guide section 21): the table, dice-group spots, dice
## sprites, face icons and dice sounds resolve through AssetLookup.

const DICE_DIR: String = "res://data/dice"
const GROUP_DIR: String = "res://data/dice_groups"


func after_each() -> void:
	AssetLookup.enabled = true


func _load_all(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	for file: String in dir.get_files():
		if file.ends_with(".tres"):
			out.append(load(dir_path.path_join(file)))
	return out


func test_table_surface_resolves_at_hud_size() -> void:
	var tex: Texture2D = AssetLookup.table_surface()
	assert_not_null(tex, AssetLookup.TABLE_SURFACE)
	if tex != null:
		assert_eq(tex.get_size(), Vector2(1920, 320))


func test_every_dice_group_has_its_own_spot() -> void:
	var groups: Array[Resource] = _load_all(GROUP_DIR)
	assert_gt(groups.size(), 0)
	for res: Resource in groups:
		var g: DiceGroupData = res as DiceGroupData
		var path: String = AssetLookup.DICE_SPOT % g.id
		assert_true(ResourceLoader.exists(path), "own spot for %s" % g.id)
		var tex: Texture2D = AssetLookup.dice_spot(g.id)
		assert_not_null(tex, path)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(240, 240), path)
	assert_not_null(AssetLookup.dice_spot(&"no_such_group"), "unknown group gets the plain spot")


func test_every_die_has_body_tumble_frames_and_sprite_frames() -> void:
	var dice: Array[Resource] = _load_all(DICE_DIR)
	assert_eq(dice.size(), AssetLookup.DIE_MATERIAL.size(), "every die type has a material")
	for res: Resource in dice:
		var d: DiceData = res as DiceData
		assert_true(AssetLookup.DIE_MATERIAL.has(d.id), "%s has a material" % d.id)
		var body: Texture2D = AssetLookup.die_body(d.id)
		assert_not_null(body, "%s landed" % d.id)
		if body != null:
			assert_eq(body.get_size(), Vector2(160, 160))
			assert_gt(body.get_image().get_pixel(80, 80).a, 0.9, "%s body covers the centre" % d.id)
		for i: int in AssetLookup.DIE_TUMBLE_FRAMES:
			assert_not_null(AssetLookup.die_tumble(d.id, i), "%s tumble %d" % [d.id, i])
		var frames: SpriteFrames = AssetLookup.die_frames(d.id)
		assert_not_null(frames, "%s frames" % d.id)
		if frames != null:
			assert_eq(frames.get_frame_count(&"tumble"), AssetLookup.DIE_TUMBLE_FRAMES)
			assert_almost_eq(frames.get_frame_count(&"tumble") / frames.get_animation_speed(&"tumble"),
				AssetLookup.DIE_TUMBLE_SECONDS, 0.001, "tumble lasts about 0.5 s")
			assert_false(frames.get_animation_loop(&"tumble"))
			assert_eq(frames.get_frame_count(&"landed"), 1)


func test_every_face_in_the_data_has_its_own_icon() -> void:
	# Essence faces take the attunement of their slot in each group.
	var needed: Dictionary[String, String] = {}
	for res: Resource in _load_all(GROUP_DIR):
		var g: DiceGroupData = res as DiceGroupData
		for i: int in g.dice.size():
			for token: String in g.dice[i].faces:
				var face: Face = Face.from_token(token, g.attunement(i))
				needed[AssetLookup.face_id_for(face)] = "%s die %d" % [g.id, i]
	for res: Resource in _load_all(DICE_DIR):
		for token: String in (res as DiceData).faces:
			if token.to_lower() != "x":
				needed[AssetLookup.face_id_for(Face.from_token(token, &""))] = String((res as DiceData).id)
	for el: String in ["brine", "cheese", "milk", "steam", "ink", "rust", "gaslight", "ferment"]:
		needed["essence_" + el] = "element"
	for face_id: String in needed:
		var path: String = AssetLookup.DIE_FACE % face_id
		assert_true(ResourceLoader.exists(path), "%s (%s)" % [path, needed[face_id]])
		var tex: Texture2D = AssetLookup.die_face(face_id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(80, 80), path)


func test_face_ids() -> void:
	assert_eq(AssetLookup.face_id_for(Face.from_token("3", &"")), "pips_3")
	assert_eq(AssetLookup.face_id_for(Face.from_token("X", &"steam")), "essence_steam")
	assert_eq(AssetLookup.face_id_for(Face.from_token("X", &"")), "essence")
	assert_eq(AssetLookup.face_id_for(Face.from_token("motion", &"")), "motion")
	assert_eq(AssetLookup.face_id_for(Face.from_token("ward", &"")), "ward")
	assert_eq(AssetLookup.face_id_for(Face.from_token("star", &"")), "star")
	assert_eq(AssetLookup.face_id_for(Face.from_token("crack", &"")), "crack")
	assert_eq(AssetLookup.face_id_for(Face.from_token("blank", &"")), "blank")


func test_every_material_has_tumble_and_land_variants() -> void:
	for die_id: StringName in AssetLookup.DIE_MATERIAL:
		var material: StringName = AssetLookup.DIE_MATERIAL[die_id]
		for kind: String in ["tumble", "land"]:
			for v: int in range(1, AssetLookup.DICE_SOUND_VARIANTS + 1):
				var path: String = AssetLookup.DICE_SOUND % [material, kind, v]
				var s: AudioStream = AssetLookup.find(path) as AudioStream
				assert_not_null(s, path)
				if s == null:
					continue
				assert_eq(AssetLookup.dice_sound(die_id, StringName(kind), v), s)
				var length: float = s.get_length()
				if kind == "tumble":
					assert_between(length, 0.5, 0.7, "%s fits a 0.5 s tumble" % path)
				else:
					assert_between(length, 0.2, 0.45, "%s is a short settle" % path)


func test_material_table_matches_the_sound_generator() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_dice_sfx.py")
	for die_id: StringName in AssetLookup.DIE_MATERIAL:
		assert_true(src.contains('"%s": "%s"' % [die_id, AssetLookup.DIE_MATERIAL[die_id]]), "%s material" % die_id)
	assert_true(src.contains("VARIANTS = %d" % AssetLookup.DICE_SOUND_VARIANTS))


func test_missing_art_falls_back() -> void:
	assert_eq(AssetLookup.dice_sound(&"no_such_die", &"tumble", 1), AssetLookup.sfx("dice_roll"), "unknown die: generic roll")
	assert_eq(AssetLookup.dice_sound(&"no_such_die", &"land", 1), AssetLookup.sfx("dice_land"), "unknown die: generic land")
	assert_eq(AssetLookup.die_face("essence_no_such_element"), AssetLookup.die_face("essence"), "unknown element: plain Essence")
	assert_null(AssetLookup.die_face("pips_99"), "no icon: the HUD writes the face")
	assert_null(AssetLookup.die_body(&"no_such_die"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.table_surface())
	assert_null(AssetLookup.dice_spot(&"firebox"))
	assert_null(AssetLookup.die_body(&"brass_d6"))
	assert_null(AssetLookup.die_frames(&"brass_d6"))
	assert_null(AssetLookup.die_face("pips_1"))
	assert_null(AssetLookup.dice_sound(&"brass_d6", &"land", 1))
