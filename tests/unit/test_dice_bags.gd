extends GutTest
## Dice bags: reload after the last face, independent clocks, size multipliers,
## the extra-bag card penalty, the 6.0 budget and sink damage.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func test_a_bag_reloads_only_after_every_face_is_spent() -> void:
	var built: Array = _bag_fight(2, ["1", "2"])
	var b: Battle = built[0]
	var u: Unit = built[1]
	var g: GroupState = u.hero.group(&"satchel")
	BF.act(b, BattleCommand.roll(0, u.id, &"satchel"))
	assert_true(g.holding, "the roll is held until the faces leave")
	assert_eq(g.remaining, 0, "the clock has not started")
	assert_false(g.is_ready())
	assert_eq(_cooldown_starts(b, &"satchel"), 0)
	_spend_one(b, u, &"satchel")
	assert_true(g.holding)
	assert_eq(g.pending_faces, 1)
	assert_eq(_cooldown_starts(b, &"satchel"), 0, "one face left still holds the bag")
	_spend_one(b, u, &"satchel")
	assert_false(g.holding)
	assert_eq(g.pending_faces, 0)
	assert_false(g.is_ready())
	assert_eq(g.remaining, _reload_ticks(b, 2) * GroupState.SCALE)
	assert_eq(_cooldown_starts(b, &"satchel"), 1)


func test_bags_reload_independently() -> void:
	var d: DiceData = BF.die(["ward"])
	var c: ClassData = BF.hero_class()
	c.satchel_dice = BF.dice_group([d], 9.0)
	var second: DiceGroupData = BF.dice_group([d], 9.0)
	second.id = &"second"
	c.extra_bags = [second]
	var b: Battle = BF.make([c])
	b.spawn_monster(BF.enemy(40), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	assert_eq(u.hero.bag_ids().size(), 2)
	assert_eq(u.hero.bag_ids()[1], &"bag_2")
	BF.act(b, BattleCommand.roll(0, u.id, &"satchel"))
	_spend_group(b, u, &"satchel")
	var first: GroupState = u.hero.group(&"satchel")
	var other: GroupState = u.hero.group(&"bag_2")
	assert_false(first.is_ready())
	assert_gt(first.remaining, 0)
	assert_true(other.is_ready(), "the other bag did not start cooling")
	BF.act(b, BattleCommand.roll(0, u.id, &"bag_2"))
	assert_true(other.holding)
	assert_eq(other.remaining, 0)
	assert_gt(first.remaining, 0, "spending nothing on the second bag leaves the first clock alone")


func test_reload_multipliers_follow_the_bag_size() -> void:
	var rules: RulesData = BF.rules()
	assert_almost_eq(rules.bag_reload_seconds, 4.0, 0.001)
	assert_almost_eq(rules.bag_reload_multipliers[0], 1.0, 0.001)
	assert_almost_eq(rules.bag_reload_multipliers[1], 0.93, 0.001)
	assert_almost_eq(rules.bag_reload_multipliers[2], 0.85, 0.001)
	assert_almost_eq(BagPrice.reload_seconds(rules, 1), 4.0, 0.001)
	assert_almost_eq(BagPrice.reload_seconds(rules, 2), 3.72, 0.001)
	assert_almost_eq(BagPrice.reload_seconds(rules, 3), 3.4, 0.001)
	for n: int in [1, 2, 3]:
		var built: Array = _bag_fight(n, ["ward"])
		var b: Battle = built[0]
		var u: Unit = built[1]
		BF.act(b, BattleCommand.roll(0, u.id, &"satchel"))
		_spend_group(b, u, &"satchel")
		assert_eq(u.hero.group(&"satchel").remaining, _reload_ticks(b, n) * GroupState.SCALE, "size %d" % n)


func test_each_extra_bag_adds_ten_percent_to_card_cooldowns() -> void:
	var rules: RulesData = BF.rules()
	assert_eq(rules.extra_bag_cooldown_percent, 10)
	assert_eq(rules.card_cooldown_percent(1, 100), 100)
	assert_eq(rules.card_cooldown_percent(2, 100), 110)
	assert_eq(rules.card_cooldown_percent(3, 100), 120)
	var card: CardData = BF.card(&"bag_ward", CardData.Group.ARTS, 4.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.WARD, 1)])
	for bags: int in [1, 2, 3]:
		var c: ClassData = BF.hero_class([card])
		var d: DiceData = BF.die(["ward"])
		c.satchel_dice = BF.dice_group([d], 4.0)
		var extras: Array[DiceGroupData] = []
		for i: int in bags - 1:
			extras.append(BF.dice_group([BF.die(["ward"])], 4.0))
		c.extra_bags = extras
		var b: Battle = BF.make([c])
		b.spawn_monster(BF.enemy(40), Vector2i(3, 0))
		var u: Unit = b.heroes()[0]
		assert_eq(u.hero.bag_count(), bags)
		BF.act(b, BattleCommand.play(0, u.id, &"bag_ward"))
		var ticks: int = roundi(4.0 * float(b.rules.tick_rate) * float(b.rules.card_cooldown_percent(bags, 100)) / 100.0)
		assert_eq(u.hero.hand.clocks[0].remaining, ticks * GroupState.SCALE, "%d bags" % bags)
		if bags == 3:
			BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(1, 0)))
			var step_ticks: int = b.rules.seconds_to_ticks(b.rules.step_cooldown_seconds)
			assert_eq(u.hero.group(&"move").remaining, step_ticks * GroupState.SCALE, "the Move ignores the bag penalty")


