extends GutTest
## Road goal kinds added for the other 8 heroes (road_goal_data.gd): events,
## hits, kills, summons_at_once, card_plays on monsters carrying statuses,
## at_most ("never"), the hero's own objects on the board, the carter's flask
## and the new edge hint triggers. Events are fed to the runner directly, so
## each counter is checked on its own.

var hero: ClassData
var spawnling: EnemyData


func before_each() -> void:
	hero = load("res://data/classes/lamplighter.tres") as ClassData
	spawnling = load("res://data/enemies/spawnling.tres") as EnemyData


func _road(win: Array[RoadGoalData], gold: Array[RoadGoalData] = [], objects: Array[RoadObjectData] = [], hint: HintData = null) -> RoadData:
	var b: RoadBeatData = RoadBeatData.new()
	b.index = 1
	b.arena = load("res://data/arenas/road_yard.tres") as ArenaData
	b.win = win
	b.gold = gold
	b.fail_bell = 20
	b.objects = objects
	b.edge_hint = hint
	var w: RoadWaveData = RoadWaveData.new()
	w.enemy = spawnling
	w.hexes = [Vector2i(3, 0), Vector2i(-3, 0)]
	b.waves = [w]
	var r: RoadData = RoadData.new()
	r.id = &"test_road"
	r.class_id = &"lamplighter"
	r.beats = [b]
	return r


func _goal(counter: StringName, props: Dictionary = {}) -> RoadGoalData:
	var g: RoadGoalData = RoadGoalData.new()
	g.counter = counter
	for k: String in props:
		g.set(k, props[k])
	return g


func _event(r: RoadRunner, type: BattleEvent.Type, actor: int, target: int, amount: int = 0, key: StringName = &"") -> BattleEvent:
	var e: BattleEvent = BattleEvent.new()
	e.type = type
	e.tick = r.battle.tick
	e.actor = actor
	e.target = target
	e.amount = amount
	e.key = key
	r.battle.events.append(e)
	return e


func _monster(r: RoadRunner) -> Unit:
	return r.battle.monsters()[0]


func _status(u: Unit, id: StringName, stacks: int = 1) -> void:
	var inst: StatusInstance = StatusInstance.new()
	inst.data = load("res://data/statuses/%s.tres" % id) as StatusData
	inst.stacks = stacks
	u.statuses[id] = inst


func test_events_counter_filters_by_type_key_roles_and_amount() -> void:
	var g: RoadGoalData = _goal(&"events", {"event": &"PUSHED", "actor_role": &"monster", "target_role": &"hero", "at_least": 2})
	var r: RoadRunner = RoadRunner.start(_road([g]), 1, hero)
	var m: Unit = _monster(r)
	_event(r, BattleEvent.Type.PUSHED, m.id, r.hero_id, 1)
	_event(r, BattleEvent.Type.PUSHED, r.hero_id, m.id, 1)
	r.update()
	assert_eq(r.count(g), 1, "only a monster pushed by the hero counts")
	_event(r, BattleEvent.Type.PUSHED, m.id, r.hero_id, 1)
	r.update()
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS)
	var heads: RoadGoalData = _goal(&"events", {"event": &"COIN_TOSSED", "min_amount": 1, "key": &""})
	var r2: RoadRunner = RoadRunner.start(_road([heads]), 1, hero)
	_event(r2, BattleEvent.Type.COIN_TOSSED, r2.hero_id, -1, 0)
	r2.update()
	assert_eq(r2.count(heads), 0, "tails is below min_amount")
	_event(r2, BattleEvent.Type.COIN_TOSSED, r2.hero_id, -1, 1)
	r2.update()
	assert_eq(r2.count(heads), 1)


func test_hits_and_kills_read_card_enemy_statuses_and_gauge() -> void:
	var exposed: RoadGoalData = _goal(&"hits", {"card": &"arc_the_wick", "statuses": [&"exposed"] as Array[StringName], "enemy": &"spawnling"})
	var big: RoadGoalData = _goal(&"hits", {"min_amount": 5})
	var knell: RoadGoalData = _goal(&"kills", {"statuses": [&"knell"] as Array[StringName], "stacks_at_least": 3})
	var r: RoadRunner = RoadRunner.start(_road([exposed, big, knell]), 1, hero)
	var m: Unit = _monster(r)
	var d: BattleEvent = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, m.id, 2)
	d.source_hero = r.hero_id
	d.source_card = &"arc_the_wick"
	r.update()
	assert_eq(r.count(exposed), 0, "not Exposed at the hit")
	_status(m, &"exposed")
	_status(m, &"knell", 2)
	d = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, m.id, 6)
	d.source_hero = r.hero_id
	d.source_card = &"arc_the_wick"
	r.update()
	assert_eq(r.count(exposed), 1)
	assert_eq(r.count(big), 1, "a 6 damage hit")
	_event(r, BattleEvent.Type.UNIT_DIED, r.hero_id, m.id)
	r.update()
	assert_eq(r.count(knell), 0, "killed at Knell 2, not 3")
	var m2: Unit = r.battle.monsters()[1]
	_status(m2, &"knell", 3)
	d = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, m2.id, 1)
	d.source_hero = r.hero_id
	r.update()
	_event(r, BattleEvent.Type.UNIT_DIED, r.hero_id, m2.id)
	r.update()
	assert_eq(r.count(knell), 1)


