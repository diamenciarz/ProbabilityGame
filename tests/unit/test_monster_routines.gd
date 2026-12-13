extends GutTest
## Each Night 1 routine's step sequence over several Bells (core rules 6.6,
## docs/rules/monsters.md). Timing comes from RulesData, not a fixed second count.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _pin(m: Unit, routine_id: StringName) -> void:
	var lists: Array[Array] = [m.enemy.routines]
	for phase: BossPhaseData in m.enemy.phases:
		lists.append(phase.routines)
	for list: Array in lists:
		for r: RoutineData in list:
			if r.id == routine_id:
				m.routine = r
				m.routine_step = 0
				return
	fail_test("no routine %s" % routine_id)


func _at(b: Battle, bell: int) -> void:
	BF.advance_to(b, bell * b.bell_ticks + 1)


func _keys(b: Battle) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_STARTED):
		if e.actor >= 0:
			out.append(e.key)
	return out


func _fight(radius: int = 5) -> Battle:
	return BF.make([BF.hero_class()], 1, BF.arena(radius))


func test_spawnling_gnaw_bites_twice_on_the_same_facing() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"spawnling_gnaw")
	_at(b, 0)
	var first: Intent = b.live_intents_of(m)[0]
	assert_eq(first.data.id, &"spawnling_bite")
	assert_eq(first.routine_step, 1)
	assert_eq(first.routine_steps, 2)
	assert_eq(u.hp, u.max_hp, "the bite is still a telegraph")
	var tell: BattleEvent = BF.last_of(b, T.ROUTINE_TELL)
	assert_eq(tell.key, &"spawnling_gnaw")
	assert_eq(tell.amount, b.rules.seconds_to_ticks(b.rules.routine_tell_seconds))
	_at(b, 1)
	assert_eq(u.hp, u.max_hp - 4)
	var second: Intent = b.live_intents_of(m)[0]
	assert_eq(second.data.id, &"spawnling_bite")
	assert_eq(second.facing, first.facing)
	assert_eq(second.routine_step, 2)
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 8)
	assert_eq(BF.last_of(b, T.ROUTINE_ENDED).detail, "finished")


func test_spawnling_pounce_leaps_after_the_windup() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"spawnling_pounce")
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	assert_eq(_keys(b), [&"spawnling_pounce_windup"] as Array[StringName])
	assert_eq(u.hp, u.max_hp)
	_at(b, 1)
	var leap: Intent = b.live_intents_of(m)[0]
	assert_eq(leap.data.id, &"spawnling_pounce")
	assert_true(leap.data.leap)
	assert_eq(u.hp, u.max_hp, "the pounce is telegraphed for a Bell")
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 5)
	assert_ne(m.hex, Vector2i(0, 0), "it lands on or beside the hero")
	assert_ne(m.hex, u.hex)


func test_brinebloat_nibble_then_the_same_bite() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("brinebloat"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"brinebloat_nibble")
	_at(b, 0)
	_at(b, 1)
	assert_eq(_keys(b), [&"brinebloat_bite", &"brinebloat_bite"] as Array[StringName])
	assert_eq(u.hp, u.max_hp - 2)
	assert_eq(b.live_intents_of(m)[0].facing, 0)


func test_brinebloat_belch_feeds_proving_then_pushes_the_ring() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("brinebloat"), Vector2i(0, 0))
	m.move = 0
	m.statuses[&"proving"].stacks = 4
	_pin(m, &"brinebloat_belch")
	_at(b, 0)
	assert_eq(_keys(b)[0], &"brinebloat_belch_windup")
	assert_eq(m.stacks(&"proving"), 6, "growth then the wind-up's extra stack, capped at 6")
	assert_eq(u.hp, u.max_hp)
	_at(b, 1)
	var belch: Intent = b.live_intents_of(m)[0]
	assert_eq(belch.data.id, &"brinebloat_belch")
	assert_eq(belch.marked_hexes.size(), 6)
	assert_true(belch.marked_hexes.has(u.hex))
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 2)
	assert_eq(u.hex, Vector2i(2, 0), "push 1 outward")


