extends GutTest
## Dice bags: reload after the last face, independent clocks, size multipliers,
## the extra-bag card penalty, the 6.0 budget and sink damage.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func test_a_bag_reloads_only_after_every_face_is_spent() -> void:
	var built: Array = _bag_fight(2, ["force_1"])
	var b: Battle = built[0]
	var u: Unit = built[1]
	var g: GroupState = u.hero.group(&"satchel")
	BF.roll(b, b.unit(u.id), &"satchel")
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
	var d: DiceData = BF.die(["ward_1"])
	var c: ClassData = BF.hero_class()
	c.satchel_dice = BF.dice_group([d], 9.0)
	var second: DiceGroupData = BF.dice_group([d], 9.0)
	second.id = &"second"
	c.extra_bags = [second]
	var b: Battle = BF.make([c], 1, null, BF.auto_rules())
	b.spawn_monster(BF.enemy(40), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	assert_eq(u.hero.bag_ids().size(), 2)
	assert_eq(u.hero.bag_ids()[1], &"bag_2")
	BF.roll(b, b.unit(u.id), &"satchel")
	_spend_group(b, u, &"satchel")
	var first: GroupState = u.hero.group(&"satchel")
	var other: GroupState = u.hero.group(&"bag_2")
	assert_false(first.is_ready())
	assert_gt(first.remaining, 0)
	assert_true(other.holding, "the other bag rolled by itself and holds its face")
	assert_eq(other.remaining, 0, "it has not started its reload")
	var before: int = first.remaining
	b.step()
	assert_true(other.holding)
	assert_lt(first.remaining, before, "the first clock runs on its own")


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
		var built: Array = _bag_fight(n, ["ward_1"])
		var b: Battle = built[0]
		var u: Unit = built[1]
		BF.roll(b, b.unit(u.id), &"satchel")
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
		var d: DiceData = BF.die(["ward_1"])
		c.satchel_dice = BF.dice_group([d], 4.0)
		var extras: Array[DiceGroupData] = []
		for i: int in bags - 1:
			extras.append(BF.dice_group([BF.die(["ward_1"])], 4.0))
		c.extra_bags = extras
		var b: Battle = BF.make([c], 1, null, BF.auto_rules())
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
	assert_almost_eq(rules.bag_budget, 6.0, 0.001)
	assert_almost_eq(BagPrice.face_price(rules, {"force": 2}), 4.8, 0.001)
	assert_almost_eq(BagPrice.face_price(rules, {"force": 1, "hook": 1}), 4.4, 0.001)
	var plain: DiceData = load("res://data/dice/plain.tres") as DiceData
	assert_almost_eq(BagPrice.die_price(rules, plain, 1), 4.0, 0.005, "the baseline")
	assert_almost_eq(BagPrice.die_price(rules, plain, 2), 4.73, 0.005, "welding adds its value in a bag of 2")
	assert_true(BagPrice.legal(rules, [plain]))
	assert_false(BagPrice.legal(rules, [plain, plain]), "two plain dice share one 6.0 budget")
	var big: DiceData = BF.die(["force_3", "force_3", "blank", "blank", "blank", "blank"])
	assert_almost_eq(BagPrice.price(rules, [big]), 5.68, 0.005)
	assert_true(BagPrice.legal(rules, [big]), "a 1-die special fits")
	assert_false(BagPrice.legal(rules, [big, BF.die(["ward_1", "ward_1", "ward_1", "ward_1", "ward_1", "ward_1"])]), "but not with a second die")
	var heavy: DiceData = BF.die(["force_3", "force_3", "force_3", "blank", "blank", "blank"])
	assert_false(BagPrice.legal(rules, [heavy]), "a 1-die bag still has to fit in 6.0")
	assert_false(BagPrice.legal(rules, [BF.die(["force_1"])]), "a die needs six faces")
	var cog: DiceData = load("res://data/dice/cog.tres") as DiceData
	assert_true(BagPrice.legal(rules, [cog, cog, cog]), "three Cogs fit")
	var cls: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var deck: RunDeck = RunDeck.from_class(cls, rules)
	assert_true(BagPrice.legal(rules, deck.satchel.dice), "the starter satchel fits")
	assert_eq(deck.validate().size(), 0)
	var too_heavy: DiceGroupData = BF.dice_group([heavy], 4.0)
	assert_false(deck.add_bag(too_heavy))
	assert_eq(deck.bag_list().size(), 1)
	var kept: DiceData = deck.satchel.dice[0]
	assert_false(deck.swap_satchel_die(0, heavy))
	assert_eq(deck.satchel.dice[0], kept, "a refused swap leaves the bag")
	var light: DiceGroupData = BF.dice_group([cog], 4.0)
	assert_true(deck.add_bag(light))
	assert_eq(deck.bag_list().size(), 2)


func test_a_sink_pays_base_plus_one_per_force() -> void:
	var rules: RulesData = BF.rules()
	assert_almost_eq(rules.sink_base, 3.0, 0.001)
	assert_almost_eq(rules.sink_per_force, 1.0, 0.001)
	assert_eq(rules.sink_pay(4), 7)
	var sockets: Array[SocketData] = [_any_socket(), _any_socket()]
	var card: CardData = BF.card(&"sink", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(EffectData.Kind.DAMAGE, 1)], sockets)
	card.sink = true
	var b: Battle = BF.make([BF.hero_class([card])])
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	BF.face(b, u, "force_3")
	BF.face(b, u, "force_1+hook_1")
	BF.act(b, BattleCommand.play(0, u.id, &"sink", m.id))
	assert_eq(m.hp, 30 - 7, "3 + 1 per Force (3 + 1)")
	var one: CardData = BF.card(&"sink1", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(EffectData.Kind.DAMAGE, 9)], [_any_socket()])
	one.sink = true
	var b2: Battle = BF.make([BF.hero_class([one])])
	b2.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.face(b2, b2.heroes()[0], "ward_1")
	BF.act(b2, BattleCommand.play(0, b2.heroes()[0].id, &"sink1", b2.monsters()[0].id))
	assert_eq(b2.monsters()[0].hp, 27, "the listed 9 is replaced by 3 + 0 Force")


