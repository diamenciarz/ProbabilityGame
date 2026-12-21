extends GutTest
## Class Trials art (art guide, "Class Trials"): intro cards, the party progress
## strip pieces, the spectator frame and banner, the eight emotes and their
## sounds resolve through AssetLookup, and give null when their files are missing.

const CLASSES: Array[StringName] = [
	&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper", &"notary_of_the_deep",
	&"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter",
]
const CHEERS: Array[StringName] = [&"bravo", &"lovely_answer", &"bells_on_your_side", &"clap"]
const HECKLES: Array[StringName] = [&"butterfingers", &"yawn", &"rotten_tomato", &"wrong_way"]


func after_each() -> void:
	AssetLookup.enabled = true


func _bytes(tex: Texture2D) -> PackedByteArray:
	return tex.get_image().get_data()


func test_paths_are_the_agreed_names() -> void:
	assert_eq(AssetLookup.TRIAL_INTRO_CARD % "stoker", "res://assets/ui/trials/intro_card_stoker.png")
	assert_eq(AssetLookup.TRIAL_PIP % "done", "res://assets/ui/trials/pip_done.png")
	assert_eq(AssetLookup.TRIAL_STRIP_FRAME, "res://assets/ui/trials/strip_frame.png")
	assert_eq(AssetLookup.TRIAL_CHIP_FRAME % 4, "res://assets/ui/trials/chip_frame_4.png")
	assert_eq(AssetLookup.TRIAL_CHIP_BADGE % 4, "res://assets/ui/trials/chip_badge_4.png")
	assert_eq(AssetLookup.TRIAL_FLOURISH, "res://assets/ui/trials/finished_flourish.png")
	assert_eq(AssetLookup.TRIAL_WATCH_EYE, "res://assets/ui/trials/watch_eye.png")
	assert_eq(AssetLookup.SPECTATOR_FRAME, "res://assets/ui/trials/spectator_frame.png")
	assert_eq(AssetLookup.SPECTATOR_BANNER, "res://assets/ui/trials/spectator_banner.png")
	assert_eq(AssetLookup.EMOTE_ICON % "clap", "res://assets/ui/trials/emote_clap.png")
	assert_eq(AssetLookup.EMOTE_RING, "res://assets/ui/trials/emote_ring.png")
	assert_eq(AssetLookup.SFX % AssetLookup.EMOTE_BRAVO, "res://assets/sfx/emote/emote_bravo.wav")
	assert_eq(AssetLookup.SFX % AssetLookup.EMOTE_BELLS_ON_YOUR_SIDE, "res://assets/sfx/emote/emote_bells_on_your_side.wav")
	assert_eq(AssetLookup.SFX % AssetLookup.EMOTE_WRONG_WAY, "res://assets/sfx/emote/emote_wrong_way.wav")


func test_every_class_has_its_own_intro_card() -> void:
	var seen: Array[PackedByteArray] = []
	for c: StringName in CLASSES:
		assert_true(ResourceLoader.exists(AssetLookup.TRIAL_INTRO_CARD % c), "%s card exists" % c)
		var tex: Texture2D = AssetLookup.trial_intro_card(c)
		assert_not_null(tex, String(c))
		assert_eq(tex.get_size(), AssetLookup.TRIAL_INTRO_CARD_SIZE, "%s card is 1920 x 1080 at 2x" % c)
		var data: PackedByteArray = _bytes(tex)
		assert_false(seen.has(data), "%s has its own card" % c)
		seen.append(data)
		assert_gt(tex.get_image().get_pixel(960, 540).a, 0.9, "%s card is opaque in the middle" % c)
	assert_eq(seen.size(), 10)


func test_intro_card_for_an_unknown_class_is_null() -> void:
	assert_null(AssetLookup.trial_intro_card(&""))
	assert_null(AssetLookup.trial_intro_card(&"no_such_class"))


func test_pips_resolve_and_differ() -> void:
	var seen: Array[PackedByteArray] = []
	for state: StringName in AssetLookup.TRIAL_PIP_STATES:
		var pip: Texture2D = AssetLookup.trial_progress_pip(state)
		assert_not_null(pip, String(state))
		assert_eq(pip.get_size(), AssetLookup.TRIAL_PIP_SIZE)
		var data: PackedByteArray = _bytes(pip)
		assert_false(seen.has(data), "%s pip is its own picture" % state)
		seen.append(data)
	assert_eq(AssetLookup.TRIAL_PIP_STATES.size(), 3)


