extends GutTest
## The Notary's reach cards: Subpoena (pull 2 toward the Notary, 1 damage) and
## Witness (an ally, or the Notary alone, loads their next class-dice roll).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const SUBPOENA: String = "res://data/cards/subpoena.tres"
const WITNESS: String = "res://data/cards/witness.tres"
const NOTARY: String = "res://data/classes/notary_of_the_deep.tres"


func _caster(cards: Array[CardData], heroes: int = 1) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		classes.append(BF.hero_class(cards))
	var b: Battle = BF.make(classes, 1, BF.arena(7))
	for i: int in heroes:
		b.board.place(b.heroes()[i], Vector2i(0, 0) if i == 0 else Vector2i(1, 0))
	# A monster far away keeps the fight from ending on the first tick.
	b.spawn_monster(BF.enemy(900), Vector2i(0, -7))
	return b


func _subpoena() -> CardData:
	return load(SUBPOENA) as CardData


func test_subpoena_pulls_two_hexes_and_deals_one_damage() -> void:
	var b: Battle = _caster([_subpoena()] as Array[CardData])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(50), Vector2i(-5, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"subpoena", m.id, m.hex))
	assert_eq(m.hex, Vector2i(-3, 0), "pulled 2 of the 5 hexes toward the Notary")
	assert_eq(m.hp, 49, "1 damage")
	assert_eq(u.hp, u.max_hp, "no drawback")


func test_subpoena_reaches_range_five_and_not_six() -> void:
	var b: Battle = _caster([_subpoena()] as Array[CardData])
	var u: Unit = b.heroes()[0]
	var far: Unit = b.spawn_monster(BF.enemy(50), Vector2i(-6, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"subpoena", far.id, far.hex))
	assert_eq(far.hex, Vector2i(-6, 0), "out of range: nothing happens")
	assert_eq(far.hp, 50)


func test_subpoena_pull_stops_at_a_blocker_like_any_pull() -> void:
	var b: Battle = _caster([_subpoena()] as Array[CardData])
	var u: Unit = b.heroes()[0]
	var blocker: Unit = b.spawn_monster(BF.enemy(50), Vector2i(-4, 0))
	var m: Unit = b.spawn_monster(BF.enemy(50), Vector2i(-5, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"subpoena", m.id, m.hex))
	assert_eq(m.hex, Vector2i(-5, 0), "the unit in the way stops the pull")
	assert_eq(blocker.hex, Vector2i(-4, 0), "and is not moved")
	assert_eq(m.hp, 49, "the damage still lands")


func test_subpoena_stops_next_to_the_notary() -> void:
	var b: Battle = _caster([_subpoena()] as Array[CardData])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(50), Vector2i(-2, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"subpoena", m.id, m.hex))
	assert_eq(HexCoord.distance_v(u.hex, m.hex), 1, "a pull never lands on the Notary")


func test_witness_loads_the_allys_next_roll_only() -> void:
	var w: CardData = load(WITNESS) as CardData
	var b: Battle = _caster([w] as Array[CardData], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"witness", ally.id, ally.hex))
	assert_true(ally.hero.group(&"class_dice").load_next, "the ally's class dice are loaded")
	assert_false(u.hero.group(&"class_dice").load_next, "the Notary's are not")
	b._dice.roll_group(ally, &"class_dice")
	assert_false(ally.hero.group(&"class_dice").load_next, "the load is spent by that roll")
	b._dice.roll_group(ally, &"class_dice")
	assert_false(ally.hero.group(&"class_dice").load_next, "the roll after it is an ordinary one")


func test_witness_targets_the_notary_when_alone() -> void:
	var w: CardData = load(WITNESS) as CardData
	var b: Battle = _caster([w] as Array[CardData])
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"witness", u.id, u.hex))
	assert_true(u.hero.group(&"class_dice").load_next, "alone, the card loads the Notary's own dice")


func _bot_witness_target(heroes: int) -> int:
	var cls: ClassData = load(NOTARY) as ClassData
	var classes: Array[ClassData] = []
	for i: int in heroes:
		classes.append(cls)
	var b: Battle = BF.make(classes, 1, BF.arena(7))
	b.board.place(b.heroes()[0], Vector2i(0, 0))
	if heroes > 1:
		b.board.place(b.heroes()[1], Vector2i(-1, 0))
	b.spawn_monster(BF.enemy(500), Vector2i(0, -3))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var p: Array = bot._plan(b, u, load(WITNESS) as CardData)
	assert_false(p.is_empty(), "Witness always has a target")
	var cmd: BattleCommand = p[1]
	return cmd.target_id - u.id


func test_the_bot_plays_witness_on_an_ally_and_on_itself_when_alone() -> void:
	assert_eq(_bot_witness_target(1), 0, "alone: itself")
	assert_ne(_bot_witness_target(2), 0, "with an ally in range: the ally")
