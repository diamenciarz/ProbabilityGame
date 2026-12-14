extends GutTest
## Projectile art (art guide section 28): a body per projectile id with idle
## and lunge, path pieces for both owners, and every sound, through AssetLookup.


func after_each() -> void:
	AssetLookup.enabled = true


func test_ids_match_the_art_guide() -> void:
	var guide: String = FileAccess.get_file_as_string("res://docs/art-audio-guide.md")
	var start: int = guide.find("## 28. Projectiles")
	assert_gt(start, -1, "guide section 28")
	var section: String = guide.substr(start, guide.find("\n## 29.", start) - start)
	for id: StringName in AssetLookup.PROJECTILE_IDS:
		assert_true(section.contains("| `%s` |" % id), "section 28 lists %s" % id)
	var regex: RegEx = RegEx.create_from_string("(?m)^\\| `([a-z_]+)` \\|")
	assert_eq(regex.search_all(section).size(), AssetLookup.PROJECTILE_IDS.size(), "no other ids in the table")


func test_every_body_has_idle_and_lunge() -> void:
	var bodies: Array[StringName] = AssetLookup.PROJECTILE_IDS.duplicate()
	bodies.append_array(AssetLookup.PROJECTILE_VARIANTS)
	for id: StringName in bodies:
		var path: String = AssetLookup.PROJECTILE_FRAMES % [id, id]
		assert_true(ResourceLoader.exists(path), "file %s" % path)
		var frames: SpriteFrames = AssetLookup.projectile_frames(id)
		assert_not_null(frames, "frames %s" % id)
		if frames == null:
			continue
		assert_true(frames.has_animation(&"idle"), "%s idle" % id)
		assert_true(frames.has_animation(&"lunge"), "%s lunge" % id)
		assert_eq(frames.get_frame_count(&"idle"), 2, "%s 2-frame wobble" % id)
		assert_true(frames.get_animation_loop(&"idle"), "%s idle loops" % id)
		assert_false(frames.get_animation_loop(&"lunge"), "%s lunge plays once" % id)
		var lunge: float = frames.get_frame_count(&"lunge") / frames.get_animation_speed(&"lunge")
		assert_almost_eq(lunge, 0.15, 0.01, "%s lunge lasts 0.15 s" % id)
		var tex: Texture2D = frames.get_frame_texture(&"idle", 0)
		assert_not_null(tex, "%s texture" % id)
		if tex != null and AssetLookup.PROJECTILE_IDS.has(id):
			assert_eq(tex.get_size(), Vector2(192, 192), "%s size" % id)


func test_ember_has_a_rim_layer_only() -> void:
	var rim: SpriteFrames = AssetLookup.projectile_rim_frames(&"ember")
	assert_not_null(rim, "ember rim")
	if rim != null:
		assert_eq(rim.get_frame_count(&"idle"), 2)
		assert_eq(rim.get_frame_count(&"lunge"), 2)
	assert_null(AssetLookup.projectile_rim_frames(&"bilge_gob"), "no rim for the gob")


func test_path_pieces_for_both_owners() -> void:
	for hero: bool in [false, true]:
		for piece: String in AssetLookup.PROJECTILE_PATH_PIECES:
			var tex: Texture2D = AssetLookup.projectile_path(hero, piece)
			assert_not_null(tex, "%s %s" % ["hero" if hero else "monster", piece])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(256, 296), "hex canvas")


func test_every_sound_loads_and_is_short() -> void:
	for id: StringName in AssetLookup.PROJECTILE_IDS:
		for kind: StringName in AssetLookup.PROJECTILE_SOUND_KINDS:
			var sound: AudioStream = AssetLookup.projectile_sound(id, kind)
			assert_not_null(sound, "%s %s" % [id, kind])
			if sound != null:
				assert_lt(sound.get_length(), 0.4, "%s %s under 0.4 s" % [id, kind])
	for hero: bool in [false, true]:
		var tick: AudioStream = AssetLookup.projectile_step_tick(hero)
		assert_not_null(tick, "step tick")
		if tick != null:
			assert_lt(tick.get_length(), 0.4, "step tick is short")
	var warning: AudioStream = AssetLookup.projectile_front_warning()
	assert_not_null(warning, "front warning")
	if warning != null:
		assert_lte(warning.get_length(), 0.5, "warning fits the last 0.5 s")
	var clash: AudioStream = AssetLookup.projectile_clash_sound()
	assert_not_null(clash, "clash")
	if clash != null:
		assert_lt(clash.get_length(), 0.6, "clash under 0.6 s")


func test_missing_or_unknown_give_null() -> void:
	assert_null(AssetLookup.projectile_frames(&"cannonball"))
	assert_null(AssetLookup.projectile_path(true, "zigzag"))
	assert_null(AssetLookup.projectile_sound(&"ember", &"bounce"))
	assert_null(AssetLookup.projectile_sound(&"cannonball", &"hit"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.projectile_frames(&"ember"))
	assert_null(AssetLookup.projectile_rim_frames(&"ember"))
	assert_null(AssetLookup.projectile_path(false, "straight"))
	assert_null(AssetLookup.projectile_sound(&"ember", &"hit"))
	assert_null(AssetLookup.projectile_step_tick(false))
	assert_null(AssetLookup.projectile_front_warning())
	assert_null(AssetLookup.projectile_clash_sound())