func test_pips_differ_in_brightness_not_only_colour() -> void:
	var done: Image = AssetLookup.trial_progress_pip(&"done").get_image()
	var current: Image = AssetLookup.trial_progress_pip(&"current").get_image()
	var upcoming: Image = AssetLookup.trial_progress_pip(&"upcoming").get_image()
	var centre := Vector2i(16, 16)
	assert_gt(done.get_pixelv(centre + Vector2i(-9, 0)).get_luminance(), upcoming.get_pixelv(centre + Vector2i(-9, 0)).get_luminance() + 0.2, "a done pip is filled, an upcoming one hollow")
	assert_gt(current.get_pixelv(centre).get_luminance(), upcoming.get_pixelv(centre).get_luminance() + 0.3, "the current pip has a lit core")


func test_unknown_pip_state_is_the_upcoming_pip() -> void:
	var upcoming: Texture2D = AssetLookup.trial_progress_pip(&"upcoming")
	assert_eq(AssetLookup.trial_progress_pip(&"whatever"), upcoming)
	assert_eq(AssetLookup.trial_progress_pip(&""), upcoming)


func test_strip_frame_is_a_nine_patch_bar() -> void:
	var tex: Texture2D = AssetLookup.trial_strip_frame()
	assert_not_null(tex)
	assert_eq(tex.get_size(), AssetLookup.TRIAL_STRIP_SIZE)
	assert_lt(AssetLookup.TRIAL_STRIP_MARGIN_X * 2, int(tex.get_size().x), "margins leave a middle")
	var img: Image = tex.get_image()
	assert_gt(img.get_pixel(128, 50).a, 0.9, "the bar is opaque")
	var left: Color = img.get_pixel(100, 60)
	var right: Color = img.get_pixel(150, 60)
	assert_lt(absf(left.r - right.r) + absf(left.g - right.g) + absf(left.b - right.b), 0.03, "the stretchable middle is uniform sideways")


func test_every_chip_frame_resolves_and_differs() -> void:
	var seen: Array[PackedByteArray] = []
	for slot: int in range(1, 7):
		var tex: Texture2D = AssetLookup.trial_chip_frame(slot)
		assert_not_null(tex, "slot %d" % slot)
		assert_eq(tex.get_size(), AssetLookup.TRIAL_CHIP_SIZE)
		var data: PackedByteArray = _bytes(tex)
		assert_false(seen.has(data), "slot %d chip has its own colour and mark" % slot)
		seen.append(data)
	assert_null(AssetLookup.trial_chip_frame(0))
	assert_null(AssetLookup.trial_chip_frame(7))
	assert_null(AssetLookup.trial_chip_frame(-1))


func test_chip_icon_window_is_a_hole_and_rects_fit() -> void:
	var r: Rect2 = AssetLookup.TRIAL_CHIP_RECTS[&"icon"]
	var centre := Vector2i(int(r.get_center().x), int(r.get_center().y))
	for slot: int in range(1, 7):
		var img: Image = AssetLookup.trial_chip_frame(slot).get_image()
		assert_eq(img.get_pixelv(centre).a, 0.0, "slot %d icon window is transparent" % slot)
		assert_gt(img.get_pixel(int(r.position.x) - 5, centre.y).a, 0.9, "slot %d has a brass ring round it" % slot)
	var full := Rect2(Vector2.ZERO, AssetLookup.TRIAL_CHIP_SIZE)
	for key: StringName in [&"icon", &"name", &"pips", &"state", &"eye"]:
		assert_true(AssetLookup.TRIAL_CHIP_RECTS.has(key), String(key))
		assert_true(full.encloses(AssetLookup.TRIAL_CHIP_RECTS[key]), "%s inside the chip" % key)
	assert_false(AssetLookup.TRIAL_CHIP_RECTS[&"name"].intersects(AssetLookup.TRIAL_CHIP_RECTS[&"eye"]), "name and eye do not overlap")
	assert_false(AssetLookup.TRIAL_CHIP_RECTS[&"pips"].intersects(AssetLookup.TRIAL_CHIP_RECTS[&"state"]), "pips and state do not overlap")
	# six pips (one per beat) fit the pip rail at 32 px with 6 px gaps
	var rail: Rect2 = AssetLookup.TRIAL_CHIP_RECTS[&"pips"]
	assert_gte(rail.size.x, 6.0 * AssetLookup.TRIAL_PIP_SIZE.x + 5.0 * 6.0, "six pips fit the rail")


