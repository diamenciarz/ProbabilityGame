extends GutTest
## Placeholder art for every class, Move, Dread intent, guard and drawback loads
## headless without errors (docs/art/asset-manifest.md, art guide section 15).

const ANIMATIONS: Array[String] = ["idle", "move", "attack", "hit", "down"]
const SUMMONS: Array[String] = ["lamp", "tin_lamb", "rusted_lock_gate", "cheese_wheel"]
const MOVES: Array[String] = [
	"butter_glide", "wick_jump", "lock_swim", "substitution", "carry_on_the_peal",
	"steam_dash", "ride_the_wheel", "shepherds_crook", "hedged_leap", "drag_under",
]
const SVG_DIRS: Array[String] = [
	"res://assets/ui/telegraphs/moves",
	"res://assets/ui/telegraphs/dread",
	"res://assets/vfx/guards",
]
const SCENE_DIRS: Array[String] = [
	"res://assets/vfx/moves",
	"res://assets/vfx/guards",
	"res://assets/vfx/dread",
	"res://assets/ui/telegraphs/dread",
]
const NAMED_SVGS: Array[String] = [
	"res://assets/ui/telegraphs/dread/dread_hex_outline.svg",
	"res://assets/ui/telegraphs/dread/dread_hex_fill.svg",
	"res://assets/ui/telegraphs/dread/dread_badge.svg",
	"res://assets/ui/icons/guard_riposte.svg",
	"res://assets/ui/icons/guard_barnacle.svg",
	"res://assets/ui/icons/guard_reflect.svg",
	"res://assets/ui/icons/status_staggered.svg",
	"res://assets/ui/icons/status_braced.svg",
	"res://assets/ui/hud/drawback_badge.svg",
	"res://assets/ui/hud/drawback_self_hex.svg",
	"res://assets/ui/hud/drawback_ally_hex.svg",
	"res://assets/ui/hud/drawback_kick_landing.svg",
	"res://assets/ui/hud/drawback_jam_slot.svg",
	"res://assets/ui/hud/drawback_spoil_face.svg",
]
const DRAWBACK_KEYWORDS: Array[String] = ["enrage", "jam", "kick", "spoil", "recoil", "exhaust", "corruption"]
const SFX: Array[String] = [
	"res://assets/sfx/dread_warn.wav",
	"res://assets/sfx/dread_impact.wav",
	"res://assets/sfx/dread/stagger.wav",
	"res://assets/sfx/dread/brace.wav",
	"res://assets/sfx/guards/riposte_raise.wav",
	"res://assets/sfx/guards/riposte_parry.wav",
	"res://assets/sfx/guards/barnacle_absorb.wav",
	"res://assets/sfx/guards/barnacle_break.wav",
]


func _files_with_suffix(dir: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(suffix):
			out.append(dir + "/" + file_name)
	return out


func _check_frames(path: String) -> void:
	var frames: SpriteFrames = load(path) as SpriteFrames
	assert_not_null(frames, path)
	if frames == null:
		return
	for anim: String in ANIMATIONS:
		assert_true(frames.has_animation(anim), "%s has %s" % [path, anim])
		assert_gt(frames.get_frame_count(anim), 0, "%s %s has frames" % [path, anim])
		for i: int in frames.get_frame_count(anim):
			var tex: Texture2D = frames.get_frame_texture(anim, i)
			assert_not_null(tex, "%s %s frame %d" % [path, anim, i])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(256, 296), "%s %s frame %d size" % [path, anim, i])


func _check_sfx(path: String) -> void:
	var stream: AudioStream = load(path) as AudioStream
	assert_not_null(stream, path)
	if stream != null:
		assert_gt(stream.get_length(), 0.05, path)


func test_every_class_has_hero_sprites() -> void:
	var class_files: Array[String] = _files_with_suffix("res://data/classes", ".tres")
	assert_eq(class_files.size(), 10, "ten classes")
	for path: String in class_files:
		var id: String = path.get_file().get_basename()
		_check_frames("res://assets/sprites/heroes/%s/%s_frames.tres" % [id, id])


func test_summon_and_dredger_sprites_load() -> void:
	for summon: String in SUMMONS:
		_check_frames("res://assets/sprites/summons/%s/%s_frames.tres" % [summon, summon])
	_check_frames("res://assets/sprites/enemies/dredger/dredger_frames.tres")


func test_every_move_has_an_effect_and_a_sound() -> void:
	for move_id: String in MOVES:
		assert_true(ResourceLoader.exists("res://assets/vfx/moves/%s.tscn" % move_id), move_id)
		_check_sfx("res://assets/sfx/moves/%s.wav" % move_id)


func test_overlay_svgs_load() -> void:
	var paths: Array[String] = NAMED_SVGS.duplicate()
	for keyword: String in DRAWBACK_KEYWORDS:
		paths.append("res://assets/ui/hud/drawback_icon_%s.svg" % keyword)
	for dir: String in SVG_DIRS:
		paths.append_array(_files_with_suffix(dir, ".svg"))
	assert_gt(paths.size(), 35, "found the overlays")
	for path: String in paths:
		assert_not_null(load(path) as Texture2D, path)


func test_effect_scenes_instantiate() -> void:
	var scenes: Array[String] = []
	for dir: String in SCENE_DIRS:
		scenes.append_array(_files_with_suffix(dir, ".tscn"))
	assert_gt(scenes.size(), 25, "found the effect scenes")
	for path: String in scenes:
		var packed: PackedScene = load(path) as PackedScene
		assert_not_null(packed, path)
		if packed == null:
			continue
		var node: Node = packed.instantiate()
		assert_not_null(node, path)
		add_child_autofree(node)
	await wait_process_frames(3)


func test_dread_and_guard_sfx_load() -> void:
	for path: String in SFX:
		_check_sfx(path)
