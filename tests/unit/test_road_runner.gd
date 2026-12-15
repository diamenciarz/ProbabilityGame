extends GutTest
## RoadRunner (core/road/road_runner.gd): a beat's start state, success,
## failure, the retry rule for the edge hint, and Gold.

var book: RoadBook
var kw: ClassData
var stoker: ClassData


func before_each() -> void:
	book = RoadBook.load_default()
	kw = load("res://data/classes/kitchen_witch.tres") as ClassData
	stoker = load("res://data/classes/stoker.tres") as ClassData


func _otd(beat: int, hero: ClassData, retries: int = 0) -> RoadRunner:
	return RoadRunner.start(book.out_the_door(), beat, hero, 1, retries)


func _bells(r: RoadRunner, n: int) -> void:
	r.run(int(r.battle.rules.bell_seconds * r.battle.rules.tick_rate) * n)


func test_beat_builds_its_start_state_from_data() -> void:
	var r: RoadRunner = RoadRunner.start(book.across_town(&"stoker"), 4, stoker, 1)
	var me: Unit = r.hero()
	assert_true(r.battle.setup.scripted)
	assert_eq(me.hex, Vector2i(0, -1), "hero on the beat's hex")
	assert_eq(me.hero.gauge, 6, "Boiler starts at 6")
	assert_eq(me.hero.hand.keepsake_of.filter(func(c: CardData) -> bool: return c != null).size(), 2, "only Shovel and Blow the Valve")
	assert_eq(r.battle.monsters().size(), 3, "Bell 0 wave placed")
	assert_eq(r.street_line, "Valve when they close in, then Shovel.")


func test_kit_beat_uses_the_walkers_own_cards_and_lines() -> void:
	var r: RoadRunner = _otd(3, kw)
	var cards: Array[StringName] = []
	for c: CardData in r.hero().hero.hand.slots:
		if c != null:
			cards.append(c.id)
	assert_true(cards.has(&"ladle_lob"))
	assert_eq(r.street_line, "1, Q, 1: Lob with Force.")
	var s: RoadRunner = _otd(1, stoker)
	assert_eq(s.street_line, "Three valves. Then home.")
	assert_eq(s.hint_text, "That cost 2 Boiler. Step with Motion to skip it.")


func test_deck_order_is_kept_top_first() -> void:
	var r: RoadRunner = RoadRunner.start(book.across_town(&"kitchen_witch"), 2, kw, 1)
	assert_eq(r.hero().hero.hand.slots[0].id, &"three_course_supper", "Supper is on top of the deck")


func test_loaded_roll_shows_its_faces() -> void:
	var r: RoadRunner = RoadRunner.start(book.across_town(&"stoker"), 1, stoker, 1)
	r.run(r.battle.rules.tick_rate * 2)
	var labels: PackedStringArray = PackedStringArray()
	for f: Face in r.hero().hero.tray:
		labels.append(f.label())
	assert_true(labels.has("force_3"), "loaded Force x3 in the Tray: %s" % labels)
	assert_true(labels.has("motion_1"))


func test_success_when_every_win_goal_holds() -> void:
	var r: RoadRunner = _otd(1, kw)
	var me: Unit = r.hero()
	for h: Vector2i in [Vector2i(-2, 1), Vector2i(1, -1), Vector2i(2, 1)]:
		r.battle.relocate(me, h)
		r.run(1)
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS)
	assert_true(r.gold, "no HP lost is Gold")
	assert_true(r.battle.ended and r.battle.outcome == "win")


func test_failure_at_the_bell_limit() -> void:
	var r: RoadRunner = _otd(1, kw)
	_bells(r, 15)
	assert_eq(r.outcome, RoadRunner.Outcome.FAILURE)
	assert_eq(r.fail_reason, "bell")
	assert_eq(r.battle.bell_index, 14)


