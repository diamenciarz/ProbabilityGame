extends GutTest
## Fall Back and fight objectives (art guide, "Fall Back and fight objectives";
## core rules 5.8 and 10.1): every file resolves through AssetLookup at its
## agreed path and size, and every accessor gives null when files are missing.

const OBJECTIVE_FILES: Array[String] = [
	"building_hex_outline", "building_hex_fallen", "building_hp_badge", "building_hp_bar_under", "building_hp_bar_fill",
	"hold_zone_hex_outline", "hold_zone_hex_fill", "hold_zone_pennant", "citizen_protect_ring", "citizen_protect_badge",
	"citizen_exit_hex", "destroy_target_reticle", "destroy_timer_ring_under", "destroy_timer_ring_fill",
	"destroy_timer_plate", "objective_banner",
]
const HEX_SIZE: Vector2 = Vector2(256, 296)


func after_each() -> void:
	AssetLookup.enabled = true


func test_paths_are_the_agreed_names() -> void:
	assert_eq(AssetLookup.VFX % AssetLookup.FALL_BACK_VFX, "res://assets/vfx/fall_back/fall_back.tscn")
	assert_eq(AssetLookup.VFX % AssetLookup.FALL_BACK_LAND_VFX, "res://assets/vfx/fall_back/fall_back_land.tscn")
	assert_eq(AssetLookup.SFX % AssetLookup.FALL_BACK_SFX, "res://assets/sfx/fall_back/fall_back.wav")
	assert_eq(AssetLookup.FALL_BACK_LANDING, "res://assets/ui/telegraphs/fall_back/fall_back_landing.svg")
	assert_eq(AssetLookup.FALL_BACK_BLOCKED, "res://assets/ui/telegraphs/fall_back/fall_back_blocked.svg")
	assert_eq(AssetLookup.FALL_BACK_PATH_STEP, "res://assets/ui/telegraphs/paths/path_step_player.svg", "reuses the player push path")
	assert_eq(AssetLookup.FALL_BACK_PATH_ARROW, "res://assets/ui/telegraphs/paths/path_arrow_player.svg")
	assert_eq(AssetLookup.OBJECTIVE_ART % "objective_icon_hold", "res://assets/ui/objectives/objective_icon_hold.svg")
	assert_eq(AssetLookup.OBJECTIVE_IDS, [&"clear", &"defend", &"hold", &"protect_citizens", &"destroy"] as Array[StringName])


func test_every_file_exists() -> void:
	var paths: Array[String] = [
		AssetLookup.VFX % AssetLookup.FALL_BACK_VFX, AssetLookup.VFX % AssetLookup.FALL_BACK_LAND_VFX,
		AssetLookup.SFX % AssetLookup.FALL_BACK_SFX, AssetLookup.FALL_BACK_LANDING, AssetLookup.FALL_BACK_BLOCKED,
		AssetLookup.FALL_BACK_PATH_STEP, AssetLookup.FALL_BACK_PATH_ARROW,
	]
	for f: String in OBJECTIVE_FILES:
		paths.append(AssetLookup.OBJECTIVE_ART % f)
	for id: StringName in AssetLookup.OBJECTIVE_IDS:
		paths.append(AssetLookup.OBJECTIVE_ART % ("objective_icon_%s" % id))
	for p: String in paths:
		assert_true(ResourceLoader.exists(p), "%s exists" % p)


func test_fall_back_accessors_resolve() -> void:
	assert_not_null(AssetLookup.fall_back_vfx())
	assert_not_null(AssetLookup.fall_back_land_vfx())
	assert_not_null(AssetLookup.fall_back_sound())
	assert_eq(AssetLookup.fall_back_landing().get_size(), HEX_SIZE)
	assert_eq(AssetLookup.fall_back_landing(true).get_size(), HEX_SIZE)
	assert_ne(AssetLookup.fall_back_landing(), AssetLookup.fall_back_landing(true))
	assert_not_null(AssetLookup.fall_back_path_step())
	assert_not_null(AssetLookup.fall_back_path_arrow())


func test_fall_back_effects_are_particles_without_scripts() -> void:
	for scene: PackedScene in [AssetLookup.fall_back_vfx(), AssetLookup.fall_back_land_vfx()]:
		var root: Node = scene.instantiate()
		add_child_autofree(root)
		var particles: int = 0
		for n: Node in root.find_children("*", "", true, false) + [root]:
			assert_null(n.get_script(), "%s has no script" % n.name)
			if n is CPUParticles2D:
				particles += 1
				assert_lte((n as CPUParticles2D).lifetime, 0.5, "%s is short" % n.name)
		assert_gt(particles, 1, "%s is made of CPUParticles2D" % root.name)


