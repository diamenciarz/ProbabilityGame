extends GutTest
## Combo cue (art guide, "Combo cue"): the portrait glow ring scene and the
## combo sting, through AssetLookup.


func after_each() -> void:
	AssetLookup.enabled = true


func test_glow_scene_has_a_tint_node_and_loops() -> void:
	assert_true(ResourceLoader.exists(AssetLookup.COMBO_GLOW_VFX), "glow file")
	var scene: PackedScene = AssetLookup.combo_glow_vfx()
	assert_not_null(scene, "glow scene")
	if scene == null:
		return
	var node: Node = scene.instantiate()
	var tint: Node2D = node.get_node_or_null("Tint") as Node2D
	assert_not_null(tint, "Tint node for the player colour")
	if tint != null:
		assert_not_null(tint.get_node_or_null("Ring") as Sprite2D, "ring sprite")
		assert_not_null(tint.get_node_or_null("Glow") as Sprite2D, "glow sprite")
	assert_not_null(node.get_node_or_null("Keyline") as Sprite2D, "keyline sprite")
	var player: AnimationPlayer = node.get_node_or_null("AnimationPlayer") as AnimationPlayer
	assert_not_null(player, "animation player")
	if player != null:
		assert_eq(player.autoplay, &"pulse")
		var anim: Animation = player.get_animation(&"pulse")
		assert_not_null(anim, "pulse animation")
		if anim != null:
			assert_eq(anim.loop_mode, Animation.LOOP_LINEAR, "pulse loops")
	node.free()


func test_sting_is_short() -> void:
	assert_true(ResourceLoader.exists(AssetLookup.COMBO_STING), "sting file")
	var sting: AudioStream = AssetLookup.combo_sting()
	assert_not_null(sting, "sting")
	if sting != null:
		assert_lt(sting.get_length(), 0.6, "under 0.6 s")


func test_missing_gives_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.combo_glow_vfx())
	assert_null(AssetLookup.combo_sting())
