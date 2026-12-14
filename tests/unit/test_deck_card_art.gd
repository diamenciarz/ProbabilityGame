extends GutTest
## Kitchen Witch and Stoker deck art (art guide section 30): card art, play
## effects and play sounds for every card on the two class pages, and key caps
## for every key docs/ui names, all through AssetLookup.

const CLASS_PAGES: Array[String] = ["res://docs/classes/kitchen-witch.md", "res://docs/classes/stoker.md"]
const DECK_CARDS: Array[StringName] = [
	&"simmer", &"ladle_lob", &"three_course_supper", &"packed_lunch", &"boil_over", &"second_helping",
	&"rennet", &"bedtime_milk", &"butter_churn", &"souffle",
	&"shovel", &"blow_the_valve", &"banked_coals", &"hot_coal_in_the_pocket", &"shovel_a_clinker", &"shift_whistle",
	&"tap_the_slag", &"bleed_the_line", &"coal_hook", &"riddle_the_grate",
]
## The cards gen_cards_decks.py paints (the rest are in gen_cards.py).
const NEW_ART: Array[StringName] = [
	&"packed_lunch", &"boil_over", &"second_helping", &"rennet", &"bedtime_milk", &"butter_churn", &"souffle",
	&"hot_coal_in_the_pocket", &"shovel_a_clinker", &"shift_whistle", &"tap_the_slag", &"bleed_the_line",
	&"coal_hook", &"riddle_the_grate",
]
const KEYS: Array[String] = [
	"space", "q", "w", "e", "r", "a", "s", "d", "1", "2", "3", "4", "5", "6", "7", "8", "9",
	"esc", "tab", "f1", "enter", "shift", "up", "down", "left", "right",
]


func after_each() -> void:
	AssetLookup.enabled = true


## Card ids from the deck tables on the class pages: the name in snake case.
func _page_cards() -> Array[StringName]:
	var out: Array[StringName] = []
	for page: String in CLASS_PAGES:
		var in_deck: bool = false
		for line: String in FileAccess.get_file_as_string(page).split("\n"):
			if line.begins_with("## "):
				in_deck = line == "## The deck"
				continue
			if not in_deck or not line.begins_with("| ") or line.begins_with("| Card"):
				continue
			var name: String = line.split("|")[1].replace("(keepsake)", "").strip_edges().to_lower()
			name = name.replace("é", "e").replace("-", "_").replace(" ", "_").replace("'", "")
			out.append(StringName(name))
	return out


func test_deck_list_matches_the_class_pages() -> void:
	var cards: Array[StringName] = _page_cards()
	assert_eq(cards.size(), 20, "10 cards on each page")
	for card_id: StringName in cards:
		assert_true(DECK_CARDS.has(card_id), "%s is in the test's list" % card_id)


func test_every_deck_card_has_art() -> void:
	for card_id: StringName in DECK_CARDS:
		assert_true(FileAccess.file_exists(AssetLookup.CARD_ART % card_id), "art file for %s" % card_id)
		var tex: Texture2D = AssetLookup.card_art(card_id)
		assert_not_null(tex, "art for %s" % card_id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(512, 360), "%s art size" % card_id)


func test_new_art_is_from_the_deck_card_generator() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_cards_b.py")
	for card_id: StringName in NEW_ART:
		assert_true(src.contains('"%s": (art_%s,' % [card_id, card_id]), "gen_cards_classes.py paints %s" % card_id)


func test_every_deck_card_has_a_play_effect_and_sound() -> void:
	for card_id: StringName in DECK_CARDS:
		assert_true(ResourceLoader.exists(AssetLookup.CARD_PLAY_VFX % card_id), "vfx file for %s" % card_id)
		var scene: PackedScene = AssetLookup.card_play_vfx(card_id)
		assert_not_null(scene, "vfx for %s" % card_id)
		if scene != null:
			var node: Node = scene.instantiate()
			var particles: int = 0
			for child: Node in node.get_children():
				if child is CPUParticles2D:
					particles += 1
					assert_true((child as CPUParticles2D).one_shot, "%s %s is one-shot" % [card_id, child.name])
			assert_gt(particles, 0, "%s has particles" % card_id)
			node.free()
		assert_true(ResourceLoader.exists(AssetLookup.CARD_PLAY_SFX % card_id), "sfx file for %s" % card_id)
		var sound: AudioStream = AssetLookup.card_play_sound(card_id)
		assert_not_null(sound, "sound for %s" % card_id)
		if sound != null:
			assert_lte(sound.get_length(), 0.6 + 0.001, "%s sound is at most 0.6 s" % card_id)


func test_every_key_has_a_cap() -> void:
	for key: String in KEYS:
		assert_true(ResourceLoader.exists(AssetLookup.KEY_CAP % key), "key cap file for %s" % key)
		var tex: Texture2D = AssetLookup.key_cap(key)
		assert_not_null(tex, "key cap for %s" % key)
		if tex != null:
			assert_eq(int(tex.get_size().y), 72, "%s key cap height" % key)


func test_key_cap_spellings() -> void:
	assert_eq(AssetLookup.key_cap_name("Space"), "space")
	assert_eq(AssetLookup.key_cap_name(" "), "space")
	assert_eq(AssetLookup.key_cap_name("Q"), "q")
	assert_eq(AssetLookup.key_cap_name("Escape"), "esc")
	assert_eq(AssetLookup.key_cap_name("Return"), "enter")
	assert_eq(AssetLookup.key_cap_name("Arrow Up"), "up")
	assert_not_null(AssetLookup.key_cap("Escape"))


func test_missing_files_give_null() -> void:
	assert_null(AssetLookup.key_cap("pause_break"))
	assert_null(AssetLookup.key_cap(""))
	assert_null(AssetLookup.card_play_vfx(&"no_such_card"))
	assert_null(AssetLookup.card_play_sound(&"no_such_card"))
	AssetLookup.enabled = false
	assert_null(AssetLookup.key_cap("q"))
	assert_null(AssetLookup.card_play_vfx(&"shovel"))
	assert_null(AssetLookup.card_play_sound(&"shovel"))
