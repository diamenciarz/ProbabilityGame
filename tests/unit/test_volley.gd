extends GutTest
## Volley: one hero's Arts or Calls cards within the window of the Volley's
## first card, all hitting a shared unit, deal more. The rules no longer have
## Volley (its data multipliers are all 100%); these tests run the code that is
## still there on BF.legacy_rules() until that code is removed.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _cards() -> Array[CardData]:
	var out: Array[CardData] = []
	for i: int in 4:
		out.append(BF.strike(StringName("s%d" % i), 4, 3.0, 5))
	return out


## One hero (or more) with four 4-damage strikes, at tick 1.
func _battle(heroes: int = 1) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		classes.append(BF.hero_class(_cards()))
	var b: Battle = BF.make(classes, 1, BF.arena(6), BF.legacy_rules())
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))  # keeps the fight running
	BF.advance_to(b, 1)
	return b


func _play_at(b: Battle, t: int, hero: Unit, card_index: int, target: Unit) -> void:
	BF.advance_to(b, t)
	BF.act(b, BattleCommand.play(0, hero.id, StringName("s%d" % card_index), target.id))


func _percents(b: Battle) -> Array[int]:
	var out: Array[int] = []
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.VOLLEY):
		out.append(e.amount)
	return out


func test_multiplier_by_position() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	assert_eq(m.hp, 96, "1st card: x1")
	_play_at(b, 2, u, 1, m)
	assert_eq(m.hp, 91, "2nd card: 4 x 1.25 = 5")
	_play_at(b, 3, u, 2, m)
	assert_eq(m.hp, 84, "3rd card: 4 x 1.75 = 7")
	_play_at(b, 4, u, 3, m)
	assert_eq(m.hp, 77, "4th card: still x1.75")
	assert_eq(_percents(b), [125, 175, 175] as Array[int])
	assert_eq(u.hero.volleys, 1)


func test_window_edge_just_inside() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	_play_at(b, 46, u, 1, m)  # 45 ticks = exactly 1.5 s after the first card
	assert_eq(m.hp, 91)
	assert_eq(_percents(b), [125] as Array[int])


func test_window_edge_just_outside() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	_play_at(b, 47, u, 1, m)  # 46 ticks: outside the window, a new Volley starts
	assert_eq(m.hp, 92)
	assert_true(_percents(b).is_empty())
	_play_at(b, 48, u, 2, m)
	assert_eq(m.hp, 87, "the late card started a new Volley")


func test_window_counts_from_the_first_card() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	_play_at(b, 40, u, 1, m)
	_play_at(b, 50, u, 2, m)
	assert_eq(m.hp, 100 - 4 - 5 - 4)


func test_different_targets_do_not_chain() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var m1: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	var m2: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, -1))
	_play_at(b, 1, u, 0, m1)
	_play_at(b, 2, u, 1, m2)
	_play_at(b, 3, u, 2, m1)
	assert_eq(m1.hp, 92)
	assert_eq(m2.hp, 96)
	assert_true(_percents(b).is_empty(), "a card that misses the shared unit ends the Volley")


func test_different_heroes_do_not_chain() -> void:
	var b: Battle = _battle(2)
	var a: Unit = b.heroes()[0]
	var c: Unit = b.heroes()[1]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(1, 1))
	# 1.3 s apart: outside the 1.0 s Duet window, inside the Volley window.
	_play_at(b, 1, a, 0, m)
	_play_at(b, 40, c, 0, m)
	assert_eq(m.hp, 92)
	assert_true(_percents(b).is_empty())


func test_rites_neither_chain_nor_break() -> void:
	var st: StatusData = StatusData.new()
	st.id = &"test_rite"
	st.harmful = false
	var rite: CardData = BF.card(&"rite", CardData.Group.RITES, 6.0, CardData.Target.SELF, 0, [])
	rite.rite_status = st
	rite.duration_bells = 1
	var cards: Array[CardData] = _cards()
	cards.append(rite)
	var b: Battle = BF.make([BF.hero_class(cards)], 1, BF.arena(6), BF.legacy_rules())
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	BF.act(b, BattleCommand.play(0, u.id, &"rite", u.id))
	_play_at(b, 3, u, 1, m)
	assert_eq(m.hp, 91)


func test_window_and_multipliers_come_from_data() -> void:
	var r: RulesData = BF.rules()
	r.volley_window_seconds = 0.5
	r.volley_percents = PackedInt32Array([100, 200])
	var b: Battle = BF.make([BF.hero_class(_cards())], 1, BF.arena(6), r)
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	_play_at(b, 1, u, 0, m)
	_play_at(b, 16, u, 1, m)
	assert_eq(m.hp, 88, "2nd card x2")
	_play_at(b, 17, u, 2, m)
	assert_eq(m.hp, 84, "outside a 0.5 s window")


func test_bot_batches_into_volleys() -> void:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.legacy_rules()
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.rng_seed = 42
	s.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	var b: Battle = Battle.new(s)
	var bot: BotPolicy = BotPolicy.new(b.rules)
	while not b.ended:
		for c: BattleCommand in bot.decide(b):
			b.submit(c)
		b.step()
	assert_gt(b.heroes()[0].hero.volleys, 0)
