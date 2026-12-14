extends GutTest
## Every class in docs/classes/overview.md exists as data, matches the
## overview's HP, hand and keepsakes, has a valid deck, and finishes a fight.

const OVERVIEW: String = "res://docs/classes/overview.md"


## [id, HP, hand, keepsakes] for each row of the overview's class table.
func _classes_in_docs() -> Array[Array]:
	var out: Array[Array] = []
	var text: String = FileAccess.get_file_as_string(OVERVIEW)
	for line: String in text.split("\n"):
		var cells: PackedStringArray = line.split("|")
		if cells.size() < 9 or not cells[4].strip_edges().is_valid_int():
			continue
		var name: String = cells[1].strip_edges()
		var id: String = name.to_lower().replace("-", "_").replace(" ", "_")
		out.append([id, int(cells[4]), int(cells[5]), int(cells[6])])
	return out


func test_overview_lists_ten_classes() -> void:
	assert_eq(_classes_in_docs().size(), 10)


func test_every_class_matches_the_overview() -> void:
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	for row: Array in _classes_in_docs():
		var path: String = "res://data/classes/%s.tres" % row[0]
		assert_true(ResourceLoader.exists(path), path)
		var c: ClassData = load(path) as ClassData
		if c == null:
			continue
		assert_eq(String(c.id), String(row[0]))
		assert_eq(c.max_hp, int(row[1]), "%s HP" % row[0])
		assert_eq(c.hand_size, int(row[2]), "%s hand" % row[0])
		assert_eq(c.keepsakes.size(), int(row[3]), "%s keepsakes" % row[0])
		_assert_deck_size(c, rules)
		assert_not_null(c.class_dice, "%s dice" % row[0])
		var errors: PackedStringArray = RunDeck.from_class(c, rules).validate()
		assert_eq(errors.size(), 0, "%s deck: %s" % [row[0], ", ".join(errors)])


func test_every_class_finishes_a_fight() -> void:
	for row: Array in _classes_in_docs():
		var r: Dictionary = FightRunner.run_batch(1, 42, {"classes": [row[0]], "max_seconds": 200.0})
		var fight: Dictionary = r["results"][0]
		assert_true(["win", "loss", "timeout"].has(fight["outcome"]), String(row[0]))
		assert_eq(String(fight["heroes"][0]["class"]), String(row[0]))
		assert_gt(int(fight["heroes"][0]["cards_played"]), 0, "%s played cards" % row[0])


## Core rules 16.3: a class with its full page deck holds two copies of each
## drawn card (16 to 20 cards); a class not yet moved to its page deck keeps the
## old starter size.
func _assert_deck_size(c: ClassData, rules: RulesData) -> void:
	var copies: Dictionary = {}
	for card: CardData in c.deck:
		copies[card.id] = int(copies.get(card.id, 0)) + 1
	var paged: bool = c.deck.size() >= 16 and copies.values().all(func(n: int) -> bool: return n == 2)
	if paged:
		assert_between(c.deck.size(), 16, 20, "%s page deck" % c.id)
		assert_eq(copies.size() + c.keepsakes.size(), 10, "%s has 10 cards, keepsakes included" % c.id)
	else:
		assert_eq(c.deck.size(), rules.starting_deck, "%s starter deck" % c.id)
