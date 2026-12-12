extends GutTest
## Night 1 art and sound load headless: Brinebloat, Toll-Taker, Old Gloam's three
## phases, its telegraphs and phase VFX, the game-feel effects and every SFX the
## GameFeel layer plays (docs/campaign/first-night.md, docs/art/asset-manifest.md).

const ANIMATIONS: Array[String] = ["idle", "move", "attack", "hit", "down"]
const FRAMES: Dictionary[String, Vector2] = {
	"res://assets/sprites/enemies/brinebloat/brinebloat_frames.tres": Vector2(256, 296),
	"res://assets/sprites/enemies/toll_taker/toll_taker_frames.tres": Vector2(256, 296),
	"res://assets/sprites/enemies/old_gloam/old_gloam_frames.tres": Vector2(512, 592),
	"res://assets/sprites/enemies/old_gloam/old_gloam_phase2_frames.tres": Vector2(512, 592),
	"res://assets/sprites/enemies/old_gloam/old_gloam_phase3_frames.tres": Vector2(512, 592),
}
const SVGS: Array[String] = [
	"res://assets/ui/telegraphs/old_gloam/toll_ring_outline.svg",
	"res://assets/ui/telegraphs/old_gloam/toll_ring_fill.svg",
	"res://assets/ui/telegraphs/old_gloam/toll_ring_safe_centre.svg",
	"res://assets/ui/telegraphs/old_gloam/clapper_swing_outline.svg",
	"res://assets/ui/telegraphs/old_gloam/clapper_swing_fill.svg",
	"res://assets/ui/telegraphs/old_gloam/boss_footprint.svg",
	"res://assets/ui/telegraphs/warning_ring_snap.svg",
	"res://assets/ui/telegraphs/warning_ring_slow_outer.svg",
	"res://assets/ui/telegraphs/order_link.svg",
	"res://assets/ui/telegraphs/turnabout_hint.svg",
	"res://assets/ui/icons/offscreen_arrow.svg",
	"res://assets/ui/hud/boss_phase_icon_1.svg",
	"res://assets/ui/hud/boss_phase_icon_2.svg",
	"res://assets/ui/hud/boss_phase_icon_3.svg",
	"res://assets/ui/hud/boss_hp_notch.svg",
]
const SCENE_DIRS: Array[String] = [
	"res://assets/vfx/bosses",
	"res://assets/vfx/enemies",
	"res://assets/vfx/feel",
]
const VFX_NAMES: Array[String] = [
	"bosses/old_gloam_phase2", "bosses/old_gloam_phase3", "bosses/old_gloam_death",
	"bosses/old_gloam_toll_ring", "bosses/old_gloam_clapper",
	"enemies/brinebloat_burst", "enemies/brinebloat_swell", "enemies/toll_taker_strike",
	"feel/kill_fodder", "feel/kill_standard", "feel/kill_elite", "feel/citizen_saved",
]
const SFX: Array[String] = [
	"bosses/old_gloam_clapper_swing", "bosses/old_gloam_clapper_snap", "bosses/old_gloam_toll_ring",
	"bosses/old_gloam_undertoll", "bosses/old_gloam_phase2", "bosses/old_gloam_phase3", "bosses/old_gloam_death",
	"enemies/brinebloat_spit", "enemies/brinebloat_swell", "enemies/brinebloat_burst",
	"enemies/toll_taker_strike", "enemies/toll_taker_coins",
	"feel/answer_stamp", "feel/combo_sting", "feel/duet", "feel/turnabout", "feel/doubles", "feel/jackpot",
	"feel/overheat", "feel/tide_turned", "feel/drawback_paid", "feel/drawback_free", "feel/card_reject",
	"feel/kill_fodder", "feel/kill_elite", "feel/citizen_saved", "feel/room_clear_chord", "feel/heartbeat",
]


func test_enemy_frames_load_with_every_animation() -> void:
	for path: String in FRAMES:
		var frames: SpriteFrames = load(path) as SpriteFrames
		assert_not_null(frames, path)
		if frames == null:
			continue
		for anim: String in ANIMATIONS:
			assert_true(frames.has_animation(anim), "%s has %s" % [path, anim])
			assert_gt(frames.get_frame_count(anim), 0, "%s %s" % [path, anim])
			for i: int in frames.get_frame_count(anim):
				var tex: Texture2D = frames.get_frame_texture(anim, i)
				assert_not_null(tex, "%s %s %d" % [path, anim, i])
				if tex != null:
					assert_eq(tex.get_size(), FRAMES[path], "%s %s %d size" % [path, anim, i])


func test_enemy_lookup_finds_new_enemies() -> void:
	for id: StringName in [&"brinebloat", &"toll_taker", &"old_gloam"]:
		assert_not_null(AssetLookup.enemy_frames(id), String(id))


func test_lookup_falls_back_to_null_for_a_missing_enemy() -> void:
	assert_null(AssetLookup.enemy_frames(&"no_such_enemy"))


func test_svgs_load() -> void:
	for path: String in SVGS:
		assert_not_null(load(path) as Texture2D, path)


func test_vfx_scenes_instance() -> void:
	for dir: String in SCENE_DIRS:
		for file_name: String in DirAccess.get_files_at(dir):
			if not file_name.ends_with(".tscn"):
				continue
			var scene: PackedScene = load(dir + "/" + file_name) as PackedScene
			assert_not_null(scene, file_name)
			if scene != null:
				var node: Node = scene.instantiate()
				assert_not_null(node, file_name)
				node.free()
	for vfx_name: String in VFX_NAMES:
		assert_not_null(AssetLookup.vfx(vfx_name), vfx_name)


func test_sfx_load() -> void:
	for sfx_name: String in SFX:
		var stream: AudioStream = AssetLookup.sfx(sfx_name)
		assert_not_null(stream, sfx_name)
		if stream != null:
			assert_gt(stream.get_length(), 0.05, sfx_name)


func test_every_sound_game_feel_names_exists() -> void:
	var tuning: GameFeelTuning = GameFeelTuning.load_default()
	for file: String in tuning.sound_layers:
		assert_true(ResourceLoader.exists("res://assets/sfx/%s.wav" % file), file)


## Check 11 of the readability list: every bright telegraph outline is at least
## 7 px at 2x, so it stays 2 px on screen at 0.6x zoom (summons use 14 px dots).
func test_telegraph_outlines_survive_zoom() -> void:
	var dirs: Array[String] = ["res://assets/ui/telegraphs", "res://assets/ui/telegraphs/dread", "res://assets/ui/telegraphs/old_gloam"]
	var re: RegEx = RegEx.create_from_string("stroke-width=\"([0-9.]+)\"")
	for dir: String in dirs:
		for file_name: String in DirAccess.get_files_at(dir):
			if not file_name.ends_with("_outline.svg") or file_name.begins_with("summon"):
				continue
			var text: String = FileAccess.get_file_as_string(dir + "/" + file_name)
			var widest: float = 0.0
			for m: RegExMatch in re.search_all(text):
				var w: float = m.get_string(1).to_float()
				if w < 12.0:
					widest = maxf(widest, w)
			assert_gte(widest, 7.0, "%s bright outline width" % file_name)
