extends GutTest
## Bag rarity art (docs/art-audio-guide.md 24.7): every rarity class has its
## tag, drawstring, glyphs, reveal flash and reveal sting at the agreed paths,
## they load, the reveal rises with rarity, and missing files give null.

const BAG_CANVAS: Vector2 = Vector2(128, 128)


func after_each() -> void:
	AssetLookup.enabled = true


func _glyphs() -> Array[StringName]:
	var out: Array[StringName] = []
	var t: DiceBagArt = DiceBagArt.table()
	for s: StringName in t.styles:
		var g: StringName = StringName(t.styles[s]["glyph"])
		if not out.has(g):
			out.append(g)
	return out


func test_paths_are_the_agreed_names() -> void:
	assert_eq(AssetLookup.RARITY_ART % [&"gilded", "tag"], "res://assets/dice/rarity/gilded/tag.svg")
	assert_eq(AssetLookup.BAG_REVEAL_VFX % &"hexed", "res://assets/vfx/bags/reveal_hexed.tscn")
	assert_eq(AssetLookup.BAG_REVEAL_SFX % &"eldritch", "res://assets/sfx/bags/reveal_eldritch.wav")


func test_every_path_exists() -> void:
	var glyphs: Array[StringName] = _glyphs()
	assert_eq(glyphs.size(), 8, "one glyph per bag style")
	for r: StringName in BagData.RARITIES:
		var files: Array[String] = ["tag", "bag_tag", "drawstring"]
		for g: StringName in glyphs:
			files.append("tag_glyph_%s" % g)
			files.append("bag_glyph_%s" % g)
		if AssetLookup.RARITY_GLOW_PERIOD.has(r):
			files.append("tag_glow")
			files.append("bag_glow")
		for f: String in files:
			var p: String = AssetLookup.RARITY_ART % [r, f]
			assert_true(ResourceLoader.exists(p), "%s exists" % p)
		assert_true(ResourceLoader.exists(AssetLookup.BAG_REVEAL_VFX % r), "%s flash exists" % r)
		assert_true(ResourceLoader.exists(AssetLookup.BAG_REVEAL_SFX % r), "%s sting exists" % r)


func test_art_loads_at_its_size() -> void:
	for r: StringName in BagData.RARITIES:
		assert_eq(AssetLookup.rarity_tag(r).get_size(), AssetLookup.RARITY_TAG_SIZE, "%s tag" % r)
		assert_eq(AssetLookup.rarity_tag(r, true).get_size(), BAG_CANVAS, "%s tag on the bag" % r)
		assert_eq(AssetLookup.rarity_drawstring(r).get_size(), BAG_CANVAS, "%s drawstring" % r)
		for g: StringName in _glyphs():
			assert_eq(AssetLookup.rarity_tag_glyph(r, g).get_size(), AssetLookup.RARITY_TAG_SIZE, "%s %s glyph" % [r, g])
			assert_eq(AssetLookup.rarity_tag_glyph(r, g, true).get_size(), BAG_CANVAS, "%s %s glyph on the bag" % [r, g])
		if AssetLookup.RARITY_GLOW_PERIOD.has(r):
			assert_not_null(AssetLookup.rarity_glow(r))
			assert_not_null(AssetLookup.rarity_glow(r, true))
		else:
			assert_null(AssetLookup.rarity_glow(r), "%s has no glow" % r)


func test_each_class_has_its_own_tag() -> void:
	var seen: Array[PackedByteArray] = []
	for r: StringName in BagData.RARITIES:
		var data: PackedByteArray = AssetLookup.rarity_tag(r).get_image().get_data()
		assert_false(seen.has(data), "%s tag differs" % r)
		seen.append(data)


func test_tag_on_bag_covers_the_brass_tag() -> void:
	# The bag's brass tag sits at (80, 63, 36, 52) on the 128 canvas; its middle must be covered.
	for r: StringName in BagData.RARITIES:
		var img: Image = AssetLookup.rarity_tag(r, true).get_image()
		var scale: float = img.get_width() / BAG_CANVAS.x
		for p: Vector2 in [Vector2(98, 80), Vector2(84, 100), Vector2(112, 100)]:
			assert_gt(img.get_pixelv(p * scale).a, 0.9, "%s tag covers %s" % [r, p])


func test_reveal_flashes_are_particles_that_grow_with_rarity() -> void:
	var last: int = 0
	for r: StringName in BagData.RARITIES:
		var scene: PackedScene = AssetLookup.bag_reveal_vfx(r)
		assert_not_null(scene, String(r))
		var root: Node = scene.instantiate()
		add_child_autofree(root)
		var amount: int = 0
		for n: Node in root.find_children("*", "", true, false) + [root]:
			assert_null(n.get_script(), "%s has no script" % n.name)
			if n is CPUParticles2D:
				var p: CPUParticles2D = n as CPUParticles2D
				assert_true(p.one_shot, "%s is one-shot" % n.name)
				assert_lte(p.lifetime, 1.5, "%s ends within 1.5 s" % n.name)
				amount += p.amount
		assert_gt(amount, last, "%s flash is busier than the class below" % r)
		last = amount


func test_reveal_stings_are_short_and_rise() -> void:
	var last_len: float = 0.0
	var seen: Array[PackedByteArray] = []
	for r: StringName in BagData.RARITIES:
		var s: AudioStreamWAV = AssetLookup.bag_reveal_sting(r) as AudioStreamWAV
		assert_not_null(s, String(r))
		assert_lte(s.get_length(), 1.2, "%s sting at most 1.2 s" % r)
		assert_gt(s.get_length(), last_len, "%s sting longer than the class below" % r)
		assert_eq(s.mix_rate, 44100)
		assert_false(seen.has(s.data), "%s sting is its own" % r)
		seen.append(s.data)
		last_len = s.get_length()


func test_unknown_class_and_missing_files_give_null() -> void:
	assert_null(AssetLookup.rarity_tag(&"mythic"))
	assert_null(AssetLookup.rarity_drawstring(&"mythic"))
	assert_null(AssetLookup.rarity_tag_glyph(&"mythic", &"key"))
	assert_null(AssetLookup.rarity_tag_glyph(&"hedge", &"skull"))
	assert_null(AssetLookup.bag_reveal_vfx(&"mythic"))
	assert_null(AssetLookup.bag_reveal_sting(&"mythic"))
	AssetLookup.enabled = false
	for r: StringName in BagData.RARITIES:
		assert_null(AssetLookup.rarity_tag(r))
		assert_null(AssetLookup.rarity_tag(r, true))
		assert_null(AssetLookup.rarity_tag_glyph(r, &"key"))
		assert_null(AssetLookup.rarity_drawstring(r))
		assert_null(AssetLookup.rarity_glow(r))
		assert_null(AssetLookup.bag_reveal_vfx(r))
		assert_null(AssetLookup.bag_reveal_sting(r))
