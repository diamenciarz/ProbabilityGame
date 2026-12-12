extends GutTest
## Every slice placeholder asset loads headless without errors: SpriteFrames,
## SVG textures, VFX scenes, LabelSettings and SFX (docs/art/asset-manifest.md).

const HEROES: Array[String] = ["stoker", "kitchen_witch", "affineur"]
const ENEMIES: Array[String] = ["spawnling", "drowned_citizen", "lamprey", "choir_singer", "bell_jar_abbess"]
const ANIMATIONS: Array[String] = ["idle", "move", "attack", "hit", "down"]
const SVG_DIRS: Array[String] = [
	"res://assets/ui/telegraphs",
	"res://assets/tiles",
	"res://assets/vfx/textures",
]
const SFX: Array[String] = [
	"card_play", "dice_roll", "dice_land", "slot_draw_pop", "hit_light", "hit_heavy",
	"enemy_telegraph_warn", "enemy_strike", "hero_hurt", "enemy_death", "bell_toll",
	"win_sting", "lose_sting",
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


func test_hero_sprite_frames_load() -> void:
	for hero: String in HEROES:
		_check_frames("res://assets/sprites/heroes/%s/%s_frames.tres" % [hero, hero])


func test_enemy_sprite_frames_load() -> void:
	for enemy: String in ENEMIES:
		_check_frames("res://assets/sprites/enemies/%s/%s_frames.tres" % [enemy, enemy])


func test_every_enemy_in_the_standard_encounter_has_sprites() -> void:
	var encounter: EncounterData = load("res://data/encounters/standard.tres") as EncounterData
	assert_not_null(encounter)
	var ids: Array[StringName] = []
	for enemy: EnemyData in encounter.enemies:
		ids.append(enemy.id)
	if encounter.elite != null:
		ids.append(encounter.elite.id)
	for id: StringName in ids:
		var path: String = "res://assets/sprites/enemies/%s/%s_frames.tres" % [id, id]
		assert_true(ResourceLoader.exists(path), path)


func test_svg_overlays_load() -> void:
	var count: int = 0
	for dir: String in SVG_DIRS:
		for path: String in _files_with_suffix(dir, ".svg"):
			var tex: Texture2D = load(path) as Texture2D
			assert_not_null(tex, path)
			count += 1
	assert_gt(count, 30, "found the SVG overlays")


func test_vfx_scenes_instantiate() -> void:
	var scenes: Array[String] = _files_with_suffix("res://assets/vfx", ".tscn")
	assert_gt(scenes.size(), 12, "found the VFX scenes")
	for path: String in scenes:
		var packed: PackedScene = load(path) as PackedScene
		assert_not_null(packed, path)
		if packed == null:
			continue
		var node: Node = packed.instantiate()
		assert_not_null(node, path)
		add_child_autofree(node)
	await wait_process_frames(3)


func test_damage_number_label_settings_load() -> void:
	for variant: String in ["plain", "element", "boosted"]:
		var settings: LabelSettings = load("res://assets/vfx/damage_number_%s.tres" % variant) as LabelSettings
		assert_not_null(settings, variant)
		if settings != null:
			assert_not_null(settings.font, "%s font" % variant)


func test_sfx_load() -> void:
	for sfx_name: String in SFX:
		var stream: AudioStream = load("res://assets/sfx/%s.wav" % sfx_name) as AudioStream
		assert_not_null(stream, sfx_name)
		if stream != null:
			assert_gt(stream.get_length(), 0.05, sfx_name)