func test_citizen_old_habits_backhand_hits_behind() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("drowned_citizen"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"citizen_old_habits")
	var behind: Unit = b.spawn_monster(BF.enemy(20), Vector2i(-1, 0))
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"citizen_swing")
	_at(b, 1)
	assert_eq(u.hp, u.max_hp - 6)
	var back: Intent = b.live_intents_of(m)[0]
	assert_eq(back.data.id, &"citizen_backhand")
	assert_true(b.intent_hexes(back).has(behind.hex))
	_at(b, 2)
	assert_eq(behind.hp, 16)


func test_citizen_last_embrace_pulls_then_hits_the_same_hero() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("drowned_citizen"), Vector2i(0, 0))
	m.move = 0
	m.hp = 4
	_pin(m, &"citizen_last_embrace")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"citizen_clutch")
	assert_eq(b.live_intents_of(m)[0].data.pull, 2)
	_at(b, 1)
	assert_eq(u.hp, u.max_hp - 1)
	assert_eq(u.hex, Vector2i(1, 0), "pulled toward the citizen")
	assert_eq(b.live_intents_of(m)[0].data.id, &"citizen_embrace")
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 8)


func test_toll_taker_collect_thrusts_twice_on_the_same_facing() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("toll_taker"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"toll_taker_collect")
	b.board.place(u, Vector2i(3, 0))
	_at(b, 0)
	var first: Intent = b.live_intents_of(m)[0]
	assert_eq(first.data.id, &"toll_taker_line")
	_at(b, 1)
	var second: Intent = b.live_intents_of(m)[0]
	assert_eq(second.data.id, &"toll_taker_line")
	assert_eq(second.facing, first.facing)
	assert_eq(second.routine_step, 2)


func test_toll_taker_final_demand_exposes_then_thrusts() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("toll_taker"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"toll_taker_final_demand")
	b.board.place(u, Vector2i(3, 0))
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"toll_taker_coin")
	assert_eq(u.hp, u.max_hp)
	_at(b, 1)
	assert_true(u.has_status(&"exposed"))
	assert_eq(u.hp, u.max_hp - 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"toll_taker_line")


func test_toll_taker_lamp_sweep_is_rooted_after_the_windup() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("toll_taker"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"toll_taker_lamp_sweep")
	_at(b, 0)
	assert_eq(_keys(b)[0], &"toll_taker_lamp_windup")
	_at(b, 1)
	var lamp: Intent = b.live_intents_of(m)[0]
	assert_eq(lamp.data.id, &"toll_taker_lamp")
	assert_eq(m.hex, Vector2i(0, 0), "rooted")
	assert_eq(lamp.hexes(m.hex).size(), 3)
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 5)


func test_lamprey_lunge_then_thrash() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("lamprey"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"lamprey_lunge_thrash")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"lamprey_lunge")
	_at(b, 1)
	assert_eq(u.hp, u.max_hp - 6)
	var thrash: Intent = b.live_intents_of(m)[0]
	assert_eq(thrash.data.id, &"lamprey_thrash")
	assert_eq(thrash.marked_hexes.size(), 6)
	assert_eq(m.hex, Vector2i(0, 0))


func test_lamprey_leap_then_lunges_along_the_flight() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("lamprey"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"lamprey_leap")
	b.board.place(u, Vector2i(4, 0))
	_at(b, 0)
	assert_eq(_keys(b)[0], &"lamprey_leap_windup")
	assert_eq(u.hp, u.max_hp)
	_at(b, 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"lamprey_leap")
	assert_eq(u.hp, u.max_hp)
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 5)
	assert_ne(m.hex, Vector2i(0, 0))
	var lunge: Intent = b.live_intents_of(m)[0]
	assert_eq(lunge.data.id, &"lamprey_lunge")
	assert_eq(lunge.facing, m.routine_facing)


func test_lamprey_hurl_pulls_then_throws_the_same_hero() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("lamprey"), Vector2i(0, 0))
	m.move = 0
	m.hp = 6
	_pin(m, &"lamprey_hurl")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"lamprey_lash")
	_at(b, 1)
	assert_eq(u.hex, Vector2i(1, 0))
	assert_eq(b.live_intents_of(m)[0].data.id, &"lamprey_hurl")
	_at(b, 2)
	assert_eq(u.hp, u.max_hp - 5)
	assert_gt(HexCoord.distance_v(u.hex, m.hex), 1)


