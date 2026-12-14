extends GutTest
## Layered pop art (art guide, "Layered pop"; first-night.md 1.5): the pop
## scene, a rising note per status and the layer sting, through AssetLookup.


func after_each() -> void:
	AssetLookup.enabled = true


func test_pop_scene_has_word_and_flares() -> void:
	assert_true(ResourceLoader.exists(AssetLookup.LAYERED_POP_VFX), "pop file")
	var scene: PackedScene = AssetLookup.layered_pop_vfx()
	assert_not_null(scene, "pop scene")
	if scene == null:
		return
	var node: Node = scene.instantiate()
	var label: Label = node.get_node_or_null("Word/Label") as Label
	assert_not_null(label, "word label")
	if label != null:
		assert_eq(label.text, "LAYERED")
		assert_eq(label.label_settings.font_size, 40, "40 px at 1x")
	for k: int in AssetLookup.LAYER_STATUS_NOTES:
		var flare: Sprite2D = node.get_node_or_null("Flare%d" % k) as Sprite2D
		assert_not_null(flare, "flare %d" % k)
		if flare != null:
			assert_almost_eq(flare.position.x, k * AssetLookup.LAYERED_PIP_SPACING, 0.01, "flare %d on its pip" % k)
	var player: AnimationPlayer = node.get_node_or_null("AnimationPlayer") as AnimationPlayer
	assert_not_null(player, "animation player")
	if player != null:
		assert_eq(player.autoplay, &"pop")
		var anim: Animation = player.get_animation(&"pop")
		assert_not_null(anim, "pop animation")
		if anim != null:
			assert_almost_eq(anim.length, 0.9, 0.001, "life 900 ms")
			assert_eq(anim.loop_mode, Animation.LOOP_NONE, "plays once")
	for child: Node in node.get_children():
		assert_null(child.get_script(), "%s has no script" % child.name)
	node.free()


func test_notes_and_sting_load_and_are_short() -> void:
	for i: int in AssetLookup.LAYER_STATUS_NOTES:
		var n: AudioStream = AssetLookup.layer_status_note(i)
		assert_not_null(n, "note %d" % i)
		if n != null:
			assert_lt(n.get_length(), 0.25, "note %d is short" % i)
	var sting: AudioStream = AssetLookup.layer_sting()
	assert_not_null(sting, "sting")
	if sting != null:
		assert_lt(sting.get_length(), 0.6, "sting under 0.6 s")


func test_missing_or_out_of_range_give_null() -> void:
	assert_null(AssetLookup.layer_status_note(-1))
	assert_null(AssetLookup.layer_status_note(AssetLookup.LAYER_STATUS_NOTES))
	AssetLookup.enabled = false
	assert_null(AssetLookup.layered_pop_vfx())
	assert_null(AssetLookup.layer_status_note(0))
	assert_null(AssetLookup.layer_sting())