func test_failure_when_downed() -> void:
	var r: RoadRunner = _otd(3, kw)
	var me: Unit = r.hero()
	r.battle._deal_damage(null, me, me.hp + 99, -1, false, &"test")
	r.run(2)
	assert_eq(r.outcome, RoadRunner.Outcome.RUNNING, "Last Breath first")
	r.battle._deal_damage(null, me, me.hp + 99, -1, false, &"test")
	r.run(2)
	assert_eq(r.outcome, RoadRunner.Outcome.FAILURE)
	assert_eq(r.fail_reason, "downed")


func test_failure_when_the_neighbour_is_knocked_down() -> void:
	var r: RoadRunner = _otd(6, kw)
	var a: Unit = r.ally()
	assert_not_null(a, "the neighbour stands on their path")
	r.battle._deal_damage(null, a, a.hp + 9, -1, false, &"test")
	r.run(2)
	assert_eq(r.fail_reason, "ally")


func test_neighbour_walks_one_hex_per_bell() -> void:
	var r: RoadRunner = _otd(6, stoker)
	var start: Vector2i = r.ally().hex
	_bells(r, 1)
	r.run(2)
	assert_eq(HexCoord.distance_v(start, r.ally().hex), 1)


func test_clear_board_is_not_a_win_until_the_runner_says_so() -> void:
	var r: RoadRunner = _otd(1, kw)
	r.run(10)
	assert_false(r.battle.ended, "a scripted fight with no monsters keeps running")


func test_basic_uses_and_a_bag_reload_clear_lock_up_and_show_its_hint() -> void:
	var r: RoadRunner = _otd(2, kw)
	r.run(r.battle.rules.tick_rate * 2)
	var me: Unit = r.hero()
	var bag: Array[Face] = []
	for f: Face in me.hero.tray:
		if f.label() in ["ward_1", "force_1"] and bag.size() < 2:
			bag.append(f)
	assert_eq(bag.size(), 2, "the loaded bag roll is in the Tray")
	for f: Face in bag:
		r.battle.submit(BattleCommand.tap(r.battle.tick, me.id, f.uid))
		r.run(1)
	r.run(2)
	assert_true(r.hint_shown(), "the bag's reload shows its edge hint")
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS)


func test_overheat_on_three_clears_the_boiler_beat() -> void:
	var r: RoadRunner = RoadRunner.start(book.across_town(&"stoker"), 3, stoker, 1)
	_bells(r, 12)
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS, "standing still lets them bite until the Boiler boils over")


func test_edge_hint_shows_from_the_start_on_the_second_retry() -> void:
	assert_false(_otd(1, kw, 0).hint_shown())
	assert_false(_otd(1, kw, 1).hint_shown(), "first retry: still waits for its trigger")
	var r: RoadRunner = _otd(1, kw, 2)
	assert_true(r.hint_shown(), "second retry: shows from the start")
	assert_eq(r.hint_now(), "That cost a Ward. Step with Motion to skip it.")
	r.run(int(RoadRunner.HINT_SECONDS * r.battle.rules.tick_rate) + 1)
	assert_eq(r.hint_now(), "", "it stays 4 s")


func test_retry_deals_new_dice() -> void:
	var a: RoadRunner = RoadRunner.start(book.across_town(&"stoker"), 2, stoker, 5, 0)
	var b: RoadRunner = RoadRunner.start(book.across_town(&"stoker"), 2, stoker, 5, 1)
	assert_eq(a.battle.setup.hero_rng_seed, -1)
	assert_ne(b.battle.setup.hero_rng_seed, -1, "a retry rolls new dice")
	assert_eq(a.battle.monsters().size(), b.battle.monsters().size(), "same street, same monsters")


func test_gold_needs_its_own_goals() -> void:
	var r: RoadRunner = _otd(1, kw)
	var me: Unit = r.hero()
	r.battle._deal_damage(null, me, 1, -1, false, &"test")
	for h: Vector2i in [Vector2i(-2, 1), Vector2i(1, -1), Vector2i(2, 1)]:
		r.battle.relocate(me, h)
		r.run(1)
	assert_eq(r.outcome, RoadRunner.Outcome.SUCCESS)
	assert_false(r.gold, "HP lost: no Gold")
