extends GutTest
## Combat juice helpers and painted screen art (art guide section 43).
## Backdrops and banners load through AssetLookup, and every juice helper
## runs headless with no board.

const BACKDROP_SIZE: Vector2 = Vector2(1920, 1080)
const BACKDROPS: Array[StringName] = [
	&"title_backdrop", &"long_night_rest_backdrop", &"victory_backdrop", &"defeat_backdrop",
]
const BANNERS: Array[StringName] = [
	&"long_night_rest_banner", &"victory_banner", &"defeat_banner",
]


func after_each() -> void:
	AssetLookup.enabled = true


func test_screen_backdrops_and_banners_load() -> void:
	for stem: StringName in BACKDROPS:
		var tex: Texture2D = AssetLookup.screen_art(stem)
		assert_not_null(tex, String(stem))
		if tex != null:
			assert_eq(tex.get_size(), BACKDROP_SIZE, "%s is 1920x1080" % stem)
	assert_not_null(AssetLookup.title_backdrop(), "title_backdrop")
	assert_not_null(AssetLookup.long_night_rest_backdrop(), "long_night_rest_backdrop")
	assert_not_null(AssetLookup.victory_backdrop(), "victory_backdrop")
	assert_not_null(AssetLookup.defeat_backdrop(), "defeat_backdrop")
	assert_eq(AssetLookup.outcome_backdrop(true), AssetLookup.victory_backdrop())
	assert_eq(AssetLookup.outcome_backdrop(false), AssetLookup.defeat_backdrop())
	for stem: StringName in BANNERS:
		var tex: Texture2D = AssetLookup.screen_art(stem)
		assert_not_null(tex, String(stem))
		if tex != null:
			assert_gt(tex.get_width(), 0, "%s width" % stem)
			assert_gt(tex.get_height(), 0, "%s height" % stem)
	assert_not_null(AssetLookup.long_night_rest_banner(), "long_night_rest_banner")
	assert_not_null(AssetLookup.victory_banner(), "victory_banner")
	assert_not_null(AssetLookup.defeat_banner(), "defeat_banner")
	assert_eq(AssetLookup.outcome_banner(true), AssetLookup.victory_banner())
	assert_eq(AssetLookup.outcome_banner(false), AssetLookup.defeat_banner())
	assert_null(AssetLookup.screen_art(&"missing_screen"), "unknown stem")


func test_screen_art_returns_null_when_lookup_is_off() -> void:
	AssetLookup.enabled = false
	for stem: StringName in BACKDROPS:
		assert_null(AssetLookup.screen_art(stem), String(stem))
	for stem: StringName in BANNERS:
		assert_null(AssetLookup.screen_art(stem), String(stem))
	assert_null(AssetLookup.title_backdrop())
	assert_null(AssetLookup.long_night_rest_backdrop())
	assert_null(AssetLookup.long_night_rest_banner())
	assert_null(AssetLookup.victory_backdrop())
	assert_null(AssetLookup.victory_banner())
	assert_null(AssetLookup.defeat_backdrop())
	assert_null(AssetLookup.defeat_banner())
	assert_null(AssetLookup.outcome_backdrop(true))
	assert_null(AssetLookup.outcome_banner(false))


func test_hitstop_scales_with_hit_weight() -> void:
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"standard"), 30)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"heavy"), 50)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"crit"), 60)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"boss_phase"), 80)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"friendly_fire"), 40)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"collision"), 50)
	assert_eq(CombatJuice.hitstop_ms_for_weight(&"unknown"), 0)
	assert_eq(CombatJuice.hit_weight(3, false, false, false), &"standard")
	assert_eq(CombatJuice.hit_weight(5, false, false, false), &"heavy")
	assert_eq(CombatJuice.hit_weight(8, false, false, false), &"crit")
	assert_eq(CombatJuice.hit_weight(2, false, false, true), &"crit")
	assert_eq(CombatJuice.hit_weight(9, true, false, true), &"friendly_fire")
	assert_eq(CombatJuice.hit_weight(9, false, true, true), &"collision")
	var still: Dictionary = CombatJuice.knock_profile(&"crit", true)
	assert_eq(float(still["bump_px"]), 0.0)
	var punch: Dictionary = CombatJuice.knock_profile(&"crit", false)
	assert_gt(float(punch["bump_px"]), 0.0)


