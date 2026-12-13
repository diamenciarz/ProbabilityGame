extends GutTest
## Old Gloam's bell heart art resolves through the Night 1 art table: the
## clapper, its strike flashes, the off-screen HUD icon and the strike sounds,
## with the documented pivots and the sound fallback chain (art guide 16.2).

const PHASES: Array[StringName] = [&"muffled", &"cracked", &"last_peal"]
const FILE_KEYS: Array[String] = ["clapper", "clapper_strike_l", "clapper_strike_r", "clapper_strike_sfx",
	"clapper_strike_sfx_l", "clapper_strike_sfx_r", "clapper_fallback_sfx", "gloam_icon", "gloam_icon_clapper"]


func after_each() -> void:
	AssetLookup.enabled = true


func _gloam() -> Dictionary:
	return NightArt.enemy_art(&"old_gloam")


func test_every_bell_heart_key_resolves_to_a_file() -> void:
	var entry: Dictionary = _gloam()
	for key: String in FILE_KEYS:
		assert_true(entry.has(key), "old_gloam has %s" % key)
		var path: String = NightArt.resolve(key, String(entry.get(key, "")))
		assert_true(ResourceLoader.exists(path), "%s: %s exists" % [key, path])
		assert_not_null(NightArt.find_in(entry, key), "%s loads" % key)


func test_paths_are_the_agreed_names() -> void:
	var entry: Dictionary = _gloam()
	assert_eq(NightArt.resolve("clapper", entry["clapper"]), "res://assets/sprites/enemies/old_gloam/clapper.png")
	assert_eq(NightArt.resolve("gloam_icon", entry["gloam_icon"]), "res://assets/ui/hud/gloam_clapper_icon.svg")
	assert_eq(NightArt.resolve("gloam_icon_clapper", entry["gloam_icon_clapper"]), "res://assets/ui/hud/gloam_clapper_icon_clapper.svg")
	assert_eq(NightArt.resolve("clapper_strike_sfx", entry["clapper_strike_sfx"]), "res://assets/sfx/bosses/old_gloam_clapper_strike.wav")


func test_clapper_pivot_is_top_centre_and_opaque() -> void:
	var entry: Dictionary = _gloam()
	var tex: Texture2D = NightArt.find_in(entry, "clapper") as Texture2D
	var pivot: Vector2 = entry["clapper_pivot"]
	assert_eq(pivot.x, tex.get_width() / 2.0, "pivot on the centre line")
	assert_lt(pivot.y, tex.get_height() * 0.2, "pivot near the top")
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	assert_gt(img.get_pixelv(Vector2i(pivot)).a + img.get_pixelv(Vector2i(pivot) + Vector2i(10, 0)).a, 0.5, "the hinge ring is drawn at the pivot")
	assert_eq(entry["clapper_rim_degrees"], 35.0)


func test_strike_flashes_are_about_120_ms_and_match_the_clapper() -> void:
	var entry: Dictionary = _gloam()
	var clapper: Texture2D = NightArt.find_in(entry, "clapper") as Texture2D
	for key: String in ["clapper_strike_l", "clapper_strike_r"]:
		var frames: SpriteFrames = NightArt.find_in(entry, key) as SpriteFrames
		assert_not_null(frames, key)
		var n: int = frames.get_frame_count(&"default")
		var ms: float = 1000.0 * n / frames.get_animation_speed(&"default")
		assert_almost_eq(ms, 120.0, 20.0, "%s lasts about 120 ms" % key)
		assert_false(frames.get_animation_loop(&"default"))
		assert_eq(frames.get_frame_texture(&"default", 0).get_size(), clapper.get_size(), "same canvas and hinge as the clapper")


func test_every_phase_has_a_hinge_inside_its_frames() -> void:
	for id: StringName in PHASES:
		var art: Dictionary = NightArt.phase_art(id)
		assert_true(art.has("clapper_hinge"), String(id))
		var frames: SpriteFrames = NightArt.find("frames", art["frames"]) as SpriteFrames
		var size: Vector2 = frames.get_frame_texture(&"idle", 0).get_size()
		var hinge: Vector2 = art["clapper_hinge"]
		assert_true(Rect2(Vector2.ZERO, size).has_point(hinge), "%s hinge %s on the canvas" % [id, hinge])


func test_hud_icons_hang_from_the_documented_pivot() -> void:
	var entry: Dictionary = _gloam()
	var bell: Texture2D = NightArt.find_in(entry, "gloam_icon") as Texture2D
	var clapper: Texture2D = NightArt.find_in(entry, "gloam_icon_clapper") as Texture2D
	assert_eq(bell.get_size(), Vector2(48, 48))
	assert_eq(clapper.get_height(), 32.0, "the HUD draws the icon clapper 32 px tall from its top centre")
	var pivot: Vector2 = entry["gloam_icon_pivot"]
	assert_eq(pivot.x, bell.get_width() / 2.0)


func test_strike_sound_attacks_from_sample_0() -> void:
	# Read the source WAV (16-bit mono PCM, 44-byte header): the import is compressed.
	for key: String in ["clapper_strike_sfx", "clapper_strike_sfx_l", "clapper_strike_sfx_r"]:
		var path: String = NightArt.resolve(key, String(_gloam()[key]))
		var data: PackedByteArray = FileAccess.get_file_as_bytes(path).slice(44)
		assert_gt(data.size(), 44100, key)
		var peak: int = 0
		var peak_at: int = 0
		for i: int in range(0, mini(data.size(), 44100 * 2), 2):
			var v: int = absi(data.decode_s16(i))
			if v > peak:
				peak = v
				peak_at = i / 2
		assert_lt(peak_at, 441, "%s peaks within 10 ms" % key)
		assert_gt(absi(data.decode_s16(0)), 0, "%s starts at sample 0" % key)


func test_left_and_right_sounds_fall_back_to_the_centre_then_the_snap() -> void:
	var entry: Dictionary = _gloam().duplicate()
	entry["clapper_strike_sfx_l"] = "bosses/no_such_sound"
	assert_eq(NightArt.find_in(entry, "clapper_strike_sfx_l"), NightArt.find_in(entry, "clapper_strike_sfx"))
	entry["clapper_strike_sfx"] = "bosses/no_such_sound"
	assert_eq(NightArt.find_in(entry, "clapper_strike_sfx_l"), NightArt.find_in(entry, "clapper_fallback_sfx"))
	assert_not_null(NightArt.find_in(entry, "clapper_strike_sfx_r"), "right still has its own file")


func test_missing_art_gives_null_not_an_error() -> void:
	AssetLookup.enabled = false
	for key: String in FILE_KEYS:
		assert_null(NightArt.find_in(_gloam(), key), key)
