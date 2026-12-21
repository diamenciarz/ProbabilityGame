extends GutTest
## Night 5 (the Constant) art and sound load headless through AssetLookup:
## the Precentor's phases, the Night 5 monsters, wind-ups, the tiles, backdrop,
## Tuning Weights, Leviathan eyes and Detune fork, the story panels, sounds and
## cues (art guide section 42), and every accessor gives null for a missing file.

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
	for id: StringName in AssetLookup.NIGHT5_ENEMIES:
		var size: Vector2 = Vector2(512, 592) if id == &"precentor" else Vector2(256, 296)
		_check_frames(AssetLookup.enemy_frames(id), String(id), size)


func test_precentor_has_three_phases_on_the_boss_canvas() -> void:
	for phase: int in range(1, AssetLookup.PRECENTOR_PHASES + 1):
		_check_frames(AssetLookup.precentor_frames(phase), "precentor phase %d" % phase, Vector2(512, 592))
	assert_eq(AssetLookup.precentor_frames(1), AssetLookup.enemy_frames(&"precentor"), "phase 1 is the enemy frames")
	assert_null(AssetLookup.precentor_frames(0))
	assert_null(AssetLookup.precentor_frames(4))
	var idle: Image = AssetLookup.precentor_frames(1).get_frame_texture(&"idle", 0).get_image()
	var down: Image = AssetLookup.precentor_frames(1).get_frame_texture(&"down", 2).get_image()
	assert_lt(float(down.get_used_rect().size.y), float(idle.get_used_rect().size.y) * 0.85, "the Precentor kneels when brought home")


func test_every_windup_holds_its_pose() -> void:
	for frames_name: StringName in AssetLookup.NIGHT5_WINDUPS:
		for intent: StringName in AssetLookup.NIGHT5_WINDUPS[frames_name]:
			var w: SpriteFrames = AssetLookup.night5_windup(frames_name, intent)
			assert_not_null(w, "%s %s" % [frames_name, intent])
			if w == null:
				continue
			assert_eq(w.get_frame_count(&"windup"), 2, "%s windup" % intent)
			assert_false(w.get_animation_loop(&"windup"), "%s windup plays once" % intent)
			assert_true(w.get_animation_loop(&"idle"), "%s idle holds" % intent)
			assert_eq(w.get_frame_texture(&"idle", 0), w.get_frame_texture(&"windup", 1), "%s holds frame 1" % intent)
			var monster: String = "precentor" if String(frames_name).begins_with("precentor") else String(frames_name)
			var sound: AudioStream = AssetLookup.monster_windup_sound(StringName(monster), intent)
			assert_not_null(sound, "%s wind-up sound" % intent)
			if sound != null:
				assert_almost_eq(sound.get_length(), 2.5, 0.01, "%s 2.5 s" % intent)
	assert_null(AssetLookup.night5_windup(&"hush_acolyte", &"precentor_downbeat"), "not one of the acolyte's")


func test_tiles_backdrop_weights_eyes_and_fork() -> void:
	for tile: StringName in AssetLookup.NIGHT5_TILES:
		var tex: Texture2D = AssetLookup.night5_tile(tile)
		assert_not_null(tex, String(tile))
		if tex != null:
			assert_eq(tex.get_size(), Vector2(256, 296), "%s hex canvas" % tile)
	var back: Texture2D = AssetLookup.night5_backdrop()
	assert_not_null(back, "backdrop")
	if back != null:
		assert_eq(back.get_size(), Vector2(1920, 1080))
	for art: StringName in AssetLookup.NIGHT5_ARTS:
		assert_not_null(AssetLookup.night5_art(art), String(art))
	var brass: Texture2D = AssetLookup.night5_art(&"brass_weight")
	var iron: Texture2D = AssetLookup.night5_art(&"iron_weight")
	assert_not_null(brass)
	assert_not_null(iron)
	if brass != null and iron != null:
		assert_eq(brass.get_size(), iron.get_size(), "the Weights share a canvas")
		assert_eq(_opaque_count(brass.get_image()), _opaque_count(iron.get_image()), "identical silhouette")
		assert_gt(_mean_luma(brass.get_image()), _mean_luma(iron.get_image()) + 0.04, "brass is warmer and brighter than iron")
	assert_null(AssetLookup.night5_tile(&"cobble"))
	assert_null(AssetLookup.night5_art(&"gold_weight"))


