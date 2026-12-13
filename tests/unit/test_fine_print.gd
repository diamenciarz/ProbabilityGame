extends GutTest
## Notary Fine Print: the intent a monster within 3 hexes plans to declare
## at the next Bell (class overview, core rules 16.4).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type


func _notary() -> ClassData:
	var c: ClassData = BF.hero_class()
	c.id = &"notary_of_the_deep"
	c.fine_print_range = 3
	return c


func _bite(damage: int = 4) -> IntentData:
	var i: IntentData = BF.intent([Vector2i(1, 0)], damage)
	i.id = &"bite"
	return i


func test_notary_range_comes_from_class_data() -> void:
	var notary: ClassData = load("res://data/classes/notary_of_the_deep.tres")
	var stoker: ClassData = load("res://data/classes/stoker.tres")
	assert_eq(notary.fine_print_range, 3, "Notary sees within 3")
	assert_eq(stoker.fine_print_range, 0, "other classes have no Fine Print")


func test_preview_matches_the_declaration_and_changes_nothing() -> void:
	var b: Battle = BF.make([_notary()])
	var m: Unit = b.spawn_monster(BF.enemy(20, _bite(), 2), Vector2i(3, 0))
	var hero: Unit = b.heroes()[0]
	var events_before: int = b.events.size()
	var plans: Array[PlannedIntent] = b.planned_intents(hero)
	assert_eq(plans.size(), 1)
	assert_eq(plans[0].monster_id, m.id)
	assert_eq(plans[0].damage, 4)
	assert_false(plans[0].snap)
	assert_eq(b.events.size(), events_before, "the query emits nothing")
	assert_eq(b.intents.size(), 0, "the query declares nothing")
	assert_eq(m.hex, Vector2i(3, 0), "the query does not move the monster")
	assert_false(m.alternate_next)
	var hexes: Array[Vector2i] = plans[0].hexes()
	var stand: Vector2i = plans[0].stand_hex
	b.step()
	assert_eq(m.hex, stand, "they declare from the hex the plan chose")
	var started: BattleEvent = BF.events_of(b, T.TELEGRAPH_STARTED)[0]
	assert_eq(started.actor, m.id)
	assert_eq(started.amount, 4)
	assert_eq(started.key, &"bite")
	assert_eq(started.hexes, hexes)


func test_only_an_acting_notary_sees_monsters_within_3() -> void:
	var near: IntentData = BF.intent([Vector2i(1, 0)], 3)
	near.id = &"near"
	var b: Battle = BF.make([_notary(), BF.hero_class()])
	b.spawn_monster(BF.enemy(10, near), Vector2i(3, 0))
	b.spawn_monster(BF.enemy(10, _bite()), Vector2i(0, 4))
	var notary: Unit = b.heroes()[0]
	var other: Unit = b.heroes()[1]
	var seen: Array[PlannedIntent] = b.planned_intents(notary)
	assert_eq(seen.size(), 1, "distance 3 is in range, distance 4 is not")
	assert_eq(seen[0].data.id, &"near")
	assert_eq(b.planned_intents(other).size(), 0, "a class without the trait sees nothing")
	notary.hero.downed = true
	assert_eq(b.planned_intents(notary).size(), 0, "a downed Notary cannot act, so sees nothing")