func test_card_plays_with_statuses_count_only_hits_on_monsters_carrying_them() -> void:
	var g: RoadGoalData = _goal(&"card_plays", {"card": &"arc_the_wick", "min_hits": 2, "statuses": [&"pressure", &"exposed"] as Array[StringName]})
	var r: RoadRunner = RoadRunner.start(_road([g]), 1, hero)
	var a: Unit = r.battle.monsters()[0]
	var b: Unit = r.battle.monsters()[1]
	_status(a, &"pressure")
	_status(a, &"exposed")
	_status(b, &"exposed")
	_event(r, BattleEvent.Type.CARD_PLAYED, r.hero_id, -1, 0, &"arc_the_wick")
	for u: Unit in [a, b]:
		var d: BattleEvent = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, u.id, 1)
		d.source_hero = r.hero_id
		d.source_card = &"arc_the_wick"
	r.update()
	assert_eq(r.count(g), 0, "only one of the two carries both")
	_status(b, &"pressure")
	_event(r, BattleEvent.Type.CARD_PLAYED, r.hero_id, -1, 0, &"arc_the_wick")
	for u: Unit in [a, b]:
		var d: BattleEvent = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, u.id, 1)
		d.source_hero = r.hero_id
		d.source_card = &"arc_the_wick"
	r.update()
	assert_eq(r.count(g), 1)


func test_at_most_fails_a_never_goal_once_it_passes() -> void:
	var never: RoadGoalData = _goal(&"events", {"event": &"STATUS_APPLIED", "key": &"taken_hold", "target_role": &"hero", "at_least": 0, "at_most": 0})
	var r: RoadRunner = RoadRunner.start(_road([_goal(&"hits")], [never]), 1, hero)
	var m: Unit = _monster(r)
	_event(r, BattleEvent.Type.STATUS_APPLIED, -1, r.hero_id, 1, &"taken_hold")
	var d: BattleEvent = _event(r, BattleEvent.Type.DAMAGE, r.hero_id, m.id, 1)
	d.source_hero = r.hero_id
	r.update()
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS)
	assert_false(r.gold, "the deep took hold: no Gold")


func test_objects_stand_on_the_board_and_summons_at_once_counts_them() -> void:
	var o: RoadObjectData = RoadObjectData.new()
	o.summon = load("res://data/summons/lamp.tres") as SummonData
	o.hexes = [Vector2i(1, 0), Vector2i(0, 2)]
	var g: RoadGoalData = _goal(&"summons_at_once", {"at_least": 2})
	var r: RoadRunner = RoadRunner.start(_road([g], [], [o]), 1, hero)
	var lamps: int = 0
	for u: Unit in r.battle.units:
		if u.kind == Unit.Kind.SUMMON and u.owner_id == r.hero_id and u.alive:
			lamps += 1
	assert_eq(lamps, 2, "both lamps stand at the start, owned by the hero")
	r.update()
	assert_eq(r.count(g), 2)


func test_kit_objects_belong_to_their_out_the_door_beat() -> void:
	var otd: RoadData = RoadBook.load_default().out_the_door()
	var kit: RoadKitData = otd.kit_for(&"lamplighter")
	assert_eq(kit.objects_for(1)[0].hexes.size(), 3, "three street lamps in beat 1")
	assert_eq(kit.objects_for(5)[0].hexes, [Vector2i(4, 0)] as Array[Vector2i], "the stacked lane's lamp 2 hexes east of the Spawnling")
	var r: RoadRunner = RoadRunner.start(otd, 5, hero)
	var lamp: Unit = r.battle.board.unit_at(Vector2i(4, 0))
	assert_not_null(lamp)
	assert_eq(lamp.owner_id, r.hero_id)


func test_the_carter_stops_by_the_hero_and_throws_a_flask_each_bell() -> void:
	var otd: RoadData = RoadBook.load_default().out_the_door()
	var bell: ClassData = load("res://data/classes/bellringer.tres") as ClassData
	var r: RoadRunner = RoadRunner.start(otd, 6, bell)
	assert_eq(r.ally().summon.id, &"carter")
	var before: int = 0
	for m: Unit in r.battle.monsters():
		before += m.hp
	var ticks: int = int(r.battle.rules.bell_seconds * r.battle.rules.tick_rate) * 4 + 2
	r.run(ticks)
	var after: int = 0
	for m: Unit in r.battle.monsters():
		after += m.hp
	assert_lt(after, before, "the flasks burn the monsters")
	assert_true(r.count(_goal(&"ally_home")) == 1, "the carter reached their stop")


func test_new_hint_triggers_fire_on_their_events() -> void:
	var h: HintData = HintData.new()
	h.text = "Exposed."
	h.trigger = &"status"
	h.status_id = &"exposed"
	var r: RoadRunner = RoadRunner.start(_road([_goal(&"all_down")], [], [], h), 1, hero)
	var m: Unit = _monster(r)
	_event(r, BattleEvent.Type.STATUS_APPLIED, r.hero_id, m.id, 1, &"knell")
	r.update()
	assert_false(r.hint_shown())
	_status(m, &"exposed")
	_event(r, BattleEvent.Type.STATUS_APPLIED, r.hero_id, m.id, 1, &"exposed")
	r.update()
	assert_true(r.hint_shown())
	for trig: StringName in [&"burst", &"hero_pushed", &"summon_lost", &"gauge"]:
		assert_true(RoadRunner.HINT_TRIGGERS.has(trig), String(trig))


func test_road_feed_carries_the_walkers_view() -> void:
	var r: RoadRunner = RoadRunner.start(_road([_goal(&"all_down")]), 1, hero)
	var f: Dictionary = RoadFeed.build(r)
	assert_eq(f["road"], "test_road")
	assert_eq((f["units"] as Array).size(), 3, "the hero and two Spawnlings")
	assert_gt((f["hexes"] as Array).size(), 30)
	assert_true(f.has("hand") and f.has("tray") and f.has("danger") and f.has("street_line"))