func test_story_panels_and_cues() -> void:
	for outro: bool in [false, true]:
		var count: int = AssetLookup.NIGHT5_OUTRO_PANELS if outro else AssetLookup.NIGHT5_INTRO_PANELS
		for i: int in range(1, count + 1):
			var tex: Texture2D = AssetLookup.night5_story_panel(outro, i)
			assert_not_null(tex, "%s %d" % ["outro" if outro else "intro", i])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(1920, 1080))
		assert_eq(AssetLookup.night5_story_art(outro, count + 1), "")
	assert_eq(AssetLookup.night5_story_art(false, 1), "night5/intro_01")
	assert_eq(AssetLookup.story_panel(&"", 0, "night5/outro_04"), AssetLookup.night5_story_panel(true, 4), "StoryPanelData.art finds them")
	var intro: AudioStream = AssetLookup.story_music(&"night5_intro")
	var approach: AudioStream = AssetLookup.story_music(&"night5_approach")
	assert_not_null(intro, "intro cue")
	assert_not_null(approach, "approach cue")
	if intro != null:
		assert_almost_eq(intro.get_length(), 30.0, 0.1, "intro: 6 Bells")
	if approach != null:
		assert_almost_eq(approach.get_length(), 25.0, 0.1, "approach: 5 Bells")


func test_music_stems_and_stings() -> void:
	for cue: StringName in AssetLookup.NIGHT5_MUSIC_CUES:
		var s: AudioStream = AssetLookup.night5_music(cue)
		assert_not_null(s, String(cue))
		if s == null:
			continue
		var ogg: AudioStreamOggVorbis = s as AudioStreamOggVorbis
		assert_not_null(ogg, "%s is OGG" % cue)
		if ogg == null:
			continue
		var loops: bool = AssetLookup.NIGHT5_LOOPING_MUSIC.has(cue)
		assert_eq(ogg.loop, loops, "%s loop" % cue)
	var ambience: AudioStream = AssetLookup.night5_music(&"ambience")
	if ambience != null:
		assert_almost_eq(ambience.get_length(), 100.0, 0.2, "combat stems: 20 Bells")
	var defeated: AudioStream = AssetLookup.night5_music(&"boss_defeated")
	if defeated != null:
		assert_gt(defeated.get_length(), 5.0, "the Constant rings true")
	assert_null(AssetLookup.night5_music(&"menu"))


func test_every_sound_loads() -> void:
	for sound_name: String in AssetLookup.NIGHT5_SOUNDS:
		var s: AudioStream = AssetLookup.night5_sound(sound_name)
		assert_not_null(s, sound_name)
		if s == null:
			continue
		assert_lt(s.get_length(), 5.0, "%s is a one-shot length" % sound_name)
		var wav: AudioStreamWAV = s as AudioStreamWAV
		if wav != null:
			assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s is a one-shot" % sound_name)
	assert_null(AssetLookup.night5_sound("bosses/old_gloam_rise"), "only Night 5 names")


func test_night5_art_table_and_district_tiles_resolve() -> void:
	var table: NightArt = NightArt.for_night(5)
	assert_not_null(table)
	var ids: Array[StringName] = [
		&"call_the_deep", &"detune", &"tendril_sweep",
		&"precentor_downbeat", &"precentor_hush", &"precentor_detune", &"precentor_baton_jab",
		&"precentor_off_beat_toll", &"precentor_double_detune",
		&"leviathan_mooring_throw", &"leviathan_palm_slam", &"leviathan_tidal_drag",
	]
	for id: StringName in ids:
		assert_true(table.intents.has(id), "%s has a row in night5_art" % id)
		var fill: String = String(table.intents[id]["hex_fill"])
		assert_true(fill == "aimed_hex_fill" or fill == "marked_hex_fill", "%s uses a shared telegraph fill" % id)
	assert_true(table.phases.has(&"overture"))
	assert_true(table.phases.has(&"counter_peal"))
	assert_true(table.phases.has(&"last_verse"))
	assert_eq(AssetLookup.district_tile(&"the_constant", "tile_floor_cobble"), AssetLookup.night5_tile(&"tower_stone"))
	assert_eq(AssetLookup.district_tile(&"the_constant", "tile_water_canal"), AssetLookup.night5_tile(&"moat_canal"))
	assert_eq(AssetLookup.district_tile(&"the_constant", "tile_wall"), AssetLookup.night5_tile(&"bell_pillar"))
	assert_eq(AssetLookup.district_backdrop(&"the_constant"), AssetLookup.night5_backdrop())
	assert_not_null(AssetLookup.monster_windup_sound(&"precentor", &"precentor_downbeat"))
	assert_not_null(AssetLookup.monster_windup_sound(&"hush_acolyte", &"detune"))