func test_choir_dirge_echo_reuses_the_hexes() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("choir_singer"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"choir_dirge_echo")
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	var dirge: Intent = b.live_intents_of(m)[0]
	assert_eq(dirge.data.id, &"choir_dirge")
	var hexes: Array[Vector2i] = dirge.marked_hexes.duplicate()
	_at(b, 1)
	var echo: Intent = b.live_intents_of(m)[0]
	assert_eq(echo.data.id, &"choir_echo")
	assert_eq(echo.marked_hexes, hexes)
	assert_eq(echo.damage, 3)


func test_choir_call_lures_then_covers_with_the_flower() -> void:
	var b: Battle = BF.make([BF.hero_class(), BF.hero_class()], 1, BF.arena(6))
	var first: Unit = b.heroes()[0]
	var second: Unit = b.heroes()[1]
	var m: Unit = b.spawn_monster(_enemy("choir_singer"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"choir_call")
	b.board.place(first, Vector2i(2, 0))
	b.board.place(second, Vector2i(2, 1))
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"choir_lure")
	_at(b, 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"choir_chorus")
	assert_eq(b.live_intents_of(m)[0].marked_hexes.size(), 7)


func test_choir_harmony_wards_an_ally_then_crescendos() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("choir_singer"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"choir_harmony")
	var ally: Unit = b.spawn_monster(BF.enemy(10), Vector2i(1, 0))
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	assert_eq(_keys(b)[0], &"choir_hum")
	assert_eq(ally.ward, 2)
	assert_eq(m.ward, 0, "the Singer is not warded")
	_at(b, 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"choir_crescendo")
	assert_eq(b.live_intents_of(m)[0].damage, 6)


func test_gloam_muffled_toll_hushes_the_centre_then_winds() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"gloam_muffled_toll")
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	var ring: Intent = b.live_intents_of(m)[0]
	assert_eq(ring.data.id, &"gloam_toll_ring")
	var centre: Vector2i = m.routine_centre
	_at(b, 1)
	var hush: Intent = b.live_intents_of(m)[0]
	assert_eq(hush.data.id, &"gloam_hush")
	assert_eq(hush.marked_hexes, [centre] as Array[Vector2i])
	_at(b, 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_winded")
	assert_eq(m.has_status(&"exposed"), true)


func test_gloam_undertoll_is_slow_then_backwash_then_swing() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	m.phase_index = 1
	_pin(m, &"gloam_undertoll")
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	var toll: Intent = b.live_intents_of(m)[0]
	assert_eq(toll.data.id, &"gloam_undertoll")
	assert_eq(toll.due_bell - toll.declared_bell, b.rules.slow_delay_bells)
	assert_eq(u.hp, u.max_hp)
	_at(b, 1)
	assert_eq(b.live_intents_of(m).size(), 1, "a Slow step blocks the next Bell")
	_at(b, 2)
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).key, &"gloam_backwash")
	assert_eq(b.live_intents_of(m)[0].marked_hexes.size(), 12)
	_at(b, 3)
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).key, &"gloam_clapper_swing")


func test_gloam_verdigris_swings_twice_then_winds() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	m.phase_index = 1
	_pin(m, &"gloam_verdigris_swing")
	b.board.place(u, Vector2i(1, 0))
	_at(b, 0)
	_at(b, 1)
	_at(b, 2)
	assert_eq(_keys(b), [&"gloam_clapper_swing", &"gloam_clapper_swing", &"gloam_winded"] as Array[StringName])


