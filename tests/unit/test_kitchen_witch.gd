extends GutTest
## Kitchen Witch (docs/classes/overview.md section 1): Larder, Ladle Lob's
## single-card combo, Simmer's cauldron and Three-Course Supper.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero holding `cards`, at tick 1, with a monster far away to keep the fight running.
func _battle(cards: Array[CardData], hp: int = 22) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards, [], 0, null, hp)], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _events_for(b: Battle, type: BattleEvent.Type, key: StringName, after_tick: int = -1) -> int:
	var n: int = 0
	for e: BattleEvent in BF.events_of(b, type):
		if e.key == key and e.tick > after_tick:
			n += 1
	return n


func test_larder_gives_an_eight_face_tray() -> void:
	var c: ClassData = load("res://data/classes/kitchen_witch.tres") as ClassData
	var b: Battle = BF.make([c])
	assert_eq(b.heroes()[0].hero.tray_size, 8)


func test_ladle_lob_fires_a_combo_from_one_card() -> void:
	var b: Battle = _battle([_card("ladle_lob")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"steam")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", m.id))
	assert_eq(_events_for(b, BattleEvent.Type.COMBO, &"froth"), 1, "Milk then Steam: Froth")
	assert_lt(m.hp, 30)


func test_ladle_lob_does_not_damage_an_ally() -> void:
	var b: Battle = BF.make([BF.hero_class([_card("ladle_lob")]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	ally.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", ally.id))
	assert_eq(ally.hp, 12, "no damage; Milk on an ally heals 2")


func test_simmer_needs_an_essence() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs socket 0")


func test_simmer_cauldron_heals_and_feeds_adjacent_allies_each_bell() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	u.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(1, 0))
	assert_not_null(pot)
	assert_eq(pot.max_hp, 6)
	assert_eq(pot.team, u.team)
	assert_eq(u.hero.rites.size(), 1, "Simmer counts as a running Rite")
	BF.advance_to(b, 121)
	assert_eq(u.hp, 12, "heal 2 at the Bell")
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:cheese", 1), 1, "one Essence of the socketed element")
	BF.advance_to(b, 361)
	assert_eq(u.hp, 16, "three Bells of cooking")
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:cheese", 1), 3)
	assert_false(pot.alive, "the cauldron is gone after 3 Bells")
	assert_eq(u.hero.rites.size(), 0, "and the Rite has ended")


func test_simmer_skips_allies_not_adjacent_to_the_cauldron() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	u.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	b.board.place(u, Vector2i(-2, 0))
	BF.advance_to(b, 121)
	assert_eq(u.hp, 10)
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:milk", 1), 0)


func test_destroying_the_cauldron_ends_simmer() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"ferment")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 9)), Vector2i(2, 0))
	BF.advance_to(b, 241)
	assert_false(pot.alive)
	assert_eq(u.hero.rites.size(), 0)


func test_three_course_supper() -> void:
	var supper: CardData = _card("three_course_supper")
	var b: Battle = BF.make([BF.hero_class([supper]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(0, 2))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	u.hp = 10
	ally.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.play(0, u.id, &"three_course_supper"))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs socket 2", "all three ingredients needed")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"ferment")
	BF.act(b, BattleCommand.play(0, u.id, &"three_course_supper"))
	assert_eq(u.hp, 14, "the Witch heals 4")
	assert_eq(u.rind, 3)
	assert_eq(ally.hp, 14, "allies within 2 heal 4")
	assert_eq(ally.rind, 3)
	assert_eq(m.hp, 27, "monsters within 2 take 3")
	assert_true(m.has_status(&"curdled"))
	assert_eq(m.stacks(&"proving"), 2)
	assert_eq(far.hp, 30, "radius 2 only")