func test_the_plan_follows_the_board() -> void:
	var b: Battle = BF.make([_notary()])
	b.spawn_monster(BF.enemy(20, _bite(3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	b.step()
	var before: Array[Vector2i] = b.planned_intents(hero)[0].hexes()
	assert_true(before.has(hero.hex), "while the hero stands still, the next intent covers them")
	BF.advance_to(b, 30)
	BF.act(b, BattleCommand.step_to(0, hero.id, Vector2i(0, 1)))
	assert_eq(hero.hex, Vector2i(0, 1))
	var after: Array[Vector2i] = b.planned_intents(hero)[0].hexes()
	assert_false(after == before, "moving off the line changes the plan")
	assert_true(after.has(Vector2i(0, 1)))
	BF.advance_to(b, b.bell_ticks)
	var expected: Array[Vector2i] = b.planned_intents(hero)[0].hexes()
	b.step()
	var started: Array[BattleEvent] = BF.events_of(b, T.TELEGRAPH_STARTED)
	assert_eq(started[started.size() - 1].hexes, expected)
	assert_eq(started[started.size() - 1].tick, b.bell_ticks)


func test_a_slow_intent_hides_the_bell_it_outlasts() -> void:
	var slow: IntentData = BF.intent([Vector2i(1, 0)], 2, IntentData.Speed.SLOW)
	slow.id = &"slow"
	var b: Battle = BF.make([_notary()])
	var m: Unit = b.spawn_monster(BF.enemy(20, slow), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	assert_eq(b.planned_intents(hero).size(), 1, "before the first Bell, the Slow intent is the plan")
	b.step()
	assert_eq(b.planned_intents(hero).size(), 0, "it is still live at the next Bell")
	BF.advance_to(b, 2 * b.bell_ticks)
	var again: Array[PlannedIntent] = b.planned_intents(hero)
	assert_eq(again.size(), 1, "the Bell that resolves it is when they declare again")
	var hexes: Array[Vector2i] = again[0].hexes()
	b.step()
	var started: Array[BattleEvent] = BF.events_of(b, T.TELEGRAPH_STARTED)
	var last: BattleEvent = started[started.size() - 1]
	assert_eq(last.actor, m.id)
	assert_eq(last.tick, 2 * b.bell_ticks)
	assert_eq(last.hexes, hexes)


func test_riposte_instead_of_an_intent_shows_nothing() -> void:
	var g: GuardData = GuardData.new()
	g.kind = GuardData.Kind.RIPOSTE
	g.when = GuardData.When.NO_HERO_IN_REACH
	var e: EnemyData = BF.enemy(20, _bite(5))
	e.guards = [g]
	var b: Battle = BF.make([_notary()])
	b.spawn_monster(e, Vector2i(3, 0))
	assert_eq(b.planned_intents(b.heroes()[0]).size(), 0)
	b.step()
	assert_null(BF.last_of(b, T.TELEGRAPH_STARTED))
	assert_not_null(BF.last_of(b, T.RIPOSTE_RAISED))


func test_snap_is_the_planned_intent_and_the_following_bell_is_not() -> void:
	var main: IntentData = BF.intent([Vector2i(1, 0)], 6, IntentData.Speed.SLOW)
	main.id = &"main"
	var e: EnemyData = BF.enemy(30, main)
	e.snap_intent = BF.intent([Vector2i(1, 0)], 3, IntentData.Speed.SNAP)
	e.snap_intent.id = &"snap"
	var b: Battle = BF.make([_notary()])
	var m: Unit = b.spawn_monster(e, Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	var plans: Array[PlannedIntent] = b.planned_intents(hero)
	assert_eq(plans.size(), 1)
	assert_true(plans[0].snap)
	assert_eq(plans[0].damage, 3)
	assert_eq(plans[0].data.id, &"snap")
	b.step()
	var started: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	assert_eq(started.key, &"snap")
	assert_eq(started.hexes, plans[0].hexes())
	assert_eq(m.last_snap_bell, 0)
	var nxt: Array[PlannedIntent] = b.planned_intents(hero)
	assert_eq(nxt.size(), 1, "the Snap resolves before the next Bell, so the main intent is next")
	assert_false(nxt[0].snap)
	assert_eq(nxt[0].data.id, &"main")
	assert_eq(nxt[0].damage, 6)


func test_a_snap_that_owes_riposte_hides_the_next_intent() -> void:
	var g: GuardData = GuardData.new()
	g.kind = GuardData.Kind.RIPOSTE
	g.when = GuardData.When.AFTER_SNAP
	var e: EnemyData = BF.enemy(30, _bite(6))
	e.snap_intent = BF.intent([Vector2i(1, 0)], 3, IntentData.Speed.SNAP)
	e.guards = [g]
	var b: Battle = BF.make([_notary()])
	b.spawn_monster(e, Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	assert_true(b.planned_intents(hero)[0].snap, "before the Snap, that is what the next Bell declares")
	b.step()
	assert_eq(b.planned_intents(hero).size(), 0, "the Snap will resolve and the next Bell is Riposte")
	BF.advance_to(b, b.bell_ticks)
	assert_eq(b.planned_intents(hero).size(), 0)
	b.step()
	assert_not_null(BF.last_of(b, T.RIPOSTE_RAISED))


func test_marked_and_alternating_intents() -> void:
	var cluster: IntentData = BF.intent([Vector2i(0, 0), Vector2i(1, 0)], 3, IntentData.Speed.STANDARD, IntentData.Anchor.MARKED, 4)
	cluster.id = &"cluster"
	var b: Battle = BF.make([_notary()])
	b.spawn_monster(BF.enemy(20, cluster), Vector2i(3, 0))
	var hero: Unit = b.heroes()[0]
	var marked: PlannedIntent = b.planned_intents(hero)[0]
	assert_eq(marked.data.id, &"cluster")
	assert_true(marked.hexes().has(hero.hex))
	b.step()
	assert_eq(BF.events_of(b, T.TELEGRAPH_STARTED)[0].hexes, marked.hexes())
	var rake: IntentData = BF.intent([Vector2i(1, 0)], 2)
	rake.id = &"rake"
	var undertow: IntentData = BF.intent([Vector2i(1, 0)], 9)
	undertow.id = &"undertow"
	var e: EnemyData = BF.enemy(20, rake)
	e.alternate_intent = undertow
	var b2: Battle = BF.make([_notary()])
	var m: Unit = b2.spawn_monster(e, Vector2i(1, 0))
	assert_eq(b2.planned_intents(b2.heroes()[0])[0].data.id, &"rake")
	b2.step()
	assert_true(m.alternate_next, "declaring flips which intent is next")
	var nxt: PlannedIntent = b2.planned_intents(b2.heroes()[0])[0]
	assert_eq(nxt.data.id, &"undertow")
	assert_eq(nxt.damage, 9)
	b2.planned_intents(b2.heroes()[0])
	assert_true(m.alternate_next, "reading the plan does not flip it")


func test_planned_damage_includes_the_fathom_bonus() -> void:
	var s: BattleSetup = BF.setup([_notary()])
	s.fathom = 2
	var b: Battle = Battle.new(s)
	b.spawn_monster(BF.enemy(10, _bite(4)), Vector2i(1, 0))
	assert_eq(b.planned_intents(b.heroes()[0])[0].damage, 5, "Fathom 2 adds 1 intent damage")


func test_planned_ray_stops_on_a_building_and_passes_a_wall() -> void:
	var line: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var built: ArenaData = BF.arena()
	built.buildings = [Vector2i(2, 0)]
	var b: Battle = BF.make([_notary()], 1, built)
	b.spawn_monster(BF.enemy(20, BF.intent(line, 5)), Vector2i(3, 0))
	var plans: Array[PlannedIntent] = b.planned_intents(b.heroes()[0])
	assert_eq(plans.size(), 1)
	var shown: Array[Vector2i] = b.planned_hexes(plans[0])
	assert_eq(shown.size(), 1, "the building is in the ray and stops it")
	assert_eq(shown[0], Vector2i(2, 0))
	var walled: ArenaData = BF.arena()
	walled.walls = [Vector2i(2, 0)]
	var b2: Battle = BF.make([_notary()], 1, walled)
	b2.spawn_monster(BF.enemy(20, BF.intent(line, 5)), Vector2i(3, 0))
	var through: Array[Vector2i] = b2.planned_hexes(b2.planned_intents(b2.heroes()[0])[0])
	assert_eq(through.size(), 3, "a wall does not stop the planned ray")
	assert_eq(through[2], Vector2i(0, 0))