func test_gloam_last_peal_rings_hushes_snaps_and_ripostes() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	m.phase_index = 2
	_pin(m, &"gloam_last_peal")
	b.board.place(u, Vector2i(2, 0))
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_toll_ring_peal")
	_at(b, 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_hush_peal")
	_at(b, 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_clapper_snap")
	assert_null(m.riposte)
	BF.advance_to(b, b.bell_index * b.bell_ticks + b.half_ticks + 1)
	assert_null(m.riposte)
	_at(b, b.bell_index + 1)
	assert_not_null(m.riposte)
	assert_true(b.live_intents_of(m).is_empty())


func test_gloam_knell_is_the_drill_with_the_peal_ring() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	m.phase_index = 2
	_pin(m, &"gloam_knell")
	b.board.place(u, Vector2i(1, 0))
	_at(b, 0)
	_at(b, 1)
	_at(b, 2)
	assert_eq(_keys(b), [&"gloam_clapper_swing", &"gloam_backswing", &"gloam_toll_ring_peal"] as Array[StringName])


func test_gloam_phases_play_routines_in_order() -> void:
	var b: Battle = _fight()
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	b.board.place(b.heroes()[0], Vector2i(1, 0))
	_at(b, 0)
	assert_eq(m.routine.id, &"gloam_clapper_drill")
	_at(b, 3)
	assert_eq(m.routine.id, &"gloam_muffled_toll", "the drill's last step resolved and the next routine started")


func test_warning_follows_the_bell_length() -> void:
	var rules: RulesData = BF.rules()
	rules.bell_seconds = 5.0
	rules.half_bell_seconds = 2.5
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(4), rules)
	var m: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"spawnling_gnaw")
	b.board.place(b.heroes()[0], Vector2i(1, 0))
	_at(b, 0)
	var it: Intent = b.live_intents_of(m)[0]
	assert_eq(b.bell_ticks, b.rules.seconds_to_ticks(5.0))
	assert_eq(it.due_bell - it.declared_bell, b.rules.standard_delay_bells)
	var tell: BattleEvent = BF.last_of(b, T.ROUTINE_TELL)
	assert_eq(tell.amount, b.rules.seconds_to_ticks(b.rules.routine_tell_seconds))


func test_no_hero_in_reach_ripostes_only_when_a_routine_would_start() -> void:
	var b: Battle = _fight(6)
	var m: Unit = b.spawn_monster(_enemy("drowned_citizen"), Vector2i(0, 0))
	m.move = 0
	b.board.place(b.heroes()[0], Vector2i(5, 0))
	_at(b, 0)
	assert_not_null(m.riposte)
	assert_null(m.routine, "Riposte replaces the routine, it does not start one")
	assert_true(b.live_intents_of(m).is_empty())


func test_cancelling_the_live_step_breaks_the_routine() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"spawnling_gnaw")
	b.board.place(u, Vector2i(1, 0))
	_at(b, 0)
	assert_not_null(m.routine)
	var fx: EffectData = EffectData.new()
	fx.kind = EffectData.Kind.CANCEL_NEXT_INTENT
	EffectRegistry.apply(b, fx, u, m, null)
	assert_null(m.routine)
	assert_eq(BF.last_of(b, T.ROUTINE_ENDED).detail, "broken")
	assert_true(b.live_intents_of(m).is_empty())


func test_attention_cap_ends_a_routine_after_two_bells() -> void:
	var rules: RulesData = BF.rules()
	rules.attention_live = 1
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(4), rules)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(0, 0))
	var bite: IntentData = BF.intent([Vector2i(1, 0)], 3)
	var first: Unit = b.spawn_monster(BF.enemy(10, bite, 0), Vector2i(1, 0))
	var step_a: RoutineStepData = RoutineStepData.new()
	step_a.intent = bite
	var step_b: RoutineStepData = RoutineStepData.new()
	step_b.intent = bite
	step_b.rooted = true
	step_b.same_facing = true
	var routine: RoutineData = RoutineData.new()
	routine.id = &"capped"
	routine.display_name = "Capped"
	routine.weight = 1
	routine.steps = [step_a, step_b]
	var data: EnemyData = BF.enemy(10, bite, 0)
	data.routines = [routine]
	var m: Unit = b.spawn_monster(data, Vector2i(-1, 0))
	_at(b, 0)
	assert_false(b.live_intents_of(first).is_empty())
	assert_true(b.live_intents_of(m).is_empty(), "the hero already has a live intent")
	assert_not_null(m.routine)
	_at(b, 1)
	assert_null(m.routine)
	assert_eq(BF.last_of(b, T.ROUTINE_ENDED).detail, "waited")


func test_a_far_hero_selects_gnaw_and_an_adjacent_one_does_too() -> void:
	var far: Battle = _fight(6)
	far.board.place(far.heroes()[0], Vector2i(6, 0))
	var spawn: Unit = far.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	_at(far, 0)
	assert_eq(spawn.routine.id, &"spawnling_gnaw", "Pounce needs a hero within 3")
	var near: Battle = _fight()
	near.board.place(near.heroes()[0], Vector2i(1, 0))
	var biter: Unit = near.spawn_monster(_enemy("spawnling"), Vector2i(0, 0))
	_at(near, 0)
	assert_eq(biter.routine.id, &"spawnling_gnaw", "a hero already adjacent is Gnaw, not Pounce")