## Gameplay intents that have no pose of their own use the shipped wind-up.
const PRECENTOR_WINDUP: Dictionary[StringName, StringName] = {
	&"precentor_hush": &"precentor_choir_chord",
	&"precentor_off_beat_toll": &"precentor_choir_chord",
	&"precentor_baton_jab": &"precentor_downbeat",
	&"precentor_double_detune": &"precentor_detune",
}


func test_precentor_fight_intents_use_the_shipped_windup() -> void:
	var frames_names: Array[StringName] = [&"precentor", &"precentor_phase2", &"precentor_phase3"]
	for intent_id: StringName in PRECENTOR_WINDUP:
		var art: StringName = PRECENTOR_WINDUP[intent_id]
		assert_eq(String(NightArt.for_night(5).intents[intent_id].get("windup", "")), String(art), "%s aliases in night5_art" % intent_id)
		assert_eq(AssetLookup.night5_windup_intent(intent_id), art)
		for frames_name: StringName in frames_names:
			var posed: SpriteFrames = IntentTelegraphArt.windup(frames_name, intent_id)
			var shipped: SpriteFrames = AssetLookup.night5_windup(frames_name, art)
			assert_not_null(posed, "%s %s wind-up" % [frames_name, intent_id])
			assert_eq(posed, shipped, "%s %s uses %s" % [frames_name, intent_id, art])
		var sound: AudioStream = AssetLookup.monster_windup_sound(&"precentor", intent_id)
		assert_not_null(sound, "%s wind-up sound" % intent_id)
		assert_eq(sound, AssetLookup.monster_windup_sound(&"precentor", art))


func test_detune_badge_and_slumber_eye_close_are_wired() -> void:
	var hud: FightHud = FightHud.new()
	var fork: Texture2D = hud.detune_badge()
	assert_eq(FightHud.DETUNE_BADGE, &"detune_fork_icon")
	assert_not_null(fork, "detune_fork_icon.png on the badge")
	assert_eq(fork, AssetLookup.night5_art(&"detune_fork_icon"))
	var singer: UnitView = UnitView.new()
	assert_eq(singer.detune_icon(), fork, "the singer wears the same fork")
	var close: AudioStream = hud.eye_close_sound()
	assert_eq(FightHud.EYE_CLOSE_SFX, "bosses/leviathan_eye_close")
	assert_not_null(close, "leviathan_eye_close.wav")
	assert_eq(close, AssetLookup.night5_sound("bosses/leviathan_eye_close"))
	hud.free()
	singer.free()


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.enemy_frames(&"hush_acolyte"))
	assert_null(AssetLookup.precentor_frames(2))
	assert_null(AssetLookup.night5_windup(&"leviathan_tendril", &"tendril_slam"))
	assert_null(AssetLookup.night5_tile(&"tower_stone"))
	assert_null(AssetLookup.night5_backdrop())
	assert_null(AssetLookup.night5_art(&"brass_weight"))
	assert_null(AssetLookup.night5_story_panel(false, 1))
	assert_null(AssetLookup.night5_sound("props/tuning_weight_clang"))
	assert_null(AssetLookup.night5_music(&"boss"))
	assert_null(AssetLookup.story_music(&"night5_approach"))
	assert_null(AssetLookup.monster_windup_sound(&"precentor", &"precentor_downbeat"))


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


func _opaque_count(img: Image) -> int:
	var n: int = 0
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.5:
				n += 1
	return n
