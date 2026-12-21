extends GutTest
## Night 2 (the Brewery Wharves) art and sound load headless through AssetLookup:
## the Vat-Mother's phases, the Night 2 monsters, wind-ups, the Rolling Keg, the
## tiles, backdrop and Quiet Choir, the story panels, sounds and cues (art guide
## section 38), and every accessor gives null for a missing file.

const ANIMATIONS: Array[StringName] = [&"idle", &"move", &"attack", &"hit", &"down"]
const COUNTS: Dictionary[StringName, int] = {&"idle": 4, &"move": 4, &"attack": 4, &"hit": 2, &"down": 3}


func after_each() -> void:
	AssetLookup.enabled = true


func _check_frames(frames: SpriteFrames, label: String, size: Vector2) -> void:
	assert_not_null(frames, label)
	if frames == null:
		return
	for anim: StringName in ANIMATIONS:
		assert_true(frames.has_animation(anim), "%s %s" % [label, anim])
		if frames.has_animation(anim):
			assert_eq(frames.get_frame_count(anim), COUNTS[anim], "%s %s frames" % [label, anim])
	assert_true(frames.get_animation_loop(&"idle"), "%s idle loops" % label)
	assert_false(frames.get_animation_loop(&"down"), "%s down plays once" % label)
	var tex: Texture2D = frames.get_frame_texture(&"idle", 0)
	assert_not_null(tex, "%s texture" % label)
	if tex != null:
		assert_eq(tex.get_size(), size, "%s canvas" % label)


func test_monsters_have_every_animation_on_the_sprite_canvas() -> void:
	for id: StringName in AssetLookup.NIGHT2_ENEMIES:
		var size: Vector2 = Vector2(512, 592) if id == &"vat_mother" else Vector2(256, 296)
		_check_frames(AssetLookup.enemy_frames(id), String(id), size)


func test_vat_mother_has_three_phases_on_the_boss_canvas() -> void:
	for phase: int in range(1, AssetLookup.VAT_MOTHER_PHASES + 1):
		_check_frames(AssetLookup.vat_mother_frames(phase), "vat_mother phase %d" % phase, Vector2(512, 592))
	assert_eq(AssetLookup.vat_mother_frames(1), AssetLookup.enemy_frames(&"vat_mother"), "phase 1 is the enemy frames")
	assert_null(AssetLookup.vat_mother_frames(0))
	assert_null(AssetLookup.vat_mother_frames(4))


func test_split_froth_is_smaller_than_the_head_of_froth() -> void:
	var whole: Image = AssetLookup.enemy_frames(&"head_of_froth").get_frame_texture(&"idle", 0).get_image()
	var half: Image = AssetLookup.enemy_frames(&"head_of_froth_split").get_frame_texture(&"idle", 0).get_image()
	assert_lt(half.get_used_rect().size.y, whole.get_used_rect().size.y * 0.7, "the split half is about half the height")


func test_every_windup_holds_its_pose() -> void:
	for frames_name: StringName in AssetLookup.NIGHT2_WINDUPS:
		for intent: StringName in AssetLookup.NIGHT2_WINDUPS[frames_name]:
			var w: SpriteFrames = AssetLookup.night2_windup(frames_name, intent)
			assert_not_null(w, "%s %s" % [frames_name, intent])
			if w == null:
				continue
			assert_eq(w.get_frame_count(&"windup"), 2, "%s windup" % intent)
			assert_false(w.get_animation_loop(&"windup"), "%s windup plays once" % intent)
			assert_true(w.get_animation_loop(&"idle"), "%s idle holds" % intent)
			assert_eq(w.get_frame_texture(&"idle", 0), w.get_frame_texture(&"windup", 1), "%s holds frame 1" % intent)
			var monster: String = "vat_mother" if String(frames_name).begins_with("vat_mother") else String(frames_name)
			var sound: AudioStream = AssetLookup.monster_windup_sound(StringName(monster), intent)
			assert_not_null(sound, "%s wind-up sound" % intent)
			if sound != null:
				assert_almost_eq(sound.get_length(), 2.5, 0.01, "%s 2.5 s" % intent)
	assert_null(AssetLookup.night2_windup(&"drayman", &"vat_keg_roll"), "not one of the drayman's")


