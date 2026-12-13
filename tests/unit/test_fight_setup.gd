extends GutTest
## Fight setup wire: class list, seed, and hero ids in peer order.


func test_pack_round_trip() -> void:
	var roster := LobbyState.new()
	roster.add_player(1, "Ada")
	roster.set_class(1, &"stoker")
	roster.add_player(8, "Bo")
	roster.set_class(8, &"lamplighter")
	var setup: FightSetup = FightSetup.from_roster(roster, 4242)
	assert_eq(setup.peer_ids, [1, 8])
	assert_eq(setup.class_ids[0], &"stoker")
	assert_eq(setup.class_ids[1], &"lamplighter")
	var back: FightSetup = FightSetup.unpack(setup.pack())
	assert_not_null(back)
	assert_eq(back.rng_seed, 4242)
	assert_eq(back.peer_ids, setup.peer_ids)
	assert_eq(back.class_ids, setup.class_ids)
	assert_eq(back.hero_id_for(1), 1)
	assert_eq(back.hero_id_for(8), 2)
	assert_eq(back.hero_id_for(3), -1)
	assert_eq(back.hero_bindings()[1], 1)
	assert_eq(back.hero_bindings()[8], 2)


func test_unpack_rejects_a_bad_wire() -> void:
	assert_null(FightSetup.unpack({"v": 2, "seed": 1, "peers": [1], "classes": ["stoker"]}))
	assert_null(FightSetup.unpack({"v": 1, "seed": 1, "peers": [], "classes": []}))
	assert_null(FightSetup.unpack({"v": 1, "seed": 1, "peers": [1, 1], "classes": ["stoker", "stoker"]}))
	assert_null(FightSetup.unpack({"v": 1, "seed": 1, "peers": [0], "classes": ["stoker"]}))
	assert_null(FightSetup.unpack({"v": 1, "seed": 1, "peers": [1], "classes": ["stoker", "extra"]}))
	assert_null(FightSetup.unpack({}))


func test_hero_ids_match_the_battle() -> void:
	var first: ClassData = BattleFixture.hero_class([BattleFixture.strike()], [], 1)
	var second: ClassData = BattleFixture.hero_class([BattleFixture.strike(&"jab")], [], 1)
	var battle: Battle = BattleFixture.make([first, second], 7)
	var setup := FightSetup.new()
	setup.rng_seed = 7
	setup.peer_ids = [1, 44]
	setup.class_ids = [&"stoker", &"lamplighter"]
	assert_eq(setup.hero_id_for(1), battle.heroes()[0].id)
	assert_eq(setup.hero_id_for(44), battle.heroes()[1].id)
	assert_eq(battle.heroes()[0].id, 1)
	assert_eq(battle.heroes()[1].id, 2)