func test_bot_policy_still_decides_against_a_routine() -> void:
	var b: Battle = _fight()
	var m: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(1, 0))
	_pin(m, &"spawnling_gnaw")
	_at(b, 0)
	var cmds: Array[BattleCommand] = BotPolicy.new(b.rules).decide(b)
	assert_false(cmds.is_empty())


func _pair(data: IntentData) -> RoutineData:
	var first: RoutineStepData = RoutineStepData.new()
	first.intent = data
	var second: RoutineStepData = RoutineStepData.new()
	second.intent = data
	var routine: RoutineData = RoutineData.new()
	routine.id = &"test_routine"
	routine.display_name = "Test"
	routine.weight = 1
	var steps: Array[RoutineStepData] = [first, second]
	routine.steps = steps
	return routine


func test_a_quarter_hp_routine_closes_to_melee() -> void:
	var line: IntentData = BF.intent([Vector2i(1, 0), Vector2i(2, 0)], 1)
	var wounded: Battle = _fight()
	wounded.board.place(wounded.heroes()[0], Vector2i(2, 0))
	var low: EnemyData = BF.enemy(8, line, 1)
	var routines: Array[RoutineData] = [_pair(line)]
	low.routines = routines
	var m: Unit = wounded.spawn_monster(low, Vector2i(0, 0))
	m.hp = 2
	_at(wounded, 0)
	assert_eq(HexCoord.distance_v(m.hex, wounded.heroes()[0].hex), 1, "25% HP closes even though the line already hits")
	var healthy: Battle = _fight()
	healthy.board.place(healthy.heroes()[0], Vector2i(2, 0))
	var high: EnemyData = BF.enemy(8, line, 1)
	high.routines = routines
	var standing: Unit = healthy.spawn_monster(high, Vector2i(0, 0))
	standing.hp = 3
	_at(healthy, 0)
	assert_eq(standing.hex, Vector2i(0, 0), "above 25% HP it keeps the longer hit")


func test_a_quarter_hp_monster_without_a_routine_closes_to_melee() -> void:
	var line: IntentData = BF.intent([Vector2i(1, 0), Vector2i(2, 0)], 1)
	var b: Battle = _fight()
	b.board.place(b.heroes()[0], Vector2i(2, 0))
	var m: Unit = b.spawn_monster(BF.enemy(8, line, 1), Vector2i(0, 0))
	m.hp = 2
	_at(b, 0)
	assert_eq(HexCoord.distance_v(m.hex, b.heroes()[0].hex), 1)
	var held: Battle = _fight()
	held.board.place(held.heroes()[0], Vector2i(2, 0))
	var far: Unit = held.spawn_monster(BF.enemy(8, line, 1), Vector2i(0, 0))
	far.hp = 3
	_at(held, 0)
	assert_eq(far.hex, Vector2i(0, 0))


func test_a_routine_does_not_retreat_on_two_bells_in_a_row() -> void:
	var poke: IntentData = BF.intent([Vector2i(2, 0)], 1)
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var data: EnemyData = BF.enemy(20, poke, 2)
	var routines: Array[RoutineData] = [_pair(poke)]
	data.routines = routines
	var m: Unit = b.spawn_monster(data, Vector2i(0, 0))
	var before: int = HexCoord.distance_v(m.hex, u.hex)
	_at(b, 0)
	var after: int = HexCoord.distance_v(m.hex, u.hex)
	assert_gt(after, before, "the first step may step away to land a long hit")
	assert_true(m.retreated_last_step)
	b.board.place(u, Vector2i(0, 0))
	var again: int = HexCoord.distance_v(m.hex, u.hex)
	_at(b, 1)
	assert_lte(HexCoord.distance_v(m.hex, u.hex), again, "the next step does not step away")


