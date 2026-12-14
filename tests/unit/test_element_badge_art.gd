extends GutTest
## Card element badges (art guide, "Card element badges"): one badge per
## ElementData id, a card's elements taken from its effects, and the null
## fallback.


func after_each() -> void:
	AssetLookup.enabled = true


func _element_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://data/elements/"):
		if file.ends_with(".tres"):
			var element: ElementData = load("res://data/elements/" + file) as ElementData
			assert_not_null(element, file)
			if element != null:
				ids.append(element.id)
	return ids


func test_every_element_has_a_badge() -> void:
	var ids: Array[StringName] = _element_ids()
	assert_eq(ids.size(), 8, "eight elements")
	for id: StringName in ids:
		var path: String = AssetLookup.ELEMENT_BADGE % id
		assert_true(FileAccess.file_exists(path), "file %s" % path)
		var tex: Texture2D = AssetLookup.element_badge(id)
		assert_not_null(tex, "badge %s" % id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(96, 96), "%s size" % id)


func test_badge_rects_sit_inside_the_frame() -> void:
	var frame: Rect2 = Rect2(Vector2.ZERO, AssetLookup.CARD_FRAME_SIZE)
	assert_eq(AssetLookup.CARD_ELEMENT_RECTS.size(), 2)
	for rect: Rect2 in AssetLookup.CARD_ELEMENT_RECTS:
		assert_true(frame.encloses(rect), "%s inside the frame" % rect)
		assert_false(rect.intersects(AssetLookup.CARD_SLOTS[&"text"]), "%s clear of the rules text" % rect)
		assert_false(rect.intersects(AssetLookup.CARD_SLOTS[&"cooldown"]), "%s clear of the cooldown" % rect)


func test_card_elements_come_from_effects() -> void:
	var shovel: CardData = load("res://data/cards/shovel.tres") as CardData
	assert_eq(AssetLookup.card_elements(shovel), [&"steam"] as Array[StringName])
	var ladle: CardData = load("res://data/cards/ladle_lob.tres") as CardData
	var els: Array[StringName] = AssetLookup.card_elements(ladle)
	assert_eq(els.size(), 2, "Ladle Lob has two elements")
	assert_true(els.has(&"milk") and els.has(&"cheese"), "milk and cheese")
	var jab: CardData = load("res://data/cards/jab.tres") as CardData
	assert_eq(AssetLookup.card_elements(jab).size(), 0, "Jab has no element")
	assert_eq(AssetLookup.card_elements(null).size(), 0, "null card")


func test_every_card_element_has_a_badge() -> void:
	for file: String in DirAccess.get_files_at("res://data/cards/"):
		if not file.ends_with(".tres"):
			continue
		var card: CardData = load("res://data/cards/" + file) as CardData
		for el: StringName in AssetLookup.card_elements(card):
			assert_not_null(AssetLookup.element_badge(el), "%s badge for %s" % [el, file])


func test_missing_or_unknown_give_null() -> void:
	assert_null(AssetLookup.element_badge(&""))
	assert_null(AssetLookup.element_badge(&"plasma"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.element_badge(&"brine"))