func test_rolling_keg_reads_both_ways() -> void:
	for reversed: bool in [false, true]:
		var frames: SpriteFrames = AssetLookup.rolling_keg_frames(reversed)
		assert_not_null(frames, "keg reversed=%s" % reversed)
		if frames == null:
			continue
		assert_eq(frames.get_frame_count(&"idle"), 2)
		assert_eq(frames.get_frame_texture(&"idle", 0).get_size(), Vector2(192, 192))
	var normal: Image = AssetLookup.rolling_keg_frames(false).get_frame_texture(&"idle", 0).get_image()
	var turned: Image = AssetLookup.rolling_keg_frames(true).get_frame_texture(&"idle", 0).get_image()
	assert_gt(_mean_luma(turned), _mean_luma(normal) + 0.08, "the turned keg is clearly brighter")
	for kind: StringName in AssetLookup.PROJECTILE_SOUND_KINDS:
		assert_not_null(AssetLookup.projectile_sound(&"rolling_keg", kind), "keg %s" % kind)


func test_tiles_backdrop_and_choir() -> void:
	for tile: StringName in AssetLookup.NIGHT2_TILES:
		var tex: Texture2D = AssetLookup.night2_tile(tile)
		assert_not_null(tex, String(tile))
		if tex != null:
			assert_eq(tex.get_size(), Vector2(256, 296), "%s hex canvas" % tile)
	var back: Texture2D = AssetLookup.night2_backdrop()
	assert_not_null(back, "backdrop")
	if back != null:
		assert_eq(back.get_size(), Vector2(1920, 1080))
	for turned: bool in [false, true]:
		var choir: Texture2D = AssetLookup.quiet_choir(turned)
		assert_not_null(choir, "choir turned=%s" % turned)
		if choir != null:
			assert_eq(choir.get_size(), Vector2(480, 320))
	assert_true(Rect2(Vector2.ZERO, Vector2(1920, 1080)).has_point(AssetLookup.QUIET_CHOIR_FEET), "the choir stands on the backdrop")
	assert_null(AssetLookup.night2_tile(&"cobble"))


func test_story_panels_and_cues() -> void:
	for outro: bool in [false, true]:
		var count: int = AssetLookup.NIGHT2_OUTRO_PANELS if outro else AssetLookup.NIGHT2_INTRO_PANELS
		for i: int in range(1, count + 1):
			var tex: Texture2D = AssetLookup.night2_story_panel(outro, i)
			assert_not_null(tex, "%s %d" % ["outro" if outro else "intro", i])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(1920, 1080))
		assert_eq(AssetLookup.night2_story_art(outro, count + 1), "")
	assert_eq(AssetLookup.night2_story_art(false, 1), "night2/intro_01")
	assert_eq(AssetLookup.story_panel(&"", 0, "night2/outro_05"), AssetLookup.night2_story_panel(true, 5), "StoryPanelData.art finds them")
	var intro: AudioStream = AssetLookup.story_music(&"night2_intro")
	var approach: AudioStream = AssetLookup.story_music(&"night2_approach")
	assert_not_null(intro, "intro cue")
	assert_not_null(approach, "approach cue")
	if intro != null:
		assert_almost_eq(intro.get_length(), 30.0, 0.1, "intro: 6 Bells")
	if approach != null:
		assert_almost_eq(approach.get_length(), 25.0, 0.1, "approach: 5 Bells")


func test_every_sound_loads_and_loops_where_it_should() -> void:
	for sound_name: String in AssetLookup.NIGHT2_SOUNDS:
		var s: AudioStream = AssetLookup.night2_sound(sound_name)
		assert_not_null(s, sound_name)
		if s == null:
			continue
		assert_lt(s.get_length(), 5.0, "%s is a one-shot length" % sound_name)
		var wav: AudioStreamWAV = s as AudioStreamWAV
		if wav != null:
			var loops: bool = AssetLookup.NIGHT2_LOOPING_SOUNDS.has(sound_name)
			assert_eq(wav.loop_mode != AudioStreamWAV.LOOP_DISABLED, loops, "%s loop" % sound_name)
	assert_null(AssetLookup.night2_sound("bosses/old_gloam_rise"), "only Night 2 names")
	for sound_name: String in [
		"enemies/drayman_shove", "enemies/drayman_surface", "enemies/hop_bine_lash",
		"enemies/hop_bine_surface", "enemies/froth_swell", "enemies/froth_spatter",
		"enemies/head_of_froth_surface", "bosses/vat_ladle_sweep",
	]:
		assert_true(AssetLookup.NIGHT2_SOUNDS.has(sound_name), "%s listed" % sound_name)
		var s: AudioStream = AssetLookup.night2_sound(sound_name)
		assert_not_null(s, sound_name)
		if s != null:
			assert_lt(s.get_length(), 5.0, "%s is a one-shot length" % sound_name)