func test_every_enemy_resource_has_a_routine() -> void:
	var files: PackedStringArray = ResourceLoader.list_directory("res://data/enemies")
	var seen: int = 0
	for file_name: String in files:
		if not file_name.ends_with(".tres"):
			continue
		var enemy: EnemyData = load("res://data/enemies/%s" % file_name) as EnemyData
		assert_not_null(enemy, file_name)
		var count: int = enemy.routines.size()
		for phase: BossPhaseData in enemy.phases:
			count += phase.routines.size()
		assert_gt(count, 0, "%s has a routine" % enemy.id)
		seen += 1
	assert_eq(seen, 9, "every enemy file")


func test_dredger_dredge_rakes_then_undertows() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("dredger"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"dredger_dredge")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"dredger_rake")
	_at(b, 1)
	var toll: Intent = b.live_intents_of(m)[0]
	assert_eq(toll.data.id, &"dredger_undertow")
	assert_eq(toll.due_bell - toll.declared_bell, b.rules.slow_delay_bells)
	assert_false(toll.dread(), "a heavy Slow attack, not Dread (core rules 6.4)")


func test_dredger_backwash_reuses_the_undertow_centre() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("dredger"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"dredger_backwash")
	_at(b, 0)
	var toll: Intent = b.live_intents_of(m)[0]
	assert_eq(toll.data.id, &"dredger_undertow")
	_at(b, 2)
	var wash: Intent = b.live_intents_of(m)[0]
	assert_eq(wash.data.id, &"dredger_backwash")
	assert_eq(wash.marked_hexes.size(), 12)
	assert_eq(wash.push, 1)


func test_dredger_dump_is_rooted_on_the_same_facing() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("dredger"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"dredger_dump")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"dredger_scoop")
	var facing: int = b.live_intents_of(m)[0].facing
	_at(b, 1)
	var dump: Intent = b.live_intents_of(m)[0]
	assert_eq(dump.data.id, &"dredger_dump")
	assert_eq(dump.facing, facing)
	assert_eq(dump.push, 2)
	assert_eq(m.hex, Vector2i(0, 0))


func test_backwash_needs_a_hero_free_of_dread() -> void:
	var en: EnemyData = (_enemy("dredger").duplicate(true)) as EnemyData
	en.routines[0].weight = 0
	en.routines[2].weight = 0
	var open: Battle = _fight()
	var hero: Unit = open.heroes()[0]
	open.board.place(hero, Vector2i(2, 0))
	var free: Unit = open.spawn_monster(en, Vector2i(0, 0))
	free.move = 0
	_at(open, 0)
	assert_eq(free.routine.id, &"dredger_backwash")
	var closed: Battle = _fight()
	var marked: Unit = closed.heroes()[0]
	closed.board.place(marked, Vector2i(2, 0))
	var dread: IntentData = BF.intent([Vector2i.ZERO], 0, IntentData.Speed.SLOW, IntentData.Anchor.MARKED)
	dread.dread = true
	var dummy: Unit = closed.spawn_monster(BF.enemy(5), Vector2i(4, 0))
	dummy.move = 0
	closed._declare(dummy, dread, 0, [marked.hex] as Array[Vector2i], false)
	var held: Unit = closed.spawn_monster(en, Vector2i(0, 0))
	held.move = 0
	_at(closed, 0)
	assert_eq(held.routine.id, &"dredger_dredge", "Dread on the only hero in range falls back to Dredge the Bed")