func test_chip_badges_resolve_and_differ() -> void:
	var seen: Array[PackedByteArray] = []
	for slot: int in range(1, 7):
		var tex: Texture2D = AssetLookup.trial_chip_badge(slot)
		assert_not_null(tex, "slot %d" % slot)
		assert_eq(tex.get_size(), AssetLookup.TRIAL_CHIP_BADGE_SIZE)
		assert_eq(tex.get_image().get_pixel(48, 48).a, 0.0, "slot %d badge centre is open for the class icon" % slot)
		var data: PackedByteArray = _bytes(tex)
		assert_false(seen.has(data), "slot %d badge" % slot)
		seen.append(data)
	assert_null(AssetLookup.trial_chip_badge(0))


func test_flourish_and_eye_resolve() -> void:
	var fl: Texture2D = AssetLookup.trial_finished_flourish()
	assert_not_null(fl)
	assert_eq(fl.get_size(), Vector2(256, 128))
	var eye: Texture2D = AssetLookup.trial_watch_eye()
	assert_not_null(eye)
	assert_eq(eye.get_size(), AssetLookup.TRIAL_CHIP_RECTS[&"eye"].size, "the eye fills its rect")


func test_spectator_frame_is_a_border_with_an_open_centre() -> void:
	var tex: Texture2D = AssetLookup.spectator_frame()
	assert_not_null(tex)
	assert_eq(tex.get_size(), AssetLookup.SPECTATOR_FRAME_SIZE)
	assert_lt(AssetLookup.SPECTATOR_FRAME_MARGIN * 2, int(tex.get_size().x), "margins leave a middle")
	var img: Image = tex.get_image()
	assert_gt(img.get_pixel(8, 128).a, 0.9, "the border is drawn at the edge")
	assert_eq(img.get_pixel(128, 128).a, 0.0, "the centre is open, so it never covers a telegraph")
	assert_eq(img.get_pixel(AssetLookup.SPECTATOR_FRAME_MARGIN + 4, 128).a, 0.0, "nothing is drawn inside the margin band")


func test_spectator_banner_resolves() -> void:
	var tex: Texture2D = AssetLookup.spectator_banner()
	assert_not_null(tex)
	assert_eq(tex.get_size(), AssetLookup.SPECTATOR_BANNER_SIZE)
	assert_true(Rect2(Vector2.ZERO, AssetLookup.SPECTATOR_BANNER_SIZE).encloses(AssetLookup.SPECTATOR_BANNER_TEXT_RECT))


func test_there_are_eight_emotes_four_cheers_four_heckles() -> void:
	assert_eq(AssetLookup.EMOTE_IDS.size(), 8)
	assert_eq(AssetLookup.EMOTE_CHEERS.size(), 4)
	for e: StringName in CHEERS:
		assert_true(AssetLookup.EMOTE_IDS.has(e), String(e))
		assert_true(AssetLookup.emote_is_cheer(e), "%s is a cheer" % e)
	for e: StringName in HECKLES:
		assert_true(AssetLookup.EMOTE_IDS.has(e), String(e))
		assert_false(AssetLookup.emote_is_cheer(e), "%s is a heckle" % e)
	assert_false(AssetLookup.emote_is_cheer(&"nope"))
	assert_eq(AssetLookup.EMOTE_LABELS["bells_on_your_side"], "Bell's on your side", "labels are the onboarding names")
	for e: StringName in AssetLookup.EMOTE_IDS:
		assert_true(AssetLookup.EMOTE_LABELS.has(e), "%s has a label" % e)


func test_every_emote_icon_resolves_and_differs() -> void:
	var seen: Array[PackedByteArray] = []
	for e: StringName in AssetLookup.EMOTE_IDS:
		var tex: Texture2D = AssetLookup.emote(e)
		assert_not_null(tex, String(e))
		assert_eq(tex.get_size(), AssetLookup.EMOTE_SIZE, "%s is 128 x 128 at 2x" % e)
		var data: PackedByteArray = _bytes(tex)
		assert_false(seen.has(data), "%s has its own icon" % e)
		seen.append(data)
		assert_eq(tex.get_image().get_pixel(0, 0).a, 0.0, "%s corners are transparent" % e)
		assert_gt(tex.get_image().get_pixel(64, 64).a, 0.9, "%s is drawn in the middle" % e)
	assert_null(AssetLookup.emote(&"no_such_emote"))
	assert_null(AssetLookup.emote(&""))


