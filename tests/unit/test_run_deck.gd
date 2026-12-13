extends GutTest
## Between-fight deck changes: data structures and validation (no UI).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _deck() -> RunDeck:
	return RunDeck.from_class(load("res://data/classes/stoker.tres") as ClassData, BF.rules())


func test_stoker_starter_deck_is_valid() -> void:
	assert_eq(_deck().validate(), PackedStringArray())


func test_validation_reports_broken_decks() -> void:
	var d: RunDeck = _deck()
	d.deck = d.deck.slice(0, 3)
	d.deck.append(d.keepsakes[0])
	var errors: PackedStringArray = d.validate()
	assert_eq(errors.size(), 2)


func test_satchel_swap() -> void:
	var d: RunDeck = _deck()
	var d8: DiceData = load("res://data/dice/copper_d8.tres") as DiceData
	assert_true(d.swap_satchel_die(1, d8, &"brine"))
	assert_eq(d.satchel.dice[1], d8)
	var original: DiceGroupData = load("res://data/dice_groups/satchel_starter.tres") as DiceGroupData
	assert_ne(original.dice[1], d8, "the starter Satchel is untouched")
	assert_eq(d.to_class().satchel_dice, d.satchel)
