extends GutTest
## Lobby look (art guide, "Lobby"): slot plaques, class portraits, ready
## lamps, the host mark, background, panel and the Ready and Start sounds
## resolve through AssetLookup and give null when their files are missing.

const CLASSES: Array[StringName] = [
	&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper", &"notary_of_the_deep",
	&"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter",
]


func after_each() -> void:
	AssetLookup.enabled = true


func test_paths_are_the_agreed_names() -> void:
	assert_eq(AssetLookup.LOBBY_SLOT_FRAME % 3, "res://assets/ui/lobby/slot_frame_3.png")
	assert_eq(AssetLookup.LOBBY_SLOT_EMPTY, "res://assets/ui/lobby/slot_frame_empty.png")
	assert_eq(AssetLookup.LOBBY_PORTRAIT % "stoker", "res://assets/ui/lobby/portrait_stoker.png")
	assert_eq(AssetLookup.LOBBY_PORTRAIT_RANDOM, "res://assets/ui/lobby/portrait_random.png")
	assert_eq(AssetLookup.LOBBY_HOST_MARK, "res://assets/ui/lobby/host_mark.png")
	assert_eq(AssetLookup.SFX % AssetLookup.LOBBY_READY, "res://assets/sfx/lobby/lobby_ready.wav")
	assert_eq(AssetLookup.SFX % AssetLookup.LOBBY_START, "res://assets/sfx/lobby/lobby_start.wav")


func test_every_slot_frame_resolves_and_differs() -> void:
	var seen: Array[PackedByteArray] = []
	for slot: int in range(1, 7):
		var tex: Texture2D = AssetLookup.lobby_slot_frame(slot)
		assert_not_null(tex, "slot %d" % slot)
		assert_eq(tex.get_size(), AssetLookup.LOBBY_SLOT_SIZE, "slot %d is 2000 x 208 at 2x" % slot)
		var data: PackedByteArray = tex.get_image().get_data()
		assert_false(seen.has(data), "slot %d has its own colour and mark" % slot)
		seen.append(data)


func test_empty_slot_frame_is_the_waiting_state() -> void:
	var empty: Texture2D = AssetLookup.lobby_slot_frame(0)
	assert_not_null(empty)
	assert_eq(empty.get_size(), AssetLookup.LOBBY_SLOT_SIZE)
	for slot: int in [-1, 7, 99]:
		assert_eq(AssetLookup.lobby_slot_frame(slot), empty, "slot %d falls back to empty" % slot)
	for slot: int in range(1, 7):
		assert_ne(AssetLookup.lobby_slot_frame(slot).get_image().get_data(), empty.get_image().get_data())
	var img: Image = empty.get_image()
	assert_gt(img.get_pixel(144, 104).a, 0.9, "the empty portrait window is drawn, not a hole")


func test_portrait_window_is_a_hole_for_the_portrait() -> void:
	var r: Rect2 = AssetLookup.LOBBY_SLOT_RECTS[&"portrait"]
	var centre := Vector2i(int(r.get_center().x), int(r.get_center().y))
	for slot: int in range(1, 7):
		var img: Image = AssetLookup.lobby_slot_frame(slot).get_image()
		assert_eq(img.get_pixelv(centre).a, 0.0, "slot %d portrait window is transparent" % slot)
		assert_gt(img.get_pixel(int(r.position.x) - 6, centre.y).a, 0.9, "slot %d has a brass ring round it" % slot)


func test_slot_rects_fit_inside_the_plaque() -> void:
	var full := Rect2(Vector2.ZERO, AssetLookup.LOBBY_SLOT_SIZE)
	for key: StringName in [&"portrait", &"name", &"lamp", &"host"]:
		assert_true(AssetLookup.LOBBY_SLOT_RECTS.has(key), String(key))
		assert_true(full.encloses(AssetLookup.LOBBY_SLOT_RECTS[key]), "%s inside the plaque" % key)
	var lamp: Texture2D = AssetLookup.ready_lamp(true)
	assert_eq(lamp.get_size(), AssetLookup.LOBBY_SLOT_RECTS[&"lamp"].size, "the lamp fills its rect")
	assert_eq(AssetLookup.host_mark().get_size(), AssetLookup.LOBBY_SLOT_RECTS[&"host"].size, "the host mark fills its rect")


