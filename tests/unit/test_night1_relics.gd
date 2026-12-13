extends GutTest
## Night 1 relics (docs/campaign/first-night.md section 3.6). Each effect fires
## for the hero who holds it.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _relic(id: StringName) -> RelicData:
	var pool := load("res://data/campaign/night1_rewards.tres") as RewardPoolData
	return pool.relic(id)


func _hold(classes: Array[ClassData], id: StringName, hero: int = 0) -> Battle:
	var s: BattleSetup = BF.setup(classes)
	s.heroes[hero].relics.append(_relic(id))
	return Battle.new(s)


func _count(h: HeroState, label: String) -> int:
	var n := 0
	for f: Face in h.tray:
		if f.label() == label:
			n += 1
	return n


func test_salt_pouch_puts_a_ward_face_in_the_tray_on_an_answer() -> void:
	var relic := _relic(&"salt_pouch")
	assert_eq(relic.amount, 1)
	var card := BF.strike(&"kill", 50, 4.0, 2)
	var plain: Battle = BF.make([BF.hero_class([card])])
	var held: Battle = _hold([BF.hero_class([card])], &"salt_pouch")
	for b: Battle in [plain, held]:
		var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
		b.spawn_monster(BF.enemy(99), Vector2i(-1, 4))
		BF.advance_to(b, 10)
		BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"kill", m.id))
		assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1)
	assert_eq(_count(plain.heroes()[0].hero, "ward_1"), 0)
	assert_eq(_count(held.heroes()[0].hero, "ward_1"), relic.amount)
	var session := FightSession.create(BF.hero_class(), 1, 0, [], null, null, [relic])
	assert_eq(session.battle.heroes()[0].hero.relics[0].id, &"salt_pouch")


func test_toll_coin_raises_turnabout_faces_to_force_three() -> void:
	var relic := _relic(&"toll_coin")
	assert_eq(relic.amount, 3)
	var line: IntentData = BF.intent([Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], 4)
	var plain: Battle = _turnabout(BF.make([BF.hero_class()]), line)
	var held: Battle = _turnabout(_hold([BF.hero_class()], &"toll_coin"), line)
	assert_eq(held.rules.turnabout_max_per_bell, 2)
	assert_eq(BF.events_of(plain, BattleEvent.Type.TURNABOUT).size(), 2)
	assert_eq(BF.events_of(plain, BattleEvent.Type.TURNABOUT)[0].amount, plain.rules.turnabout_force)
	assert_eq(_count(plain.heroes()[0].hero, "force_2"), 2, "one force x2 face per Turnabout")
	assert_eq(BF.events_of(held, BattleEvent.Type.TURNABOUT).size(), 2)
	assert_eq(BF.last_of(held, BattleEvent.Type.TURNABOUT).amount, relic.amount)
	assert_eq(_count(held.heroes()[0].hero, "force_3"), 2, "Toll Coin: force x3 faces")


func _turnabout(b: Battle, line: IntentData) -> Battle:
	b.spawn_monster(BF.enemy(30, line), Vector2i(3, 0))
	var near: Unit = b.spawn_monster(BF.enemy(10), Vector2i(1, 0))
	var far: Unit = b.spawn_monster(BF.enemy(10), Vector2i(2, 0))
	BF.advance_to(b, 121)
	assert_lt(near.hp, near.max_hp, "the near monster was hit")
	assert_lt(far.hp, far.max_hp, "the far monster was hit")
	return b


func test_chipped_teacup_lands_the_first_blank_as_force_two() -> void:
	var relic := _relic(&"chipped_teacup")
	assert_eq(relic.amount, 1)
	var dice := BF.dice_group([BF.die(["blank"]), BF.die(["force_1"])], 5.0)
	var b: Battle = _hold([BF.hero_class([], [], 0, dice)], &"chipped_teacup")
	b.spawn_monster(BF.enemy(50), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_eq(_count(u.hero, "force_2"), 1, "the first Blank lands as force x2")
	assert_eq(_count(u.hero, "force_1"), 1)
	assert_true(u.hero.group(&"class_dice").waiting.is_empty())
	BF.advance_to(b, 151)
	assert_eq(_count(u.hero, "force_2"), 1, "only the first Blank is spared")
	assert_eq(u.hero.group(&"class_dice").waiting.size(), 1, "the next Blank waits on its die")
	var bad := BF.dice_group([BF.die(["force_1"])], 5.0)
	var luck: Battle = _hold([BF.hero_class([], [], 0, bad)], &"chipped_teacup")
	luck.spawn_monster(BF.enemy(50), Vector2i(3, 0))
	var lu: Unit = luck.heroes()[0]
	lu.hero.last_face_blank = true
	lu.hero.tray.clear()
	lu.hero.group(&"class_dice").remaining = 0
	BF.roll(luck, lu, &"class_dice")
	assert_eq(_count(lu.hero, "force_2"), 1, "a Bad Luck Blank is spared too")


func test_lock_wedge_adds_one_damage_to_both_units_in_a_bump() -> void:
	var relic := _relic(&"lock_wedge")
	assert_eq(relic.amount, 1)
	var push := BF.effect(EffectData.Kind.PUSH, 1)
	var card := BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [push])
	var plain: Battle = _bump(BF.make([BF.hero_class([card])]))
	var held: Battle = _bump(_hold([BF.hero_class([card])], &"lock_wedge"))
	# The second monster aims through the shoved hex, so the push is 2.
	# A push stopped on the first hex bumps for the whole push. Lock Wedge adds its 1.
	var bumped: int = plain.rules.bump_damage_per_hex * (push.amount + plain.rules.answer_main_bonus)
	assert_eq(plain.units[1].hp, 30 - bumped)
	assert_eq(plain.units[2].hp, 30 - bumped)
	assert_eq(held.units[1].hp, 30 - bumped - relic.amount)
	assert_eq(held.units[2].hp, 30 - bumped - relic.amount)


func _bump(b: Battle) -> Battle:
	b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"shove", b.units[1].id))
	return b


func test_mess_tin_raises_the_duet_the_holder_completes() -> void:
	var relic := _relic(&"mess_tin")
	assert_eq(relic.amount, 3)
	var done: Battle = _duet(1)
	var duet: BattleEvent = BF.last_of(done, BattleEvent.Type.DUET)
	assert_eq(duet.actor, done.heroes()[1].id)
	assert_eq(duet.amount, relic.amount)
	assert_eq(done.units[2].hp, 40 - 2 - (2 + relic.amount))
	var first: Battle = _duet(0)
	assert_eq(BF.last_of(first, BattleEvent.Type.DUET).amount, first.rules.duet_bonus)
	assert_eq(first.rules.duet_bonus, 2)


func _duet(holder: int) -> Battle:
	var strike := BF.strike(&"jab", 2, 3.0, 6)
	var s: BattleSetup = BF.setup([BF.hero_class([strike]), BF.hero_class([strike])])
	s.heroes[holder].relics.append(_relic(&"mess_tin"))
	var b := Battle.new(s)
	b.spawn_monster(BF.enemy(40), Vector2i(1, 0))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"jab", b.units[2].id))
	BF.act(b, BattleCommand.play(0, b.heroes()[1].id, &"jab", b.units[2].id))
	return b