func test_emote_ring_is_a_neutral_white_ring() -> void:
	var ring: Texture2D = AssetLookup.emote_ring()
	assert_not_null(ring)
	assert_eq(ring.get_size(), AssetLookup.EMOTE_SIZE)
	var img: Image = ring.get_image()
	assert_eq(img.get_pixel(64, 64).a, 0.0, "the ring is open")
	assert_gt(img.get_pixel(64, 4).a, 0.9, "the ring is drawn at the rim")
	assert_gt(img.get_pixel(64, 6).get_luminance(), 0.9, "the ring is white, so a tint shows true")


func _rim_spread(img: Image) -> float:
	# How far the badge's outer edge swings between the 24 directions of the spiked rim.
	var lo: float = 999.0
	var hi: float = 0.0
	for i: int in range(24):
		var dir := Vector2.from_angle(deg_to_rad(-90.0 + 15.0 * float(i)))
		var edge: float = 0.0
		var r: float = 36.0
		while r < 63.0:
			if img.get_pixelv(Vector2i(Vector2(64, 64) + dir * r)).a > 0.5:
				edge = r
			r += 0.5
		lo = minf(lo, edge)
		hi = maxf(hi, edge)
	return hi - lo


func test_cheers_and_heckles_differ_in_shape_not_only_colour() -> void:
	# Cheers sit on a round badge; heckles on a spiked one, so their outlines differ without colour.
	for e: StringName in CHEERS:
		assert_lt(_rim_spread(AssetLookup.emote(e).get_image()), 3.0, "%s badge is round" % e)
	for e: StringName in HECKLES:
		assert_gt(_rim_spread(AssetLookup.emote(e).get_image()), 5.0, "%s badge is spiked" % e)


func test_pop_scale_follows_the_spec() -> void:
	assert_almost_eq(AssetLookup.EMOTE_POP_SECONDS, 0.4, 0.0001)
	assert_almost_eq(AssetLookup.emote_pop_scale(0.0), 0.4, 0.001, "starts small")
	assert_almost_eq(AssetLookup.emote_pop_scale(0.16), 1.25, 0.001, "overshoots to 1.25")
	assert_almost_eq(AssetLookup.emote_pop_scale(0.28), 0.94, 0.001, "dips under 1")
	assert_almost_eq(AssetLookup.emote_pop_scale(0.4), 1.0, 0.001, "settles at 1")
	assert_almost_eq(AssetLookup.emote_pop_scale(2.0), 1.0, 0.001, "stays at 1")
	assert_almost_eq(AssetLookup.emote_pop_scale(-1.0), 0.4, 0.001, "before the start it is still small")
	var prev: float = 0.0
	for i: int in range(1, 17):
		var s: float = AssetLookup.emote_pop_scale(0.01 * float(i))
		assert_gt(s, prev, "rising to the peak at %d" % i)
		prev = s
	assert_almost_eq(AssetLookup.EMOTE_SHOW_SECONDS, 3.0, 0.0001, "an emote shows for 3 s (onboarding 2.2)")


func test_every_emote_has_a_short_distinct_sound() -> void:
	var streams: Dictionary[StringName, AudioStreamWAV] = {}
	for e: StringName in AssetLookup.EMOTE_IDS:
		var name: String = AssetLookup.emote_sound(e)
		assert_ne(name, "", String(e))
		var s: AudioStreamWAV = AssetLookup.sfx(name) as AudioStreamWAV
		assert_not_null(s, name)
		assert_lt(s.get_length(), 0.3, "%s is under 0.3 s" % e)
		assert_gt(s.get_length(), 0.15, "%s is long enough to hear" % e)
		streams[e] = s
	for a: StringName in AssetLookup.EMOTE_IDS:
		for b: StringName in AssetLookup.EMOTE_IDS:
			if a != b:
				assert_ne(streams[a].data, streams[b].data, "%s and %s sound different" % [a, b])
	assert_eq(AssetLookup.emote_sound(&"nope"), "")


