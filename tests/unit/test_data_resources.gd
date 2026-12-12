extends GutTest


func test_sample_die_loads() -> void:
	var die: DiceData = load("res://data/dice/d6.tres") as DiceData
	assert_not_null(die)
	assert_eq(die.id, &"d6")
	assert_eq(die.face_count(), 6)
	assert_eq(Array(die.faces), [1, 2, 3, 4, 5, 6])


func test_sample_die_rolls_a_face() -> void:
	var die: DiceData = load("res://data/dice/d6.tres") as DiceData
	var rng: SimRng = SimRng.new(3)
	for i: int in 50:
		assert_has(Array(die.faces), die.roll(rng))


func test_sample_card_loads_with_dice() -> void:
	var card: CardData = load("res://data/cards/strike.tres") as CardData
	assert_not_null(card)
	assert_eq(card.id, &"strike")
	assert_eq(card.cooldown_group, &"attack")
	assert_gt(card.cooldown_seconds, 0.0)
	assert_eq(card.dice.size(), 1)
	assert_eq(card.dice[0].id, &"d6")


func test_every_data_file_loads() -> void:
	for dir_path: String in ["res://data/dice", "res://data/cards"]:
		for file_name: String in ResourceLoader.list_directory(dir_path):
			if file_name.ends_with(".tres"):
				var res: Resource = load(dir_path.path_join(file_name))
				assert_not_null(res, file_name)
