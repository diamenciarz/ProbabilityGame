extends GutTest
## Card art for the class cards painted by tools/art/gen_cards_classes.py
## (art guide section 23): every id has a file, every card in data/cards has
## art, and card_art returns null when a file is missing.

const CARD_DIR: String = "res://data/cards"
const ART_DIR: String = "res://assets/ui/hud/cards/art"
## The ids gen_cards_classes.py paints, in its CARDS order.
const CLASS_CARD_IDS: Array[StringName] = [
	&"light_a_lamp", &"arc_the_wick", &"pilot_flame",
	&"roll_out_a_wheel", &"bowl", &"aged_rind",
	&"open_the_sluice", &"high_water", &"rusted_lock_gate",
	&"toll", &"change_ringing", &"early_bell",
	&"whistle", &"wind_a_lamb", &"flocking",
	&"adjust_the_odds", &"policy", &"double_or_nothing",
	&"amend_the_clause", &"quill_flick", &"binding_contract", &"countersigned", &"subpoena",
	&"grasp_of_the_deep", &"let_it_in", &"spore_bloom",
	&"flash_powder", &"second_wind",
]


func after_each() -> void:
	AssetLookup.enabled = true


func test_every_new_id_has_a_file() -> void:
	assert_eq(CLASS_CARD_IDS.size(), 28)
	for card_id: StringName in CLASS_CARD_IDS:
		assert_true(ResourceLoader.exists("%s/%s.png" % [ART_DIR, card_id]), "file for %s" % card_id)
		var tex: Texture2D = AssetLookup.card_art(card_id)
		assert_not_null(tex, "art for %s" % card_id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(512, 360), "%s art size" % card_id)


func test_every_new_id_is_a_card_in_data() -> void:
	for card_id: StringName in CLASS_CARD_IDS:
		assert_true(ResourceLoader.exists("%s/%s.tres" % [CARD_DIR, card_id]), "%s is in data/cards" % card_id)


func test_every_card_in_data_has_art() -> void:
	var dir := DirAccess.open(CARD_DIR)
	var count: int = 0
	for file: String in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var card := load(CARD_DIR.path_join(file)) as CardData
		count += 1
		assert_not_null(AssetLookup.card_art(card.id), "art for %s" % card.id)
	assert_gt(count, 0)


func test_card_art_is_null_when_the_file_is_missing() -> void:
	assert_false(ResourceLoader.exists("%s/no_such_card.png" % ART_DIR))
	assert_null(AssetLookup.card_art(&"no_such_card"), "missing file: null, the window stays dark")
	assert_null(AssetLookup.card_art(&""), "empty id: null")
	AssetLookup.enabled = false
	assert_null(AssetLookup.card_art(&"toll"), "lookups off: null")