func test_a_bag_over_budget_is_refused() -> void:
	var rules: RulesData = BF.rules()
	var none: Array[StringName] = []
	assert_almost_eq(rules.bag_budget, 6.0, 0.001)
	assert_almost_eq(BagPrice.face_price(rules, "6"), 6.7, 0.001)
	assert_almost_eq(BagPrice.face_price(rules, "star"), 7.8, 0.001)
	assert_almost_eq(rules.doubles_reset_price, 4.0, 0.001)
	var d6: DiceData = BF.die(["1", "2", "3", "4", "5", "6"])
	var three: Array[DiceData] = [d6, d6, d6]
	var per_die: float = BagPrice.mean_price(rules, d6) + BagPrice.doubles_value(rules, three, none) / 3.0
	assert_almost_eq(per_die, 4.83, 0.02, "exact doubles, not the 7.2 estimate")
	assert_gt(absf(per_die - 4.78), 0.03)
	assert_false(BagPrice.legal(rules, three, none), "three plain dice share one 6.0 budget")
	var special: DiceData = BF.die(["4", "5", "6"])
	special.face_weights = PackedInt32Array([1, 3, 3])
	assert_true(BagPrice.legal(rules, [special], none))
	assert_almost_eq(BagPrice.price(rules, [special], none), 41.9 / 7.0, 0.02)
	var sixes: DiceData = BF.die(["6"])
	assert_false(BagPrice.legal(rules, [sixes], none), "a 1-die bag still has to fit in 6.0")
	var cls: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var deck: RunDeck = RunDeck.from_class(cls, rules)
	assert_true(BagPrice.legal(rules, deck.satchel.dice, deck.satchel.attunements), "the starter satchel fits")
	assert_eq(deck.validate().size(), 0)
	var heavy: DiceGroupData = BF.dice_group([sixes], 4.0)
	assert_false(deck.add_bag(heavy))
	assert_eq(deck.bag_list().size(), 1)
	var kept: DiceData = deck.satchel.dice[0]
	assert_false(deck.swap_satchel_die(0, sixes))
	assert_eq(deck.satchel.dice[0], kept, "a refused swap leaves the bag")
	var light: DiceGroupData = BF.dice_group([BF.die(["motion"])], 4.0)
	assert_true(deck.add_bag(light))
	assert_eq(deck.bag_list().size(), 2)


