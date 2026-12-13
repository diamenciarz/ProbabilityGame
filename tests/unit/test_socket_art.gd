extends GutTest
## Card socket art (art guide, "Card sockets"): every socket type in every
## state, the rail, the needs badge, the fill effect and both sounds, all
## through AssetLookup.

## The socket kinds in core rules section 5.5.
const TYPES: Array[String] = ["force", "motion", "ward", "spring", "any", "rare"]
const STATES: Array[String] = ["empty", "valid", "invalid", "filled"]


func after_each() -> void:
	AssetLookup.enabled = true


func test_types_match_the_core_rules_socket_table() -> void:
	assert_eq(AssetLookup.SOCKET_TYPES, TYPES)
	assert_eq(AssetLookup.SOCKET_STATES, STATES)
	var rules: String = FileAccess.get_file_as_string("res://docs/rules/core-rules.md")
	for row: String in ["| [F] |", "| [M] |", "| [W] |", "| [S] |", "| [Any] |", "| rare slot |"]:
		assert_true(rules.contains(row), "core rules 5.5 lists %s" % row)


func test_every_socket_type_and_state_has_art() -> void:
	for type: String in TYPES:
		for state: String in STATES:
			var path: String = AssetLookup.SOCKET % [type, state]
			assert_true(FileAccess.file_exists(path), "file %s" % path)
			var tex: Texture2D = AssetLookup.socket(type, state)
			assert_not_null(tex, "socket %s %s" % [type, state])
			if tex != null:
				assert_eq(tex.get_size(), Vector2(112, 112), "%s %s size" % [type, state])


func test_rail_and_needs_badge() -> void:
	assert_true(FileAccess.file_exists(AssetLookup.SOCKET_RAIL), "rail file")
	var rail: Texture2D = AssetLookup.socket_rail()
	assert_not_null(rail, "rail")
	if rail != null:
		assert_gt(rail.get_size().x, AssetLookup.SOCKET_RAIL_MARGIN * 2.0, "rail is wider than its margins")
	assert_true(FileAccess.file_exists(AssetLookup.SOCKET_NEEDS_BADGE), "needs badge file")
	assert_not_null(AssetLookup.socket_needs_badge(), "needs badge")


func test_face_rect_fits_the_socket() -> void:
	var socket_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(112, 112))
	assert_true(socket_rect.encloses(AssetLookup.SOCKET_FACE_RECT), "face icon fits the socket")
	assert_eq(AssetLookup.SOCKET_FACE_RECT.size, Vector2(80, 80), "room for an 80 x 80 face icon")


func test_fill_effect_is_a_one_shot_particle_scene() -> void:
	assert_true(ResourceLoader.exists(AssetLookup.SOCKET_FILL_VFX), "fill vfx file")
	var scene: PackedScene = AssetLookup.socket_fill_vfx()
	assert_not_null(scene, "fill vfx")
	if scene == null:
		return
	var node: Node = scene.instantiate()
	var particles: int = 0
	for child: Node in node.get_children():
		if child is CPUParticles2D:
			particles += 1
			assert_true((child as CPUParticles2D).one_shot, "%s is one-shot" % child.name)
			assert_lte((child as CPUParticles2D).lifetime, 0.5, "%s is short" % child.name)
	assert_gt(particles, 0, "fill vfx has particles")
	node.free()


func test_sounds_load_and_are_short() -> void:
	var sounds: Dictionary[String, AudioStream] = {
		AssetLookup.SOCKET_FILL_SFX: AssetLookup.socket_fill_sfx(),
		AssetLookup.SOCKET_REJECT_SFX: AssetLookup.socket_reject_sfx(),
	}
	for path: String in sounds:
		assert_true(ResourceLoader.exists(path), "file %s" % path)
		var sound: AudioStream = sounds[path]
		assert_not_null(sound, path)
		if sound != null:
			assert_lte(sound.get_length(), 0.3 + 0.001, "%s is at most 0.3 s" % path)


func test_socket_spellings() -> void:
	assert_eq(AssetLookup.socket_type_name("F"), "force")
	assert_eq(AssetLookup.socket_type_name("[M]"), "motion")
	assert_eq(AssetLookup.socket_type_name("Any"), "any")
	assert_eq(AssetLookup.socket_type_name("pips"), "force")
	assert_eq(AssetLookup.socket_type_name("Rare slot"), "rare")
	assert_eq(AssetLookup.socket_type_name("fork"), "rare")
	assert_eq(AssetLookup.socket_state_name("hover"), "valid")
	assert_not_null(AssetLookup.socket("[S]", "Hover"))


func test_missing_or_unknown_give_null() -> void:
	assert_null(AssetLookup.socket("essence", "empty"))
	assert_null(AssetLookup.socket("force", "glowing"))
	assert_null(AssetLookup.socket("", ""))
	AssetLookup.enabled = false
	assert_null(AssetLookup.socket("force", "empty"))
	assert_null(AssetLookup.socket_rail())
	assert_null(AssetLookup.socket_needs_badge())
	assert_null(AssetLookup.socket_fill_vfx())
	assert_null(AssetLookup.socket_fill_sfx())
	assert_null(AssetLookup.socket_reject_sfx())
