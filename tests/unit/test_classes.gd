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
		if DEDICATED_DECKS.has(row[0]):
			_assert_two_copies_each(c)
		else:
			assert_eq(c.deck.size(), rules.starting_deck, "%s starter deck" % row[0])
		assert_not_null(c.class_dice, "%s dice" % row[0])
		var errors: PackedStringArray = RunDeck.from_class(c, rules).validate()
		assert_eq(errors.size(), 0, "%s deck: %s" % [row[0], ", ".join(errors)])


## Classes whose deck is their class page's deck (core rules 16.3): two
## copies of each non-keepsake card, three when there are fewer than four.
const DEDICATED_DECKS: Array[String] = ["kitchen_witch", "stoker", "lamplighter", "lockkeeper", "underwriter", "the_half_drowned", "notary_of_the_deep", "bellringer", "affineur", "scrap_shepherd"]


func _assert_two_copies_each(c: ClassData) -> void:
	var copies: Dictionary[StringName, int] = {}
	for card: CardData in c.deck:
		copies[card.id] = copies.get(card.id, 0) + 1
	var want: int = 3 if copies.size() < 4 else 2
	for id: StringName in copies:
		assert_eq(copies[id], want, "%s: %d copies of %s" % [c.id, want, id])
	for k: CardData in c.keepsakes:
		assert_false(copies.has(k.id), "%s: keepsake %s is not in the deck" % [c.id, k.id])


func test_every_class_finishes_a_fight() -> void:
	for row: Array in _classes_in_docs():
		var r: Dictionary = FightRunner.run_batch(1, 42, {"classes": [row[0]], "max_seconds": 200.0})
		var fight: Dictionary = r["results"][0]
		assert_true(["win", "loss", "timeout"].has(fight["outcome"]), String(row[0]))
		assert_eq(String(fight["heroes"][0]["class"]), String(row[0]))
		assert_gt(int(fight["heroes"][0]["cards_played"]), 0, "%s played cards" % row[0])