func test_combo_pop_stagger_and_formatting() -> void:
	assert_eq(CombatJuice.pop_label(&"combo", 3), "COMBO x3")
	assert_eq(CombatJuice.pop_label(&"misfire"), "MISFIRE!")
	assert_eq(CombatJuice.pop_label(&"collision"), "COLLISION!")
	assert_eq(CombatJuice.pop_label(&"guard", 4), "GUARD 4")
	assert_eq(CombatJuice.pop_label(&"dice"), "DICE HIT")
	assert_eq(CombatJuice.next_combo(0, 0), 1)
	assert_eq(CombatJuice.next_combo(1, 200), 2)
	assert_eq(CombatJuice.next_combo(2, CombatJuice.COMBO_WINDOW_MS + 1), 1)
	assert_false(CombatJuice.combo_ready(1))
	assert_true(CombatJuice.combo_ready(2))
	var y0: float = CombatJuice.pop_stagger_y(0, 40)
	var y1: float = CombatJuice.pop_stagger_y(1, 40)
	var y2: float = CombatJuice.pop_stagger_y(2, 40)
	assert_lt(y1, y0, "later pops sit higher")
	assert_lt(y2, y1, "stack stays non-overlapping")
	assert_almost_eq(CombatJuice.pop_scale_at(0.0, false), 0.55, 0.001)
	assert_almost_eq(CombatJuice.pop_scale_at(0.5, true), 1.0, 0.001)


func test_boss_phase_banner_and_flair_trigger_headless() -> void:
	var banner: Dictionary = CombatJuice.boss_phase_banner(&"old_gloam", &"cracked", "Cracked", "Old Gloam")
	assert_eq(str(banner["title"]), "Cracked")
	assert_eq(str(banner["subtitle"]), "Old Gloam")
	assert_true(bool(banner["known_boss"]))
	for id: StringName in [&"old_gloam", &"vat_mother", &"auditor", &"the_unrung", &"precentor"]:
		var row: Dictionary = CombatJuice.boss_phase_banner(id, &"phase", "", "")
		assert_true(bool(row["known_boss"]), String(id))
		assert_false(str(row["title"]).is_empty(), String(id))
	var feel: GameFeel = GameFeel.new()
	feel.muted = true
	feel.clock_ms = 10000
	add_child_autofree(feel)
	feel.boss_phase_break(7, &"boiling_over", 1)
	assert_eq(str(feel.last_phase_banner.get("phase_id", "")), "boiling_over")
	assert_false(str(feel.last_phase_banner.get("title", "")).is_empty())


func test_telegraph_urgency_and_friendly_fire_highlight() -> void:
	assert_eq(CombatJuice.telegraph_urgency(1.5), 0.0)
	assert_almost_eq(CombatJuice.telegraph_urgency(1.0), 0.0, 0.001)
	assert_gt(CombatJuice.telegraph_urgency(0.4), 0.0)
	assert_almost_eq(CombatJuice.telegraph_urgency(0.0), 1.0, 0.001)
	assert_eq(IntentTelegraphArt.urgency(2.0), 0.0)
	assert_almost_eq(IntentTelegraphArt.escalate_window(), 0.75, 0.001)
	assert_almost_eq(CombatJuice.telegraph_urgency_pulse(0.2, true), 1.0, 0.001)
	assert_gt(CombatJuice.telegraph_urgency_pulse(0.2, false), 0.0)
	var none: Array[Dictionary] = []
	assert_eq(CombatJuice.telegraph_overlap_kind(none), &"none")
	var hero_rows: Array[Dictionary] = [{"hero": true, "enemy": false, "owner": false}]
	assert_eq(CombatJuice.telegraph_overlap_kind(hero_rows), &"hero")
	var enemy_rows: Array[Dictionary] = [{"hero": false, "enemy": true, "owner": false}]
	assert_eq(CombatJuice.telegraph_overlap_kind(enemy_rows), &"enemy")
	var owner_rows: Array[Dictionary] = [{"hero": false, "enemy": true, "owner": true}]
	assert_eq(CombatJuice.telegraph_overlap_kind(owner_rows), &"none")
	assert_eq(CombatJuice.overlap_outline(&"hero", FightPalette.MARKED), FightPalette.HOSTILE)
	assert_eq(CombatJuice.overlap_outline(&"enemy", FightPalette.MARKED), FightPalette.LAMP)
	assert_eq(CombatJuice.overlap_outline(&"none", FightPalette.MARKED), FightPalette.MARKED)


func test_status_cues_cover_signature_families() -> void:
	var families: Dictionary[StringName, StringName] = {
		&"curdled": &"cheese", &"lulled": &"milk", &"proving": &"broth", &"salted": &"brine",
		&"slag": &"tallow", &"pressure": &"steam", &"blotted": &"soot", &"knell": &"bell_resonance",
		&"brace": &"hold", &"policy": &"indemnity", &"detune": &"detune",
	}
	for id: StringName in families:
		var cue: Dictionary = CombatJuice.status_cue(id)
		assert_eq(StringName(str(cue["family"])), families[id], String(id))
		assert_false(str(cue["shape"]).is_empty(), String(id))
		var col: Color = cue["colour"] as Color
		assert_gt(col.a, 0.0, String(id))
	var brine: Dictionary = CombatJuice.status_cue(&"", &"brine")
	assert_eq(StringName(str(brine["family"])), &"brine")
