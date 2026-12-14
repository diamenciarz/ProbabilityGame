extends GutTest
## Night 1 intent readability art (art guide section 35): every Night 1 intent
## has a kind and its wind-ups, the glyphs, rim and ticks load, the kinds agree
## with the intent data, wind-ups differ in silhouette, and every accessor gives
## null or empty when its entry or file is missing.

const NIGHT1_ENEMIES: Array[StringName] = [&"spawnling", &"drowned_citizen", &"brinebloat", &"lamprey", &"choir_singer", &"toll_taker", &"old_gloam"]
const BOSS_FRAMES: Array[StringName] = [&"old_gloam", &"old_gloam_phase2", &"old_gloam_phase3"]


func after_each() -> void:
	AssetLookup.enabled = true


func _night1_intents() -> Dictionary[StringName, IntentData]:
	var out: Dictionary[StringName, IntentData] = {}
	for id: StringName in NIGHT1_ENEMIES:
		var e: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
		for x: IntentData in e.listed_intents():
			out[x.id] = x
	return out


func test_table_covers_every_night1_intent() -> void:
	assert_not_null(IntentTelegraphArt.table(), "table loads")
	var intents: Dictionary[StringName, IntentData] = _night1_intents()
	assert_eq(intents.size(), 36, "36 Night 1 intents")
	for id: StringName in intents:
		assert_false(IntentTelegraphArt.entry(id).is_empty(), "entry for %s" % id)


func test_table_kind_matches_the_intent_data() -> void:
	var intents: Dictionary[StringName, IntentData] = _night1_intents()
	for id: StringName in intents:
		var d: IntentData = intents[id]
		assert_eq(StringName(str(IntentTelegraphArt.entry(id)["kind"])), IntentTelegraphArt.derive_kind(d), "kind of %s" % id)
		assert_eq(IntentTelegraphArt.kind(d), IntentTelegraphArt.derive_kind(d))


func test_every_kind_glyph_rim_and_ticks_load() -> void:
	for k: StringName in IntentTelegraphArt.KINDS:
		var tex: Texture2D = IntentTelegraphArt.kind_glyph(k)
		assert_not_null(tex, "glyph %s" % k)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(128, 128))
	var rim: Texture2D = IntentTelegraphArt.escalate_rim()
	assert_not_null(rim, "escalation rim")
	if rim != null:
		assert_eq(rim.get_size(), Vector2(256, 296), "rim on the hex canvas")
	var ticks: AudioStreamWAV = IntentTelegraphArt.final_ticks() as AudioStreamWAV
	assert_not_null(ticks, "final ticks")
	if ticks != null:
		assert_almost_eq(ticks.get_length(), 0.75, 0.02, "ticks fill the 0.75 s window")


func test_every_wind_up_loads_with_both_animations() -> void:
	var count: int = 0
	for id: StringName in IntentTelegraphArt.intent_ids():
		var w: Dictionary = IntentTelegraphArt.entry(id)["windups"]
		assert_false(w.is_empty(), "%s has a wind-up" % id)
		for fname: String in w:
			var frames: SpriteFrames = IntentTelegraphArt.windup(StringName(fname), id)
			assert_not_null(frames, "wind-up %s / %s" % [fname, id])
			if frames == null:
				continue
			count += 1
			assert_eq(frames.get_frame_count(IntentTelegraphArt.WINDUP_ANIM), 2)
			assert_true(frames.has_animation(&"idle"), "idle holds the pose")
			assert_false(frames.get_animation_loop(IntentTelegraphArt.WINDUP_ANIM))
	assert_eq(count, 40, "40 wind-ups")


## Held wind-up poses of one monster differ from idle and from each other in
## silhouette. Old Gloam's bell body may not move (its clapper hangs on a fixed
## hinge), so its poses are compared by image instead: tentacles and accents.
func test_wind_ups_differ_per_intent() -> void:
	var by_frames: Dictionary[StringName, Array] = {}
	for id: StringName in IntentTelegraphArt.intent_ids():
		var w: Dictionary = IntentTelegraphArt.entry(id)["windups"]
		for fname: String in w:
			if not by_frames.has(StringName(fname)):
				by_frames[StringName(fname)] = []
			by_frames[StringName(fname)].append(id)
	for fname: StringName in by_frames:
		var folder: String = "old_gloam" if String(fname).begins_with("old_gloam") else String(fname)
		var idle: Texture2D = load("res://assets/sprites/enemies/%s/%s_idle_1.png" % [folder, fname]) as Texture2D
		var imgs: Array[Image] = [_small(idle)]
		var names: Array[String] = ["idle"]
		for id: StringName in by_frames[fname]:
			var frames: SpriteFrames = IntentTelegraphArt.windup(fname, id)
			imgs.append(_small(frames.get_frame_texture(IntentTelegraphArt.WINDUP_ANIM, 1)))
			names.append(String(id))
		for a: int in imgs.size():
			for b: int in range(a + 1, imgs.size()):
				if BOSS_FRAMES.has(fname):
					assert_gt(_mean_diff(imgs[a], imgs[b]), 2.0, "%s: %s and %s differ" % [fname, names[a], names[b]])
				else:
					assert_lt(_iou(imgs[a], imgs[b]), 0.9, "%s: %s and %s silhouettes differ" % [fname, names[a], names[b]])


