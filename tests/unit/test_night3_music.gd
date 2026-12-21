extends GutTest
## Night 3 (the Chancery Cut) combat stems and stings load through AssetLookup
## (art guide section 39). Stems loop at 100 s; stings play once.


func after_each() -> void:
	AssetLookup.enabled = true


func _ogg_loop_flag(path: String) -> String:
	var text: String = FileAccess.get_file_as_string(path + ".import")
	for line: String in text.split("\n"):
		if line.begins_with("loop="):
			return line.strip_edges()
	return ""


func test_combat_stems_and_stings_load() -> void:
	assert_almost_eq(NightMusic.BELL_SECONDS, 5.0, 0.0001, "96 BPM, 8 beats a Bell")
	var lengths: Array[float] = []
	for layer: String in AssetLookup.NIGHT3_MUSIC_STEMS:
		var stream: AudioStreamOggVorbis = AssetLookup.night3_music(layer) as AudioStreamOggVorbis
		assert_not_null(stream, layer)
		if stream == null:
			continue
		lengths.append(stream.get_length())
		assert_gt(stream.get_length(), 0.0, "%s is non-empty" % layer)
		assert_true(stream.loop, "%s imports looped" % layer)
		assert_eq(_ogg_loop_flag("res://assets/music/night3/%s.ogg" % layer), "loop=true", "%s import loop" % layer)
		var night1: AudioStreamOggVorbis = load("res://assets/music/night1/%s.ogg" % layer) as AudioStreamOggVorbis
		assert_not_null(night1, "night1 %s" % layer)
		if night1 != null:
			assert_almost_eq(stream.get_length(), night1.get_length(), 0.05, "%s matches Night 1 length" % layer)
	assert_eq(lengths.size(), 4)
	for len_s: float in lengths:
		assert_almost_eq(len_s, 100.0, 0.05, "100 s loop")
		var bells: float = len_s / NightMusic.BELL_SECONDS
		assert_almost_eq(bells, roundf(bells), 0.01, "a whole number of Bells")
	var sting_lengths: Dictionary[String, float] = {
		"phase_sting": 4.0,
		"boss_defeated": 6.5,
	}
	for sting_name: String in AssetLookup.NIGHT3_MUSIC_STINGS:
		var sting: AudioStreamOggVorbis = AssetLookup.night3_music(sting_name) as AudioStreamOggVorbis
		assert_not_null(sting, sting_name)
		if sting != null:
			assert_gt(sting.get_length(), 0.0, "%s is non-empty" % sting_name)
			assert_almost_eq(sting.get_length(), sting_lengths[sting_name], 0.05, "%s length" % sting_name)
			assert_false(sting.loop, "%s is a one-shot" % sting_name)
		assert_eq(_ogg_loop_flag("res://assets/music/night3/%s.ogg" % sting_name), "loop=false", "%s import" % sting_name)
	assert_null(AssetLookup.night3_music("intro"), "story cues are not combat tracks")
	assert_null(AssetLookup.night3_music("approach"), "story cues are not combat tracks")


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.night3_music("night"))
	assert_null(AssetLookup.night3_music("phase_sting"))
