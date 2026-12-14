extends GutTest
## StateReplica: the host's Battle copied to a client tick by tick, through the
## same Variant encoding the wire uses. The client never steps.

const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch", &"lamplighter"]


func test_client_matches_the_host_every_tick_without_stepping() -> void:
	var host: Battle = NetFightSetup.build(CLASSES, 42)
	var client: Battle = NetFightSetup.build(CLASSES, 42)
	var out: StateReplica = StateReplica.host(host)
	var into: StateReplica = StateReplica.client(client)
	var bot: BotPolicy = BotPolicy.new(host.rules, "batch")
	var heroes_before: Array[Unit] = client.heroes()
	var hand_before: CardHand = heroes_before[1].hero.hand
	var mismatches: int = 0
	for n: int in 600:
		for c: BattleCommand in bot.decide(host):
			host.submit(c)
		host.step()
		into.apply(bytes_to_var(var_to_bytes(out.delta())) as Array)
		if n % 50 == 49 and BattleStateHash.of(client) != BattleStateHash.of(host):
			mismatches += 1
		if host.ended:
			break
	assert_eq(mismatches, 0, "the client's state hash is the host's at every check")
	assert_eq(BattleStateHash.of(client), BattleStateHash.of(host))
	assert_eq(client.tick, host.tick)
	assert_eq(client.events.size(), host.events.size(), "the event log arrives in full")
	assert_same(client.heroes()[0], heroes_before[0], "a client keeps the unit objects its views hold")
	assert_same(client.heroes()[1].hero.hand, hand_before)


func test_unchanged_tick_sends_little_and_new_monsters_arrive() -> void:
	var host: Battle = NetFightSetup.build(CLASSES, 7)
	var client: Battle = NetFightSetup.build(CLASSES, 7)
	var out: StateReplica = StateReplica.host(host)
	var into: StateReplica = StateReplica.client(client)
	host.step()
	var first: Array = out.delta()
	into.apply(first)
	var second: Array = out.delta()
	assert_eq(second.size(), 0, "nothing changed, nothing is sent")
	assert_gt(first.size(), 10, "the first delta carries the whole graph")
	var free: Vector2i = Vector2i.ZERO
	for h: Vector2i in host.board.hexes():
		if host.board.unit_at(h) == null and not host.board.is_water(h) and not host.board.is_solid(h):
			free = h
			break
	var spawned: Unit = host.spawn_monster(load("res://data/enemies/spawnling.tres") as EnemyData, free)
	into.apply(out.delta())
	assert_not_null(client.unit(spawned.id), "a monster the host spawned exists on the client")
	assert_eq(client.unit(spawned.id).hp, spawned.hp)
	assert_eq(BattleStateHash.of(client), BattleStateHash.of(host))


func test_inner_classes_and_natives_have_keys() -> void:
	var spawn: Battle.Spawn = Battle.Spawn.new()
	var key: String = StateReplica.script_key(spawn)
	assert_eq(key, "res://core/battle/battle.gd::Spawn")
	assert_true(StateReplica.instantiate(key) is Battle.Spawn)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	assert_eq(StateReplica.script_key(rng), "native:RandomNumberGenerator")
	assert_eq(StateReplica.prop_names(rng), [&"seed", &"state"] as Array[StringName])