func test_missing_entries_and_files_give_null() -> void:
	assert_true(IntentTelegraphArt.entry(&"no_such_intent").is_empty())
	assert_null(IntentTelegraphArt.windup(&"spawnling", &"no_such_intent"))
	assert_null(IntentTelegraphArt.windup(&"no_such_frames", &"spawnling_bite"))
	assert_null(IntentTelegraphArt.kind_glyph(&"quiet"), "quiet has no glyph")
	assert_null(IntentTelegraphArt.kind_glyph(&"no_such_kind"))
	assert_eq(IntentTelegraphArt.outline_fix(&"spawnling_bite"), "")
	assert_eq(IntentTelegraphArt.outline_fix(&"brinebloat_belch"), "marked_hex_outline")
	AssetLookup.enabled = false
	assert_null(IntentTelegraphArt.kind_glyph(&"strike"))
	assert_null(IntentTelegraphArt.escalate_rim())
	assert_null(IntentTelegraphArt.final_ticks())
	assert_null(IntentTelegraphArt.windup(&"spawnling", &"spawnling_bite"))
	assert_false(TelegraphCues.has_final_ticks(), "screen falls back to its older warning")


func test_escalation_window_and_pulse() -> void:
	assert_almost_eq(IntentTelegraphArt.escalate_window(), 0.75, 0.001)
	assert_eq(IntentTelegraphArt.escalation(2.0), 0.0, "quiet before the last 0.75 s")
	assert_eq(IntentTelegraphArt.pulse(1.0), 0.0)
	assert_almost_eq(IntentTelegraphArt.escalation(0.0), 1.0, 0.001)
	assert_gt(IntentTelegraphArt.pulse(0.6), 0.5)
	assert_eq(IntentTelegraphArt.pulse(0.3, true), 1.0, "reduced motion: steady")


func test_kind_glyph_strokes_are_thick_enough() -> void:
	# Checklist items 1 and 11: bright strokes at least 7 px at 2x.
	var re := RegEx.new()
	re.compile('stroke="#E6E0D2" stroke-width="([0-9.]+)"')
	for k: StringName in IntentTelegraphArt.KINDS:
		var src: String = FileAccess.get_file_as_string("res://assets/ui/telegraphs/kinds/%s.svg" % k)
		for m: RegExMatch in re.search_all(src):
			assert_gte(float(m.get_string(1)), 7.0, "%s stroke" % k)


func test_frames_name_strips_the_suffix() -> void:
	assert_eq(TelegraphCues.frames_name(AssetLookup.enemy_frames(&"lamprey")), &"lamprey")
	var p2: SpriteFrames = load("res://assets/sprites/enemies/old_gloam/old_gloam_phase2_frames.tres") as SpriteFrames
	assert_eq(TelegraphCues.frames_name(p2), &"old_gloam_phase2")
	assert_eq(TelegraphCues.frames_name(null), &"")


func _small(tex: Texture2D) -> Image:
	var img: Image = tex.get_image().duplicate() as Image
	img.resize(img.get_width() / 4, img.get_height() / 4, Image.INTERPOLATE_BILINEAR)
	return img


func _iou(a: Image, b: Image) -> float:
	var inter: int = 0
	var union: int = 0
	for y: int in a.get_height():
		for x: int in a.get_width():
			var pa: bool = a.get_pixel(x, y).a > 0.16
			var pb: bool = b.get_pixel(x, y).a > 0.16
			if pa and pb:
				inter += 1
			if pa or pb:
				union += 1
	return float(inter) / float(maxi(union, 1))


func _mean_diff(a: Image, b: Image) -> float:
	var total: float = 0.0
	for y: int in a.get_height():
		for x: int in a.get_width():
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			total += absf(ca.get_luminance() * ca.a - cb.get_luminance() * cb.a) * 255.0
	return total / float(a.get_width() * a.get_height())
