extends GutTest
## Night 4 (the Foundry Locks) art and sound load headless through AssetLookup:
## the Unrung's two phases, the Night 4 monsters, wind-ups, tiles, backdrop and
## accents, the story panels, sounds and cues (art guide section 40), and every
## accessor gives null for a missing file.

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
	for id: StringName in AssetLookup.NIGHT4_ENEMIES:
		var size: Vector2 = Vector2(512, 592) if id == &"unrung" else Vector2(256, 296)
		_check_frames(AssetLookup.enemy_frames(id), String(id), size)


func test_unrung_has_two_phases_on_the_boss_canvas() -> void:
	for phase: int in range(1, AssetLookup.UNRUNG_PHASES + 1):
		_check_frames(AssetLookup.unrung_frames(phase), "unrung phase %d" % phase, Vector2(512, 592))
	assert_eq(AssetLookup.unrung_frames(1), AssetLookup.enemy_frames(&"unrung"), "phase 1 is the enemy frames")
	assert_null(AssetLookup.unrung_frames(0))
	assert_null(AssetLookup.unrung_frames(3))


func test_every_windup_holds_its_pose() -> void:
	for frames_name: StringName in AssetLookup.NIGHT4_WINDUPS:
		for intent: StringName in AssetLookup.NIGHT4_WINDUPS[frames_name]:
			var w: SpriteFrames = AssetLookup.night4_windup(frames_name, intent)
			assert_not_null(w, "%s %s" % [frames_name, intent])
			if w == null:
				continue
			assert_eq(w.get_frame_count(&"windup"), 2, "%s windup" % intent)
			assert_false(w.get_animation_loop(&"windup"), "%s windup plays once" % intent)
			assert_true(w.get_animation_loop(&"idle"), "%s idle holds" % intent)
			assert_eq(w.get_frame_texture(&"idle", 0), w.get_frame_texture(&"windup", 1), "%s holds frame 1" % intent)
			var monster: String = "unrung" if String(frames_name).begins_with("unrung") else String(frames_name)
			var sound: AudioStream = AssetLookup.monster_windup_sound(StringName(monster), intent)
			assert_not_null(sound, "%s wind-up sound" % intent)
			if sound != null:
				assert_almost_eq(sound.get_length(), 2.5, 0.01, "%s 2.5 s" % intent)
	assert_null(AssetLookup.night4_windup(&"slag_hauler", &"unrung_mould_pour"), "not one of the hauler's")


func test_tiles_backdrop_and_accents() -> void:
	for tile: StringName in AssetLookup.NIGHT4_TILES:
		var tex: Texture2D = AssetLookup.night4_tile(tile)
		assert_not_null(tex, String(tile))
		if tex != null:
			assert_eq(tex.get_size(), Vector2(256, 296), "%s hex canvas" % tile)
	var back: Texture2D = AssetLookup.night4_backdrop()
	assert_not_null(back, "backdrop")
	if back != null:
		assert_eq(back.get_size(), Vector2(1920, 1080))
	for art: StringName in AssetLookup.NIGHT4_ART_NAMES:
		var tex: Texture2D = AssetLookup.night4_art(art)
		assert_not_null(tex, String(art))
		if tex != null:
			assert_eq(tex.get_size(), Vector2(128, 128), "%s accent" % art)
	assert_null(AssetLookup.night4_tile(&"cobble"))
	assert_null(AssetLookup.night4_art(&"quiet_choir_watching"))


func test_story_panels_and_cues() -> void:
	for outro: bool in [false, true]:
		var count: int = AssetLookup.NIGHT4_OUTRO_PANELS if outro else AssetLookup.NIGHT4_INTRO_PANELS
		for i: int in range(1, count + 1):
			var tex: Texture2D = AssetLookup.night4_story_panel(outro, i)
			assert_not_null(tex, "%s %d" % ["outro" if outro else "intro", i])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(1920, 1080))
		assert_eq(AssetLookup.night4_story_art(outro, count + 1), "")
	assert_eq(AssetLookup.night4_story_art(false, 1), "night4/intro_01")
	assert_eq(AssetLookup.story_panel(&"", 0, "night4/outro_04"), AssetLookup.night4_story_panel(true, 4), "StoryPanelData.art finds them")
	var intro: AudioStream = AssetLookup.story_music(&"night4_intro")
	var approach: AudioStream = AssetLookup.story_music(&"night4_approach")
	assert_not_null(intro, "intro cue")
	assert_not_null(approach, "approach cue")
	if intro != null:
		assert_almost_eq(intro.get_length(), 30.0, 0.1, "intro: 6 Bells")
	if approach != null:
		assert_almost_eq(approach.get_length(), 25.0, 0.1, "approach: 5 Bells")


func test_combat_stems_and_stings() -> void:
	for stem: String in AssetLookup.NIGHT4_MUSIC_STEMS:
		var s: AudioStream = AssetLookup.night4_music(stem)
		assert_not_null(s, stem)
		if s == null:
			continue
		assert_almost_eq(s.get_length(), 100.0, 0.2, "%s: 20 Bells" % stem)
		var ogg: AudioStreamOggVorbis = s as AudioStreamOggVorbis
		if ogg != null:
			assert_true(ogg.loop, "%s loops" % stem)
	for sting: String in AssetLookup.NIGHT4_MUSIC_STINGS:
		var s: AudioStream = AssetLookup.night4_music(sting)
		assert_not_null(s, sting)
		if s != null:
			assert_lt(s.get_length(), 8.0, "%s is a sting" % sting)
			var ogg: AudioStreamOggVorbis = s as AudioStreamOggVorbis
			if ogg != null:
				assert_false(ogg.loop, "%s plays once" % sting)
	assert_null(AssetLookup.night4_music("night2_intro"))


func test_every_sound_loads_as_a_one_shot() -> void:
	for sound_name: String in AssetLookup.NIGHT4_SOUNDS:
		var s: AudioStream = AssetLookup.night4_sound(sound_name)
		assert_not_null(s, sound_name)
		if s == null:
			continue
		assert_lt(s.get_length(), 5.0, "%s is a one-shot length" % sound_name)
		var wav: AudioStreamWAV = s as AudioStreamWAV
		if wav != null:
			assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s is a one-shot" % sound_name)
	assert_null(AssetLookup.night4_sound("bosses/vat_mother_rise"), "only Night 4 names")


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.enemy_frames(&"slag_hauler"))
	assert_null(AssetLookup.unrung_frames(2))
	assert_null(AssetLookup.night4_windup(&"riveter", &"riveter_plate"))
	assert_null(AssetLookup.night4_tile(&"foundry_floor"))
	assert_null(AssetLookup.night4_backdrop())
	assert_null(AssetLookup.night4_art(&"barnacle_shell"))
	assert_null(AssetLookup.night4_story_panel(false, 1))
	assert_null(AssetLookup.night4_sound("bosses/unrung_near_ring"))
	assert_null(AssetLookup.night4_music("boss"))
	assert_null(AssetLookup.story_music(&"night4_approach"))
	assert_null(AssetLookup.monster_windup_sound(&"unrung", &"unrung_mould_pour"))