func _ogg_loop_flag(path: String) -> String:
	var text: String = FileAccess.get_file_as_string(path + ".import")
	for line: String in text.split("\n"):
		if line.begins_with("loop="):
			return line.strip_edges()
	return ""


func test_combat_stems_and_stings_load_and_match_night1_loops() -> void:
	assert_almost_eq(NightMusic.BELL_SECONDS, 5.0, 0.0001, "96 BPM, 8 beats a Bell")
	var lengths: Array[float] = []
	for layer: String in AssetLookup.NIGHT2_MUSIC_STEMS:
		var stream: AudioStreamOggVorbis = AssetLookup.night2_music(layer) as AudioStreamOggVorbis
		assert_not_null(stream, layer)
		if stream == null:
			continue
		lengths.append(stream.get_length())
		assert_true(stream.loop, "%s imports looped" % layer)
		assert_eq(_ogg_loop_flag("res://assets/music/night2/%s.ogg" % layer), "loop=true", "%s import loop" % layer)
		var night1: AudioStreamOggVorbis = load("res://assets/music/night1/%s.ogg" % layer) as AudioStreamOggVorbis
		assert_not_null(night1, "night1 %s" % layer)
		if night1 != null:
			assert_almost_eq(stream.get_length(), night1.get_length(), 0.05, "%s matches Night 1 length" % layer)
	assert_eq(lengths.size(), 4)
	for len_s: float in lengths:
		assert_almost_eq(len_s, 100.0, 0.05, "100 s loop")
		var bells: float = len_s / NightMusic.BELL_SECONDS
		assert_almost_eq(bells, roundf(bells), 0.01, "a whole number of Bells")
	var sting_pairs: Array[Array] = [
		["phase_sting", "sting_cracked", 4.0],
		["boss_defeated", "sting_defeated", 5.5],
	]
	for pair: Array in sting_pairs:
		var night2_name: String = str(pair[0])
		var night1_name: String = str(pair[1])
		var expect_s: float = float(pair[2])
		var sting: AudioStreamOggVorbis = AssetLookup.night2_music(night2_name) as AudioStreamOggVorbis
		assert_not_null(sting, night2_name)
		if sting != null:
			assert_almost_eq(sting.get_length(), expect_s, 0.05, "%s length" % night2_name)
			assert_false(sting.loop, "%s is a one-shot" % night2_name)
		assert_eq(_ogg_loop_flag("res://assets/music/night2/%s.ogg" % night2_name), "loop=false", "%s import" % night2_name)
		assert_eq(_ogg_loop_flag("res://assets/music/night1/%s.ogg" % night1_name), "loop=false", "Night 1 %s import" % night1_name)
	assert_null(AssetLookup.night2_music("intro"), "story cues are not combat tracks")


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.enemy_frames(&"drayman"))
	assert_null(AssetLookup.vat_mother_frames(2))
	assert_null(AssetLookup.night2_windup(&"hop_bine", &"hop_bine_pull"))
	assert_null(AssetLookup.rolling_keg_frames(true))
	assert_null(AssetLookup.night2_tile(&"wharf_planks"))
	assert_null(AssetLookup.night2_backdrop())
	assert_null(AssetLookup.quiet_choir(false))
	assert_null(AssetLookup.night2_story_panel(false, 1))
	assert_null(AssetLookup.night2_sound("bosses/vat_mother_keg_reverse"))
	assert_null(AssetLookup.night2_sound("enemies/drayman_shove"))
	assert_null(AssetLookup.night2_music("night"))
	assert_null(AssetLookup.story_music(&"night2_approach"))
	assert_null(AssetLookup.monster_windup_sound(&"vat_mother", &"vat_keg_roll"))


func _mean_luma(img: Image) -> float:
	var total: float = 0.0
	var n: int = 0
	for y: int in range(0, img.get_height(), 4):
		for x: int in range(0, img.get_width(), 4):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5:
				total += c.get_luminance()
				n += 1
	return total / maxf(1.0, n)
