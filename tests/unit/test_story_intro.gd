extends GutTest
## The Night 1 story intro (first-night.md 3.1, art guide section 19): eight
## timed panels of about 60 s with narration of about 150 words and a camera
## move on each, the bridge last, and its 60 s music cue on the Night 1 Bell
## grid. Missing music gives null.

const INTRO: String = "res://data/campaign/night1_intro.tres"
const ORDER: Array[String] = ["night1/panel_01", "night1/panel_02", "night1/intro_leviathan", "night1/panel_03",
		"night1/panel_04", "night1/intro_choir", "night1/intro_precentor", "night1/panel_05"]


func after_each() -> void:
	AssetLookup.enabled = true


func _intro() -> StorySequenceData:
	return load(INTRO) as StorySequenceData


func test_eight_panels_in_story_order_ending_on_the_bridge() -> void:
	var seq: StorySequenceData = _intro()
	assert_eq(seq.panels.size(), 8)
	for i: int in seq.panels.size():
		assert_eq(seq.panels[i].art, ORDER[i], "panel %d" % (i + 1))
	assert_true(AssetLookup.story_panel_path(seq.id, 7, seq.panels[7].art).contains(AssetLookup.BRIDGE_PANEL), "ends on the bridge")


func test_about_sixty_seconds_and_150_words() -> void:
	var seq: StorySequenceData = _intro()
	assert_almost_eq(seq.total_seconds(), 60.0, 2.0, "about 60 s")
	var words: int = 0
	for line: String in seq.narration():
		var n: int = line.split(" ", false).size()
		assert_between(n, 8, 30, "one or two short lines: %s" % line)
		words += n
	assert_between(words, 120, 170, "about 150 words")
	for p: StoryPanelData in seq.panels:
		assert_gt(p.seconds, 4.0, "%s is timed" % p.art)


func test_the_narration_sets_up_the_story() -> void:
	var text: String = " ".join(_intro().narration())
	for must: String in ["Lockhaven", "Constant", "five seconds", "Leviathan", "veins", "Quiet Choir", "Tallow Reach"]:
		assert_true(text.contains(must), "narration names %s" % must)
	assert_false(text.contains("Precentor"), "the Precentor is glimpsed, not named")


func test_every_panel_moves_and_the_picture_covers_the_frame() -> void:
	var size: Vector2 = Vector2(1280, 720)
	for p: StoryPanelData in _intro().panels:
		assert_true(not is_equal_approx(p.zoom_from, p.zoom_to) or not p.focus_from.is_equal_approx(p.focus_to), "%s moves" % p.art)
		for t: float in [0.0, 0.5, 1.0]:
			var cam: Dictionary = p.camera(t, size)
			var z: float = cam["zoom"]
			var off: Vector2 = cam["offset"]
			assert_true(z >= 1.0 and z <= 1.3, "%s zooms slowly" % p.art)
			assert_true(off.x <= 0.001 and off.y <= 0.001, "%s: no gap at the top left" % p.art)
			assert_true(off.x + size.x * z >= size.x - 0.001 and off.y + size.y * z >= size.y - 0.001, "%s: no gap at the bottom right" % p.art)


func test_intro_music_is_a_sixty_second_cue() -> void:
	var cue: AudioStream = AssetLookup.story_music(&"night1_intro")
	assert_not_null(cue, "intro cue")
	if cue != null:
		assert_almost_eq(cue.get_length(), 60.0, 0.05, "12 Bells of 5 s")
		assert_almost_eq(fmod(cue.get_length(), 5.0), 0.0, 0.05, "ends on the Bell grid, so the Night music starts on its Bell")


func test_missing_music_gives_null() -> void:
	assert_null(AssetLookup.story_music(&"night1_outro"), "no cue for the outro")
	assert_null(AssetLookup.story_music(&"no_such_sequence"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_music(&"night1_intro"), "missing file gives null")
