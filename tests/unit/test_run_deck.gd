extends GutTest
## Between-fight deck changes: data structures and validation (no UI).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _deck() -> RunDeck:
	return RunDeck.from_class(load("res://data/classes/stoker.tres") as ClassData, BF.rules())


func test_stoker_starter_deck_is_valid() -> void:
	assert_eq(_deck().validate(), PackedStringArray())


func test_add_and_remove_respect_deck_limits() -> void:
	var d: RunDeck = _deck()
	var jab: CardData = load("res://data/cards/jab.tres") as CardData
	while d.deck.size() < d.rules.deck_max:
		assert_true(d.add_card(jab))
	assert_false(d.add_card(jab), "deck is full")
	while d.deck.size() > d.rules.deck_min:
		assert_true(d.remove_card(&"jab") or d.remove_card(d.deck[0].id))
	assert_false(d.remove_card(d.deck[0].id), "deck at minimum")
	assert_false(d.add_card(d.keepsakes[0]), "keepsakes cannot be drafted again")
	assert_eq(d.validate(), PackedStringArray())


func test_validation_reports_broken_decks() -> void:
	var d: RunDeck = _deck()
	d.deck = d.deck.slice(0, 3)
	d.deck.append(d.keepsakes[0])
	var errors: PackedStringArray = d.validate()
	assert_eq(errors.size(), 2)


func test_upgrades() -> void:
	var d: RunDeck = _deck()
	assert_true(d.upgrade_card(&"jab", RunDeck.Upgrade.DAMAGE))
	var up: CardData = null
	for c: CardData in d.deck:
		if c.id == &"jab" and c.base_damage() == 2:
			up = c
	assert_not_null(up, "one Jab now deals 2")
	var base: CardData = load("res://data/cards/jab.tres") as CardData
	assert_eq(base.base_damage(), 1, "the shared resource is untouched")
	assert_true(d.upgrade_card(&"shovel", RunDeck.Upgrade.COOLDOWN))
	assert_eq(d.keepsakes[0].cooldown_seconds, 4.5)
	assert_true(d.upgrade_card(&"keen_eye", RunDeck.Upgrade.DURATION))
	assert_false(d.upgrade_card(&"brace", RunDeck.Upgrade.RANGE), "self cards have no range")
	assert_false(d.upgrade_card(&"jab", RunDeck.Upgrade.LISTED), "no listed upgrade")


func test_draft_offer_is_seeded_and_skips_keepsakes() -> void:
	var d: RunDeck = _deck()
	var pool: Array[CardData] = []
	for id: String in ["jab", "lunge", "heavy_swing", "brace", "shovel", "flash_powder", "keen_eye"]:
		pool.append(load("res://data/cards/%s.tres" % id) as CardData)
	var a: Array[CardData] = d.draft_offer(pool, SimRng.new(5))
	var b: Array[CardData] = d.draft_offer(pool, SimRng.new(5))
	assert_eq(a.size(), 3)
	assert_eq(a, b)
	for c: CardData in a:
		assert_ne(c.id, &"shovel")


func test_satchel_swap_and_workshop_timing() -> void:
	var d: RunDeck = _deck()
	var d8: DiceData = load("res://data/dice/copper_d8.tres") as DiceData
	assert_true(d.swap_satchel_die(1, d8, &"brine"))
	assert_eq(d.satchel.dice[1], d8)
	var original: DiceGroupData = load("res://data/dice_groups/satchel_starter.tres") as DiceGroupData
	assert_ne(original.dice[1], d8, "the starter Satchel is untouched")
	assert_eq(d.to_class().satchel_dice, d.satchel)
	assert_true(d.workshop_after(2))
	assert_true(d.workshop_after(4))
	assert_false(d.workshop_after(3))
	assert_true(d.workshop_after(6, true))