func test_every_class_portrait_resolves() -> void:
	assert_eq(AssetLookup.LOBBY_CLASSES.size(), 10)
	var seen: Array[PackedByteArray] = []
	for c: StringName in CLASSES:
		assert_true(AssetLookup.LOBBY_CLASSES.has(c), String(c))
		assert_true(ResourceLoader.exists(AssetLookup.LOBBY_PORTRAIT % c), "%s portrait exists" % c)
		var tex: Texture2D = AssetLookup.class_portrait(c)
		assert_not_null(tex, String(c))
		assert_eq(tex.get_size(), AssetLookup.LOBBY_PORTRAIT_SIZE, "%s portrait is 256 x 256" % c)
		var data: PackedByteArray = tex.get_image().get_data()
		assert_false(seen.has(data), "%s has its own portrait" % c)
		seen.append(data)
		assert_eq(tex.get_image().get_pixel(0, 0).a, 0.0, "%s portrait corners are transparent" % c)


func test_unpicked_class_gets_the_random_portrait() -> void:
	var random: Texture2D = AssetLookup.find(AssetLookup.LOBBY_PORTRAIT_RANDOM) as Texture2D
	assert_not_null(random)
	assert_eq(AssetLookup.class_portrait(&""), random)
	assert_eq(AssetLookup.class_portrait(&"no_such_class"), random, "unknown class falls back to random")
	for c: StringName in CLASSES:
		assert_ne(AssetLookup.class_portrait(c), random)


func test_ready_lamps_resolve_and_differ() -> void:
	var lit: Texture2D = AssetLookup.ready_lamp(true)
	var unlit: Texture2D = AssetLookup.ready_lamp(false)
	assert_not_null(lit)
	assert_not_null(unlit)
	assert_eq(lit.get_size(), Vector2(128, 176))
	assert_eq(unlit.get_size(), Vector2(128, 176))
	var a: Image = lit.get_image()
	var b: Image = unlit.get_image()
	assert_ne(a.get_data(), b.get_data(), "lit and unlit differ")
	assert_gt(a.get_pixel(64, 100).get_luminance(), b.get_pixel(64, 100).get_luminance() + 0.3, "the lit glass is brighter")


func test_host_mark_background_and_panel_resolve() -> void:
	assert_not_null(AssetLookup.host_mark())
	var bg: Texture2D = AssetLookup.lobby_background()
	assert_not_null(bg)
	assert_eq(bg.get_size(), Vector2(1920, 1080))
	var panel: Texture2D = AssetLookup.lobby_panel()
	assert_not_null(panel)
	assert_eq(panel.get_size(), Vector2(256, 256))
	assert_lt(AssetLookup.LOBBY_PANEL_MARGIN * 2, 256, "nine-patch margins leave a middle")


func test_lobby_sounds_resolve_with_their_lengths() -> void:
	var ready: AudioStreamWAV = AssetLookup.sfx(AssetLookup.LOBBY_READY) as AudioStreamWAV
	var start: AudioStreamWAV = AssetLookup.sfx(AssetLookup.LOBBY_START) as AudioStreamWAV
	assert_not_null(ready)
	assert_not_null(start)
	assert_lt(ready.get_length(), 0.3, "ready click-chime under 0.3 s")
	assert_gt(ready.get_length(), 0.1)
	assert_lt(start.get_length(), 0.8, "start bell under 0.8 s")
	assert_gt(start.get_length(), 0.4)
	assert_ne(ready.data, start.data)


func test_lobby_sounds_are_distinct_from_existing_sounds() -> void:
	var ready: AudioStreamWAV = AssetLookup.sfx(AssetLookup.LOBBY_READY) as AudioStreamWAV
	var start: AudioStreamWAV = AssetLookup.sfx(AssetLookup.LOBBY_START) as AudioStreamWAV
	for other: String in ["bell_toll", "feel/answer_chime", "feel/answer_stamp", "card_play", "slot_draw_pop",
			"dice_land", "dice/brass_land_1", "volley_x2", "win_sting"]:
		var s: AudioStreamWAV = AssetLookup.sfx(other) as AudioStreamWAV
		assert_not_null(s, other)
		assert_ne(s.data, ready.data, "%s differs from ready" % other)
		assert_ne(s.data, start.data, "%s differs from start" % other)


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.lobby_slot_frame(1))
	assert_null(AssetLookup.lobby_slot_frame(0))
	assert_null(AssetLookup.class_portrait(&"stoker"))
	assert_null(AssetLookup.class_portrait(&""))
	assert_null(AssetLookup.ready_lamp(true))
	assert_null(AssetLookup.ready_lamp(false))
	assert_null(AssetLookup.host_mark())
	assert_null(AssetLookup.lobby_background())
	assert_null(AssetLookup.lobby_panel())
	assert_null(AssetLookup.sfx(AssetLookup.LOBBY_READY))
	assert_null(AssetLookup.sfx(AssetLookup.LOBBY_START))