func test_a_sink_pays_base_plus_half_the_face_values() -> void:
	var rules: RulesData = BF.rules()
	assert_almost_eq(rules.sink_base, 3.0, 0.001)
	assert_almost_eq(rules.sink_per_face_value, 0.5, 0.001)
	assert_eq(rules.sink_pay(10), 8)
	assert_eq(rules.sink_pay(5), 6, "3 + 2.5 rounds away from zero")
	var sockets: Array[SocketData] = [_pips_socket(), _pips_socket()]
	var card: CardData = BF.card(&"sink", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(EffectData.Kind.DAMAGE, 1)], sockets)
	card.sink = true
	var b: Battle = BF.make([BF.hero_class([card])])
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	b.give_face(u, Face.Kind.PIPS, 4)
	b.give_face(u, Face.Kind.PIPS, 6)
	BF.act(b, BattleCommand.play(0, u.id, &"sink", m.id))
	assert_eq(m.hp, 22, "3 + 0.5 × (4 + 6)")
	var one: CardData = BF.card(&"sink5", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(EffectData.Kind.DAMAGE, 9)], [_pips_socket()])
	one.sink = true
	var b2: Battle = BF.make([BF.hero_class([one])])
	b2.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b2.give_face(b2.heroes()[0], Face.Kind.PIPS, 5)
	BF.act(b2, BattleCommand.play(0, b2.heroes()[0].id, &"sink5", b2.monsters()[0].id))
	assert_eq(b2.monsters()[0].hp, 24, "the listed 9 is replaced by round(3 + 2.5)")


func test_jackpot_skips_a_bag_once_per_bell() -> void:
	var six: DiceData = BF.die(["6"])
	var c: ClassData = BF.hero_class()
	c.class_dice = BF.dice_group([six, six, six], 5.0)
	c.satchel_dice = BF.dice_group([six, six, six], 4.0)
	var b: Battle = BF.make([c])
	b.spawn_monster(BF.enemy(80), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	var klass: GroupState = u.hero.group(&"class_dice")
	assert_true(klass.is_ready(), "a class group still resets on the roll")
	assert_eq(klass.remaining, 0)
	assert_eq(u.hero.tray.size(), 5, "three sixes and two stars, and the group is already ready")
	u.hero.tray.clear()
	var g: GroupState = u.hero.group(&"satchel")
	_roll_and_empty(b, u, &"satchel")
	assert_eq(_jackpots(b, &"satchel"), 1)
	assert_true(g.is_ready(), "the first Jackpot of the Bell skips the reload")
	assert_eq(g.remaining, 0)
	assert_eq(g.jackpot_bell, b.bell_index)
	_roll_and_empty(b, u, &"satchel")
	assert_eq(_jackpots(b, &"satchel"), 2)
	assert_false(g.is_ready(), "a second Jackpot in the same Bell pays the reload")
	assert_gt(g.remaining, 0)
	BF.advance_to(b, 200)
	assert_true(g.is_ready())
	assert_ne(b.bell_index, g.jackpot_bell)
	_roll_and_empty(b, u, &"satchel")
	assert_true(g.is_ready(), "the next Bell can skip once more")
	assert_eq(g.jackpot_bell, b.bell_index)


func _bag_fight(count: int, faces: Array[String]) -> Array:
	var dice: Array[DiceData] = []
	for i: int in count:
		dice.append(BF.die(faces))
	var c: ClassData = BF.hero_class()
	c.satchel_dice = BF.dice_group(dice, 9.0)
	var b: Battle = BF.make([c])
	return [b, b.heroes()[0]]


func _reload_ticks(b: Battle, count: int) -> int:
	return b.rules.seconds_to_ticks(BagPrice.reload_seconds(b.rules, count))


func _spend_one(b: Battle, u: Unit, group: StringName) -> void:
	for f: Face in u.hero.tray:
		if f.source_group == group:
			b._dice._spend_face(u, f)
			return


func _spend_group(b: Battle, u: Unit, group: StringName) -> void:
	var faces: Array[Face] = u.hero.tray.duplicate()
	for f: Face in faces:
		if f.source_group == group:
			b._dice._spend_face(u, f)


func _roll_and_empty(b: Battle, u: Unit, group: StringName) -> void:
	BF.act(b, BattleCommand.roll(0, u.id, group))
	_spend_group(b, u, group)


func _cooldown_starts(b: Battle, group: StringName) -> int:
	var n: int = 0
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_STARTED):
		if ev.key == group:
			n += 1
	return n


func _jackpots(b: Battle, group: StringName) -> int:
	var n: int = 0
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.JACKPOT):
		if ev.key == group:
			n += 1
	return n


func _pips_socket() -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.PIPS
	s.required = true
	return s
