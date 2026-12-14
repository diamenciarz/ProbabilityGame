extends GutTest
## The Night 1 outro ends on the Scrap Shepherd (panel_10, first-night.md 3.7
## row 4), every outro panel is timed like the rest, and the boss approach
## has its 25 s wrong-toll cue on the Night 1 Bell grid. Missing music gives null.

const OUTRO: String = "res://data/campaign/night1_outro.tres"


func after_each() -> void:
	AssetLookup.enabled = true


func test_outro_ends_on_the_scrap_shepherd() -> void:
	var seq: StorySequenceData = load(OUTRO) as StorySequenceData
	assert_eq(seq.panels.size(), 4)
	var last: StoryPanelData = seq.panels[3]
	assert_true(last.caption.contains("Scrap Shepherd"), "the line from 3.7")
	assert_eq(AssetLookup.story_panel_path(seq.id, 3, last.art), "res://assets/story/night1/panel_10.png")
	var tex: Texture2D = AssetLookup.story_panel(seq.id, 3, last.art)
	assert_not_null(tex, "panel_10 resolves")
	if tex != null:
		assert_eq(tex.get_size(), Vector2(1920, 1080))


func test_outro_panels_share_one_duration() -> void:
	var seq: StorySequenceData = load(OUTRO) as StorySequenceData
	for p: StoryPanelData in seq.panels:
		assert_almost_eq(p.seconds, seq.panels[0].seconds, 0.01, "same time as the other outro panels")
	assert_almost_eq(seq.total_seconds(), 40.0, 2.0, "about 40 s")


func test_approach_cue_is_on_the_bell_grid() -> void:
	var cue: AudioStream = AssetLookup.story_music(&"night1_approach")
	assert_not_null(cue, "approach cue")
	if cue != null:
		assert_between(cue.get_length(), 20.0, 30.0, "20 to 30 s")
		assert_almost_eq(fmod(cue.get_length() + 0.025, 5.0), 0.025, 0.05, "whole Bells, so boss.ogg starts on its Bell")


func test_missing_approach_cue_gives_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_music(&"night1_approach"))
