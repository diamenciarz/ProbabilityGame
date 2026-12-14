extends GutTest
## Night 1 story panels and class showcase poses resolve through AssetLookup.

const CLASS_DIR: String = "res://data/classes"


func after_each() -> void:
	AssetLookup.enabled = true


func test_every_night1_panel_resolves() -> void:
	var night: NightData = load("res://data/campaign/night1.tres") as NightData
	var seen: Dictionary[String, bool] = {}
	for seq: StorySequenceData in [night.intro, night.approach, night.outro]:
		assert_true(AssetLookup.STORY_SEQUENCES.has(seq.id), "%s has art" % seq.id)
		for i: int in seq.panels.size():
			var art: String = seq.panels[i].art
			var path: String = AssetLookup.story_panel_path(seq.id, i, art)
			var tex: Texture2D = AssetLookup.story_panel(seq.id, i, art)
			assert_not_null(tex, path)
			if tex != null:
				assert_eq(tex.get_size(), Vector2(1920, 1080), path)
			seen[path] = true
	assert_eq(seen.size(), 13, "thirteen distinct Night 1 panels")
	for n: int in range(1, 11):
		assert_true(seen.has("res://assets/story/night1/panel_%02d.png" % n), "panel %d used" % n)
	for name: String in ["leviathan", "choir", "precentor"]:
		assert_true(seen.has("res://assets/story/night1/intro_%s.png" % name), "intro_%s used" % name)


func test_every_class_pose_resolves_with_feet_on_the_anchor() -> void:
	var dir := DirAccess.open(CLASS_DIR)
	var count: int = 0
	for file: String in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var cls: ClassData = load(CLASS_DIR.path_join(file)) as ClassData
		var tex: Texture2D = AssetLookup.class_pose(cls.id)
		assert_not_null(tex, "pose for %s" % cls.id)
		if tex == null:
			continue
		count += 1
		assert_eq(tex.get_size(), Vector2(512, 592), "%s pose size" % cls.id)
		var img: Image = tex.get_image()
		var feet: Vector2i = Vector2i(AssetLookup.POSE_FEET)
		var solid_above: bool = false
		for y: int in range(feet.y - 30, feet.y - 4):
			for x: int in range(feet.x - 40, feet.x + 41, 4):
				if img.get_pixel(x, y).a > 0.9:
					solid_above = true
		assert_true(solid_above, "%s stands on the feet anchor" % cls.id)
		var below: float = 0.0
		for x: int in range(0, 512, 4):
			below = maxf(below, img.get_pixel(x, feet.y + 30).a)
		assert_lt(below, 0.05, "%s has nothing below its feet but the shadow" % cls.id)
	assert_eq(count, 10, "all ten classes have a pose")


func test_missing_art_falls_back() -> void:
	assert_eq(AssetLookup.story_panel_path(&"no_such_sequence", 0), "")
	assert_null(AssetLookup.story_panel(&"no_such_sequence", 0))
	assert_null(AssetLookup.story_panel(&"night1_intro", 0, "night1/no_such_panel"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_panel(&"night1_intro", 0), "missing file gives null, the screen shows the description")
	assert_null(AssetLookup.story_panel(&"night1_intro", 2, "night1/intro_leviathan"))
	assert_null(AssetLookup.class_pose(&"stoker"))


func test_bridge_slots_match_the_generator() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_story.py")
	var parts: PackedStringArray = PackedStringArray()
	for v: Vector2 in AssetLookup.BRIDGE_SLOTS:
		parts.append("(%d, %d)" % [int(v.x), int(v.y)])
	assert_true(src.contains("BRIDGE_SLOTS = [%s]" % ", ".join(parts)), "slots match gen_story.py")
	assert_true(src.contains("BRIDGE_POSE_SCALE = %s" % str(AssetLookup.BRIDGE_POSE_SCALE)))