func test_fall_back_sound_is_short_and_its_own() -> void:
	var s: AudioStreamWAV = AssetLookup.fall_back_sound() as AudioStreamWAV
	assert_not_null(s)
	assert_lte(s.get_length(), 0.4, "at most 0.4 s")
	assert_gt(s.get_length(), 0.2, "long enough for a whoosh and a scuff")
	assert_eq(s.mix_rate, 44100)
	for other: String in ["bell_toll", "card_play", "feel/answer_chime", "dice_land"]:
		var o: AudioStreamWAV = AssetLookup.sfx(other) as AudioStreamWAV
		if o != null:
			assert_ne(o.data, s.data, "%s is a different sound" % other)


func test_objective_art_sizes() -> void:
	for f: String in ["building_hex_outline", "building_hex_fallen", "hold_zone_hex_outline", "hold_zone_hex_fill",
			"citizen_protect_ring", "citizen_exit_hex", "destroy_target_reticle"]:
		assert_eq(AssetLookup.objective_art(f).get_size(), HEX_SIZE, "%s is a 2x hex" % f)
	assert_eq(AssetLookup.building_hp_badge().get_size(), AssetLookup.BUILDING_HP_BADGE_SIZE)
	assert_true(Rect2(Vector2.ZERO, AssetLookup.BUILDING_HP_BADGE_SIZE).encloses(AssetLookup.BUILDING_HP_TEXT_RECT))
	assert_eq(AssetLookup.building_hp_bar(false).get_size(), AssetLookup.BUILDING_HP_BAR_SIZE)
	assert_eq(AssetLookup.building_hp_bar(true).get_size(), AssetLookup.BUILDING_HP_BAR_SIZE)
	for fill: bool in [false, true]:
		assert_eq(AssetLookup.destroy_timer_ring(fill).get_size(), AssetLookup.DESTROY_TIMER_SIZE)
	assert_eq(AssetLookup.destroy_timer_plate().get_size(), AssetLookup.DESTROY_TIMER_SIZE)
	assert_eq(AssetLookup.citizen_protect_badge().get_size(), Vector2(64, 64))
	assert_eq(AssetLookup.hold_zone_pennant().get_size(), Vector2(96, 128))
	var banner: Texture2D = AssetLookup.objective_banner()
	assert_gt(banner.get_size().x, 2.0 * AssetLookup.OBJECTIVE_BANNER_MARGIN, "banner wider than its margins")
	assert_gt(banner.get_size().y, AssetLookup.OBJECTIVE_BANNER_MARGIN, "banner taller than a margin")


func test_one_distinct_icon_per_objective() -> void:
	var seen: Array[PackedByteArray] = []
	for id: StringName in AssetLookup.OBJECTIVE_IDS:
		var tex: Texture2D = AssetLookup.objective_icon(id)
		assert_not_null(tex, String(id))
		assert_eq(tex.get_size(), AssetLookup.OBJECTIVE_ICON_SIZE)
		var data: PackedByteArray = tex.get_image().get_data()
		assert_false(seen.has(data), "%s has its own icon" % id)
		seen.append(data)
	assert_null(AssetLookup.objective_icon(&"escort"), "unknown objective gives null")


func test_hex_art_has_an_open_middle() -> void:
	# Outlines and rings sit under units and over tiles: the hex centre stays mostly clear.
	for f: String in ["building_hex_outline", "hold_zone_hex_outline", "destroy_target_reticle"]:
		var img: Image = AssetLookup.objective_art(f).get_image()
		assert_lt(img.get_pixel(128, 148).a, 0.2, "%s is open in the middle" % f)


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.fall_back_vfx())
	assert_null(AssetLookup.fall_back_land_vfx())
	assert_null(AssetLookup.fall_back_sound())
	assert_null(AssetLookup.fall_back_landing())
	assert_null(AssetLookup.fall_back_landing(true))
	assert_null(AssetLookup.fall_back_path_step())
	assert_null(AssetLookup.fall_back_path_arrow())
	assert_null(AssetLookup.objective_icon(&"defend"))
	assert_null(AssetLookup.objective_banner())
	assert_null(AssetLookup.building_hex())
	assert_null(AssetLookup.building_hex(true))
	assert_null(AssetLookup.building_hp_badge())
	assert_null(AssetLookup.building_hp_bar(true))
	assert_null(AssetLookup.hold_zone_hex(false))
	assert_null(AssetLookup.hold_zone_pennant())
	assert_null(AssetLookup.citizen_protect_ring())
	assert_null(AssetLookup.citizen_protect_badge())
	assert_null(AssetLookup.citizen_exit_hex())
	assert_null(AssetLookup.destroy_target_reticle())
	assert_null(AssetLookup.destroy_timer_ring(false))
	assert_null(AssetLookup.destroy_timer_plate())