func test_abbess_vespers_hushes_tolls_then_winds() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("bell_jar_abbess"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"abbess_vespers")
	_at(b, 0)
	var hush: Intent = b.live_intents_of(m)[0]
	assert_eq(hush.data.id, &"abbess_hush")
	assert_eq(hush.hexes(m.hex).size(), 6)
	assert_eq(m.hex, Vector2i(0, 0))
	_at(b, 1)
	var toll: Intent = b.live_intents_of(m)[0]
	assert_eq(toll.data.id, &"abbess_toll")
	assert_eq(toll.due_bell - toll.declared_bell, b.rules.slow_delay_bells)
	_at(b, 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_toll")
	_at(b, 3)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_winded")
	assert_true(m.has_status(&"exposed"))


func test_abbess_compline_snaps_then_ripostes() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("bell_jar_abbess"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"abbess_compline")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_windup")
	_at(b, 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_snap")
	assert_null(m.riposte)
	BF.advance_to(b, b.bell_index * b.bell_ticks + b.half_ticks + 1)
	assert_null(m.riposte)
	_at(b, b.bell_index + 1)
	assert_not_null(m.riposte)
	assert_true(b.live_intents_of(m).is_empty())


func test_abbess_procession_leaps_snaps_and_ripostes() -> void:
	var b: Battle = _fight()
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(_enemy("bell_jar_abbess"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"abbess_procession")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_windup")
	_at(b, 1)
	var glide: Intent = b.live_intents_of(m)[0]
	assert_eq(glide.data.id, &"abbess_glide")
	assert_true(glide.data.leap)
	assert_eq(glide.damage, 4)
	_at(b, 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"abbess_snap")
	BF.advance_to(b, b.bell_index * b.bell_ticks + b.half_ticks + 1)
	_at(b, b.bell_index + 1)
	assert_not_null(m.riposte)


func test_gloam_toll_big_hit_warns_for_seventy_percent() -> void:
	var b: Battle = _fight(6)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var m: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"gloam_clapper_drill")
	_at(b, 0)
	assert_eq(b.live_intents_of(m)[0].due_tick, -1, "a Clapper Swing that is not a toll keeps a full warning")
	var toll: Battle = _fight(6)
	var hero: Unit = toll.heroes()[0]
	toll.board.place(hero, Vector2i(2, 0))
	var bell: Unit = toll.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	bell.move = 0
	_pin(bell, &"gloam_muffled_toll")
	_at(toll, 1)
	var hush: Intent = toll.live_intents_of(bell)[0]
	assert_eq(hush.data.id, &"gloam_hush")
	var full: int = toll.bell_ticks * toll.rules.standard_delay_bells
	var short: int = (full * toll.rules.gloam_toll_warning_percent) / 100
	assert_eq(hush.due_tick - hush.declared_tick, short)
	assert_eq(toll.rules.gloam_toll_warning_percent, 70)
	toll.board.place(hero, hush.marked_hexes[0])
	var hp: int = hero.hp
	BF.advance_to(toll, hush.due_tick)
	assert_eq(hero.hp, hp, "the Hush has not landed yet")
	BF.advance_to(toll, hush.due_tick + 1)
	assert_lt(hero.hp, hp, "the Hush lands before the next Bell")
	assert_lt(toll.tick, hush.declared_tick + toll.bell_ticks)
	var slow: Battle = _fight(6)
	var victim: Unit = slow.heroes()[0]
	slow.board.place(victim, Vector2i(2, 0))
	var boss: Unit = slow.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	boss.move = 0
	boss.phase_index = 1
	_pin(boss, &"gloam_undertoll")
	_at(slow, 0)
	var undertoll: Intent = slow.live_intents_of(boss)[0]
	var slow_full: int = slow.bell_ticks * slow.rules.slow_delay_bells
	assert_eq(undertoll.due_tick - undertoll.declared_tick, (slow_full * slow.rules.gloam_toll_warning_percent) / 100)
	assert_eq(undertoll.due_bell - undertoll.declared_bell, slow.rules.slow_delay_bells, "the Bell schedule is unchanged")
	var knell: Battle = _fight()
	var knell_hero: Unit = knell.heroes()[0]
	knell.board.place(knell_hero, Vector2i(1, 0))
	var knell_boss: Unit = knell.spawn_monster(_enemy("old_gloam"), Vector2i(0, 0))
	knell_boss.move = 0
	knell_boss.phase_index = 2
	_pin(knell_boss, &"gloam_knell")
	_at(knell, 0)
	var swing: Intent = knell.live_intents_of(knell_boss)[0]
	assert_eq(swing.due_tick - swing.declared_tick, (knell.bell_ticks * knell.rules.gloam_toll_warning_percent) / 100)
	_at(knell, 1)
	assert_eq(knell.live_intents_of(knell_boss)[0].due_tick, -1, "the Backswing is not a toll big hit")
	_at(knell, 2)
	var ring: Intent = knell.live_intents_of(knell_boss)[0]
	assert_eq(ring.data.id, &"gloam_toll_ring_peal")
	assert_eq(ring.due_tick - ring.declared_tick, (knell.bell_ticks * knell.rules.gloam_toll_warning_percent) / 100)