func test_emote_sounds_are_distinct_from_existing_sounds() -> void:
	for e: StringName in AssetLookup.EMOTE_IDS:
		var mine: AudioStreamWAV = AssetLookup.sfx(AssetLookup.emote_sound(e)) as AudioStreamWAV
		for other: String in ["bell_toll", "feel/answer_chime", "feel/answer_stamp", "card_play", "slot_draw_pop", "dice_land",
				"dice/brass_land_1", "win_sting", "lobby/lobby_ready", "lobby/lobby_start", "hit_light"]:
			var s: AudioStreamWAV = AssetLookup.sfx(other) as AudioStreamWAV
			assert_not_null(s, other)
			assert_ne(s.data, mine.data, "%s differs from %s" % [e, other])


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	for c: StringName in CLASSES:
		assert_null(AssetLookup.trial_intro_card(c), String(c))
	for state: StringName in AssetLookup.TRIAL_PIP_STATES:
		assert_null(AssetLookup.trial_progress_pip(state))
	assert_null(AssetLookup.trial_progress_pip(&"unknown"))
	assert_null(AssetLookup.trial_strip_frame())
	for slot: int in range(0, 8):
		assert_null(AssetLookup.trial_chip_frame(slot))
		assert_null(AssetLookup.trial_chip_badge(slot))
	assert_null(AssetLookup.trial_finished_flourish())
	assert_null(AssetLookup.trial_watch_eye())
	assert_null(AssetLookup.spectator_frame())
	assert_null(AssetLookup.spectator_banner())
	assert_null(AssetLookup.emote_ring())
	assert_null(AssetLookup.heckle_bubble())
	for e: StringName in AssetLookup.EMOTE_IDS:
		assert_null(AssetLookup.emote(e), String(e))
		assert_null(AssetLookup.sfx(AssetLookup.emote_sound(e)), "%s sound" % e)
	# the pure helpers still work with no files
	assert_almost_eq(AssetLookup.emote_pop_scale(0.16), 1.25, 0.001)
	assert_true(AssetLookup.emote_is_cheer(&"clap"))


func test_heckle_bubble_is_a_nine_patch_with_a_pointer() -> void:
	assert_eq(AssetLookup.HECKLE_BUBBLE, "res://assets/ui/trials/heckle_bubble.png")
	var tex: Texture2D = AssetLookup.heckle_bubble()
	assert_not_null(tex)
	assert_eq(tex.get_size(), AssetLookup.HECKLE_BUBBLE_SIZE, "256 x 128 at 2x")
	var m: Vector4i = AssetLookup.HECKLE_BUBBLE_MARGIN
	var size: Vector2i = Vector2i(tex.get_size())
	assert_lt(m.x + m.z, size.x, "side margins leave a middle")
	assert_lt(m.y + m.w, size.y, "top and bottom margins leave a middle")
	var img: Image = tex.get_image()
	assert_eq(img.get_pixel(0, 0).a, 0.0, "corners are transparent")
	assert_eq(img.get_pixel(size.x - 1, size.y - 1).a, 0.0)
	var tip: Vector2i = Vector2i(AssetLookup.HECKLE_BUBBLE_TIP)
	assert_gt(img.get_pixelv(tip + Vector2i(0, -4)).a, 0.9, "the pointer reaches down to the tip")
	assert_lt(tip.x, m.x, "the pointer is inside the left margin, so it never stretches")
	assert_gt(tip.y, size.y - m.w, "and inside the bottom margin")
	assert_eq(img.get_pixel(size.x - 20, size.y - 4).a, 0.0, "no pointer on the right")
	# the stretchable middle is one flat light fill, so stretching is clean and dark ink text reads on it
	var mid: Rect2i = Rect2i(m.x, m.y, size.x - m.x - m.z, size.y - m.y - m.w)
	var first: Color = img.get_pixelv(mid.position)
	for p: Vector2i in [mid.position + Vector2i(mid.size.x - 1, 0), mid.position + Vector2i(mid.size.x / 2, 0)]:
		var c: Color = img.get_pixelv(p)
		assert_lt(absf(c.r - first.r) + absf(c.g - first.g) + absf(c.b - first.b), 0.02, "the middle is flat sideways")
	var fill: Color = img.get_pixelv(mid.get_center())
	assert_gt(fill.a, 0.99, "the fill is opaque")
	# contrast of Ink (#0E1420) text on the fill, WCAG style on linear light
	var fill_l: float = fill.srgb_to_linear().get_luminance()
	var ink_l: float = Color("#0E1420").srgb_to_linear().get_luminance()
	assert_gt((fill_l + 0.05) / (ink_l + 0.05), 7.0, "dark ink text has at least 7:1 contrast")
	var pad: Vector4i = AssetLookup.HECKLE_BUBBLE_CONTENT_MARGIN
	assert_gt(pad.x, 0)
	assert_gt(pad.w, size.y - 92 - 1, "text stays above the pointer")