func test_jackpot_skips_a_bag_once_per_bell() -> void:
	var two: DiceData = BF.die(["force_2"])
	var c: ClassData = BF.hero_class()
	c.class_dice = BF.dice_group([two, two, two], 5.0)
	c.satchel_dice = BF.dice_group([two, two, two], 4.0)
	var b: Battle = BF.make([c], 1, null, BF.auto_rules())
	b.spawn_monster(BF.enemy(80), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.roll(b, b.unit(u.id), &"class_dice")
	var klass: GroupState = u.hero.group(&"class_dice")
	assert_eq(_jackpots(b, &"class_dice"), 1)
	assert_eq(u.hero.tray.filter(func(f: Face) -> bool: return f.source_group == &"class_dice").size(), 1, "three force x2 faces weld into one")
	assert_true(klass.holding, "the class group holds its face like a bag")
	_spend_group(b, u, &"class_dice")
	assert_true(klass.is_ready(), "the class group's Jackpot skips its cooldown too")
	var c2: ClassData = BF.hero_class()
	c2.satchel_dice = BF.dice_group([two, two, two], 4.0)
	var b2: Battle = BF.make([c2], 1, null, BF.auto_rules())
	b2.spawn_monster(BF.enemy(80), Vector2i(3, 0))
	var u2: Unit = b2.heroes()[0]
	var g: GroupState = u2.hero.group(&"satchel")
	b2.step()
	assert_eq(_jackpots(b2, &"satchel"), 1, "the bag rolled by itself")
	_spend_group(b2, u2, &"satchel")
	assert_true(g.is_ready(), "the first Jackpot of the Bell skips the reload")
	assert_eq(g.remaining, 0)
	# Tick 0 rolled before the first Bell rang; the next roll is in Bell 0.
	b2.step()
	assert_eq(_jackpots(b2, &"satchel"), 2)
	_spend_group(b2, u2, &"satchel")
	assert_true(g.is_ready(), "a new Bell skips once more")
	assert_eq(g.jackpot_bell, b2.bell_index)
	b2.step()
	assert_eq(_jackpots(b2, &"satchel"), 3)
	_spend_group(b2, u2, &"satchel")
	assert_false(g.is_ready(), "a second Jackpot in the same Bell pays the reload")
	assert_gt(g.remaining, 0)


func _bag_fight(count: int, faces: Array[String]) -> Array:
	var dice: Array[DiceData] = []
	for i: int in count:
		dice.append(BF.die(faces))
	var c: ClassData = BF.hero_class()
	c.satchel_dice = BF.dice_group(dice, 9.0)
	var b: Battle = BF.make([c], 1, null, BF.auto_rules())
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
	BF.roll(b, u, group)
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


func _any_socket() -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.ANY
	s.required = true
	return s
