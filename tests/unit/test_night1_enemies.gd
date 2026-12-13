extends GutTest
## Night 1 enemies: Brinebloat, Toll-Taker, and Old Gloam's three phases
## (docs/campaign/first-night.md sections 3.4 and 3.5).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const RING: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func _shove() -> CardData:
	return BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 1)])


func _bloat() -> EnemyData:
	return load("res://data/enemies/brinebloat.tres") as EnemyData


func _toll() -> EnemyData:
	return load("res://data/enemies/toll_taker.tres") as EnemyData


func _gloam() -> EnemyData:
	return load("res://data/enemies/old_gloam.tres") as EnemyData


## Play this routine's step 1 on the next Bell, instead of rolling.
func _pin(m: Unit, routine_id: StringName) -> void:
	for r: RoutineData in m.enemy.routines:
		if r.id == routine_id:
			m.routine = r
			m.routine_step = 0
			return


func _keys(b: Battle, type: BattleEvent.Type) -> Array[StringName]:
	var out: Array[StringName] = []
	for e: BattleEvent in BF.events_of(b, type):
		out.append(e.key)
	return out


func _count_key(b: Battle, type: BattleEvent.Type, key: StringName) -> int:
	var n: int = 0
	for e: BattleEvent in BF.events_of(b, type):
		if e.key == key:
			n += 1
	return n


# --- Data ---------------------------------------------------------------------

func test_brinebloat_and_toll_taker_match_the_night_1_table() -> void:
	var bloat: EnemyData = _bloat()
	assert_eq(bloat.max_hp, 6)
	assert_eq(bloat.threat, 1)
	assert_eq(bloat.move, 1)
	assert_true(bloat.canal_born)
	assert_eq(bloat.guards.size(), 0)
	assert_eq(bloat.intent.id, &"brinebloat_bite")
	assert_eq(bloat.intent.anchor, IntentData.Anchor.AIMED)
	assert_eq(bloat.intent.offsets, [Vector2i(1, 0)] as Array[Vector2i])
	assert_eq(bloat.intent.damage, 2)
	assert_eq(bloat.start_statuses.size(), 1)
	assert_eq(bloat.start_statuses[0].id, &"proving")
	assert_eq(bloat.start_status_stacks[0], 2)
	var toll: EnemyData = _toll()
	assert_eq(toll.max_hp, 8)
	assert_eq(toll.threat, 2)
	assert_eq(toll.move, 1)
	assert_false(toll.canal_born)
	assert_eq(toll.guards.size(), 0)
	assert_eq(toll.intent.id, &"toll_taker_line")
	assert_eq(toll.intent.offsets.size(), 4)
	assert_eq(toll.intent.damage, 4)
	assert_eq(toll.intent.push, 1)


func test_old_gloam_phases_match_the_design() -> void:
	var g: EnemyData = _gloam()
	assert_true(g.boss)
	assert_true(g.elite)
	assert_true(g.canal_born)
	assert_true(g.canal_bound)
	assert_eq(g.max_hp, 90)
	assert_eq(g.move, 1)
	assert_eq(g.phases.size(), 3)
	var p1: BossPhaseData = g.phases[0]
	assert_eq(p1.id, &"muffled")
	assert_eq(p1.hp_below_percent, 100)
	assert_eq(p1.intent.id, &"gloam_clapper_swing")
	assert_eq(p1.intent.offsets.size(), 3)
	assert_eq(p1.intent.damage, 5)
	assert_eq(p1.intent.push, 2)
	assert_eq(p1.alternate_intent.id, &"gloam_toll_ring")
	assert_eq(p1.alternate_intent.anchor, IntentData.Anchor.MARKED)
	assert_eq(p1.alternate_intent.offsets, RING)
	assert_eq(p1.alternate_intent.marked_range, 4)
	assert_eq(p1.alternate_intent.damage, 4)
	assert_false(p1.alternate_intent.offsets.has(Vector2i.ZERO), "the ring's centre is safe")
	assert_null(p1.snap_intent)
	assert_eq(p1.guards.size(), 0)
	assert_eq(p1.adds.enemies[0].id, &"spawnling")
	assert_eq(p1.adds.threat_percent, 40)
	assert_eq(p1.adds.every_bells, 3)
	assert_eq(p1.adds.first_bell, 3)
	assert_eq(p1.adds.batch, 2)
	var p2: BossPhaseData = g.phases[1]
	assert_eq(p2.hp_below_percent, 65)
	assert_eq(p2.intent.id, &"gloam_undertoll")
	assert_eq(p2.intent.speed, IntentData.Speed.SLOW)
	assert_true(p2.intent.target_highest_hp)
	assert_true(p2.intent.centre_on_hero)
	assert_eq(p2.intent.offsets, FLOWER)
	assert_eq(p2.intent.marked_range, 4)
	assert_eq(p2.intent.damage, 9)
	assert_eq(p2.opening_intent, p2.intent)
	assert_eq(p2.alternate_intent.id, &"gloam_clapper_swing")
	assert_eq(p2.guards[0].shell, 6)
	assert_eq(p2.adds.threat_percent, 60)
	assert_eq(p2.adds.surface_bells, 4)
	assert_eq(p2.adds.enemies[0].id, &"toll_taker")
	assert_eq(p2.adds.enemies[1].id, &"brinebloat")
	var p3: BossPhaseData = g.phases[2]
	assert_eq(p3.hp_below_percent, 30)
	assert_eq(p3.intent.id, &"gloam_toll_ring_peal")
	assert_eq(p3.intent.damage, 5)
	assert_eq(p3.intent.offsets, RING)
	assert_eq(p3.opening_intent, p3.intent)
	assert_eq(p3.snap_intent.id, &"gloam_clapper_snap")
	assert_eq(p3.snap_intent.speed, IntentData.Speed.SNAP)
	assert_eq(p3.snap_intent.damage, 6)
	assert_eq(p3.guards[0].when, GuardData.When.AFTER_SNAP)
	assert_true(p3.seal_wellsprings)
	assert_null(p3.adds)
	var enc: EncounterData = load("res://data/encounters/old_gloam.tres") as EncounterData
	assert_eq(enc.boss, g)
	assert_eq(enc.add_threat_percent, 50)


func test_sunken_steps_basin_is_beside_a_street() -> void:
	var arena: ArenaData = load("res://data/arenas/sunken_steps.tres") as ArenaData
	var board: Board = Board.new(arena)
	for h: Vector2i in arena.canal:
		var beside: bool = false
		for d: int in 6:
			var n: Vector2i = h + HexCoord.DIRECTIONS[d]
			if board.cell(n) == Board.Cell.STREET:
				beside = true
		assert_true(beside, "%s is beside a street step" % h)
	assert_true(board.is_water(arena.monster_spawns[0]), "the boss spawns in the basin")


# --- Brinebloat ---------------------------------------------------------------

func test_brinebloat_spawns_with_proving_and_bites() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_bloat(), Vector2i(1, 0))
	assert_eq(m.stacks(&"proving"), 2, "before the first Bell")
	BF.advance_to(b, 1)
	assert_eq(m.stacks(&"proving"), 3, "Proving grows at the Bell")
	var started: BattleEvent = BF.events_of(b, T.TELEGRAPH_STARTED)[0]
	assert_eq(started.key, &"brinebloat_bite")
	assert_eq(started.amount, 2)
	assert_eq(started.hexes.size(), 1)
	assert_true(started.hexes.has(b.heroes()[0].hex))


func test_brinebloat_burst_uses_its_stacks_and_caps_at_six() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_bloat(), Vector2i(2, 0))
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	b._deal_damage(b.heroes()[0], m, 6, b.heroes()[0].id, false, &"test")
	assert_false(m.alive)
	assert_eq(near.hp, 28, "burst for the 2 stacks it spawned with")
	assert_eq(BF.last_of(b, T.BURST).amount, 2)
	var grown: Battle = BF.make([BF.hero_class()])
	var bloated: Unit = grown.spawn_monster(_bloat(), Vector2i(1, 0))
	BF.advance_to(grown, 3 * grown.bell_ticks + 1)
	assert_eq(bloated.stacks(&"proving"), 6)


func test_brinebloat_burst_hits_a_monster_beside_it() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_bloat(), Vector2i(2, 0))
	m.move = 0
	var other: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 1))
	BF.advance_to(b, 1)
	var stacks: int = m.stacks(&"proving")
	b._deal_damage(null, m, m.hp, -1, false, &"test")
	assert_eq(other.hp, 20 - stacks, "the burst hits monsters too")


# --- Toll-Taker ---------------------------------------------------------------

func test_toll_taker_line_hits_heroes_and_monsters_and_pushes() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	var m: Unit = b.spawn_monster(_toll(), Vector2i(0, 0))
	m.move = 0
	_pin(m, &"toll_taker_collect")
	var other: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 0), 0), Vector2i(2, 0))
	BF.advance_to(b, 1)
	var started: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_STARTED):
		if e.key == &"toll_taker_line":
			started = e
	assert_eq(started.key, &"toll_taker_line")
	assert_eq(started.hexes.size(), 4)
	assert_true(started.hexes.has(u.hex))
	assert_true(started.hexes.has(other.hex))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp - 4)
	assert_eq(other.hp, 16, "the line hits the monster for full damage")
	assert_eq(other.hex, Vector2i(3, 0), "push 1")
	assert_eq(u.hex, Vector2i(5, 0))
	assert_not_null(BF.last_of(b, T.TURNABOUT))


func test_toll_taker_skids_on_butter_and_reaims() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()])], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-2, 0))
	var m: Unit = b.spawn_monster(_toll(), Vector2i(0, 0))
	_pin(m, &"toll_taker_collect")
	var wall: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	var it: Intent = b.live_intents_of(m)[0]
	assert_eq(it.facing, 3, "aimed west along the line")
	b.lay_butter(u, [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i])
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(m.hex, Vector2i(3, 0))
	assert_eq(it.facing, 0, "the line turns with the skid")
	assert_true(b.intent_hexes(it).has(wall.hex))
	assert_not_null(BF.last_of(b, T.SKIDDED))


# --- Old Gloam ----------------------------------------------------------------

func test_old_gloam_hp_scales_like_an_elite() -> void:
	var one: Battle = BF.make([BF.hero_class()])
	var solo: Unit = one.spawn_monster(_gloam(), Vector2i(2, 0))
	assert_eq(solo.max_hp, 90)
	var party: Array[ClassData] = []
	for i: int in 4:
		party.append(BF.hero_class())
	var four: Battle = BF.make(party)
	var boss: Unit = four.spawn_monster(_gloam(), Vector2i(2, 0))
	assert_eq(boss.max_hp, 225)


func test_old_gloam_opens_on_clapper_drill() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(0, 0))
	m.move = 0
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	BF.advance_to(b, 1)
	var swing: BattleEvent = BF.events_of(b, T.TELEGRAPH_STARTED)[0]
	assert_eq(swing.key, &"gloam_clapper_swing")
	assert_eq(swing.amount, 5)
	assert_eq(swing.hexes.size(), 3)
	assert_true(swing.hexes.has(u.hex))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp - 5)
	assert_eq(u.hex, Vector2i(3, 0), "push 2")
	var back: BattleEvent = BF.events_of(b, T.TELEGRAPH_STARTED)[1]
	assert_eq(back.key, &"gloam_backswing", "step 2 is the backswing, rooted on the same facing")
	assert_eq(back.amount, 4)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	var ring: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	assert_eq(ring.key, &"gloam_toll_ring")
	assert_eq(ring.amount, 4)
	assert_eq(ring.hexes.size(), 6)
	var centre: Vector2i = Vector2i.ZERO
	for h: Vector2i in ring.hexes:
		centre += h
	centre = centre / 6
	assert_false(ring.hexes.has(centre), "the centre hex is not hit")


func test_undertoll_centres_on_the_hero_with_the_most_hp() -> void:
	for strongest: int in [0, 1]:
		var b: Battle = BF.make([BF.hero_class(), BF.hero_class()], 1, BF.arena(6))
		var m: Unit = b.spawn_monster(_gloam(), Vector2i(2, 0))
		var heroes: Array[Unit] = b.heroes()
		b.board.place(heroes[0], Vector2i(-2, 0))
		b.board.place(heroes[1], Vector2i(-2, 3))
		heroes[strongest].hp = heroes[strongest].max_hp
		heroes[1 - strongest].hp = 3
		BF.advance_to(b, 1)
		b._deal_damage(heroes[0], m, m.hp - m.max_hp * 64 / 100, heroes[0].id, false, &"test")
		assert_eq(m.phase_index, 1)
		var opened: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
		assert_eq(opened.key, &"gloam_undertoll")
		assert_true(opened.hexes.has(heroes[strongest].hex), "Undertoll centres on the hero with the most HP")
		assert_false(opened.hexes.has(heroes[1 - strongest].hex), "and not on the other hero")


func test_phase_breaks_keep_damage_and_play_in_order() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_eq(m.phase_index, 0)
	b._deal_damage(u, m, 31, u.id, false, &"test")
	assert_eq(m.hp, 59, "59 of 90 is still phase 1")
	assert_eq(m.phase_index, 0)
	assert_eq(BF.events_of(b, T.PHASE_CHANGED).size(), 0)
	b._deal_damage(u, m, 1, u.id, false, &"test")
	assert_eq(m.hp, 58, "damage past the notch is kept")
	assert_eq(m.phase_index, 1)
	assert_eq(m.shell, 6, "Barnacle 6 at the break")
	var changed: BattleEvent = BF.last_of(b, T.PHASE_CHANGED)
	assert_eq(changed.key, &"cracked")
	var opened: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	assert_eq(opened.key, &"gloam_undertoll")
	assert_eq(opened.hexes.size(), 7)
	assert_true(opened.hexes.has(u.hex), "Undertoll centres on the hero")
	var opened_it: Intent = b.live_intents_of(m)[0]
	assert_eq(opened_it.due_bell, b.bell_index + b.rules.slow_delay_bells + 1, "a break between Bells is not pulled onto an earlier Bell")
	var bell_span: int = b.next_bell_tick + (opened_it.due_bell - b.bell_index - 1) * b.bell_ticks - opened_it.declared_tick
	assert_eq(opened_it.due_tick, opened_it.declared_tick + (bell_span * b.rules.gloam_toll_warning_percent) / 100, "the Undertoll big hit warns for 70% of that span")
	b._deal_damage(u, m, m.hp - 20, u.id, false, &"test")
	assert_eq(m.hp, 20)
	assert_eq(m.phase_index, 2)
	assert_eq(m.shell, 0, "phase 3 replaces the shell with Riposte")
	assert_true(b.wellsprings_sealed)
	var phases: Array[StringName] = _keys(b, T.PHASE_CHANGED)
	assert_eq(phases, [&"cracked", &"last_peal"] as Array[StringName])
	assert_eq(BF.last_of(b, T.PHASE_CHANGED).detail, "gloam_toll_ring_peal,sealed")
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).key, &"gloam_toll_ring_peal")
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).amount, 5)
	assert_eq(_count_key(b, T.TELEGRAPH_CANCELLED, &"phase") >= 1, true)


func test_one_hit_crossing_both_notches_plays_both_breaks() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 3)])])
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	b._deal_damage(u, m, 70, u.id, false, &"test")
	assert_eq(m.hp, 20)
	assert_eq(_keys(b, T.PHASE_CHANGED), [&"cracked", &"last_peal"] as Array[StringName])
	assert_eq(m.shell, 0)
	assert_true(b.wellsprings_sealed)
	assert_true(_keys(b, T.TELEGRAPH_STARTED).has(&"gloam_undertoll"), "phase 2 still declares before phase 3 cancels it")
	assert_eq(b.live_intents_of(m).size(), 1)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_toll_ring_peal")


func test_a_killing_blow_does_not_open_a_phase() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(2, 0))
	BF.advance_to(b, 1)
	b._deal_damage(b.heroes()[0], m, m.hp, b.heroes()[0].id, false, &"test")
	assert_false(m.alive)
	assert_eq(BF.events_of(b, T.PHASE_CHANGED).size(), 0)
	assert_eq(b.monsters_killed, 1)


func test_undertoll_opens_on_the_highest_hp_hero() -> void:
	var b: Battle = BF.make([BF.hero_class(), BF.hero_class()], 1, BF.arena(5))
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(0, 0))
	m.move = 0
	var low: Unit = b.heroes()[0]
	var high: Unit = b.heroes()[1]
	b.board.place(low, Vector2i(-4, 0))
	b.board.place(high, Vector2i(2, 0))
	low.hp = 8
	high.hp = 18
	BF.advance_to(b, 1)
	b._deal_damage(high, m, m.hp - 50, high.id, false, &"test")
	assert_eq(m.phase_index, 1)
	var opened: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	assert_eq(opened.key, &"gloam_undertoll")
	assert_true(opened.hexes.has(high.hex))
	assert_false(opened.hexes.has(low.hex))


func test_phase_2_barnacle_reflects_and_breaks() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	b._deal_damage(u, m, 40, u.id, false, &"test")
	assert_eq(m.shell, 6)
	assert_eq(m.hp, 50)
	b._deal_damage(u, m, 3, u.id, true, &"jab")
	assert_eq(m.hp, 50, "the shell absorbs a hit under 4")
	assert_eq(m.shell, 3)
	assert_eq(u.hp, u.max_hp - 1, "a fully absorbed hit reflects 1")
	b._deal_damage(u, m, 4, u.id, true, &"jab")
	assert_eq(m.shell, 0, "4 damage breaks the shell")
	assert_eq(m.hp, 46, "and the hit goes through")
	assert_eq(m.phase_index, 1)


func test_phase_3_snap_then_riposte() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(4))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(0, 0))
	var m: Unit = b.spawn_monster(_gloam(), Vector2i(1, 0))
	m.move = 0
	BF.advance_to(b, 1)
	b._deal_damage(u, m, m.hp - 20, u.id, false, &"test")
	assert_eq(m.phase_index, 2)
	assert_eq(b.live_intents_of(m)[0].data.id, &"gloam_toll_ring_peal")
	var ring_due: int = b.live_intents_of(m)[0].due_bell
	BF.advance_to(b, ring_due * b.bell_ticks + 1)
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).key, &"gloam_hush_peal")
	var hush_due: int = b.live_intents_of(m)[0].due_bell
	BF.advance_to(b, hush_due * b.bell_ticks + 1)
	assert_eq(BF.last_of(b, T.TELEGRAPH_STARTED).key, &"gloam_clapper_snap")
	assert_null(m.riposte, "Snap resolves on the half-Bell; Riposte is not up yet")
	var snap_tick: int = b.bell_index * b.bell_ticks + b.half_ticks
	BF.advance_to(b, snap_tick + 1)
	assert_null(m.riposte, "the Riposte step is the next Bell")
	BF.advance_to(b, (b.bell_index + 1) * b.bell_ticks + 1)
	assert_not_null(m.riposte, "Riposte at the Bell after the Snap")
	assert_true(b.live_intents_of(m).is_empty())


func test_every_add_flees_when_old_gloam_dies() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(4))
	var boss: Unit = b.spawn_monster(_gloam(), Vector2i(0, 0))
	var spawn: Unit = b.spawn_monster(load("res://data/enemies/spawnling.tres") as EnemyData, Vector2i(2, 0))
	var bloat: Unit = b.spawn_monster(_bloat(), Vector2i(0, 2))
	var toll: Unit = b.spawn_monster(_toll(), Vector2i(-2, 0))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(0, 1))
	var lamb: Unit = b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(3, 0))
	var hp: int = u.hp
	b._deal_damage(u, boss, boss.hp, u.id, false, &"test")
	assert_false(boss.alive)
	assert_false(spawn.alive)
	assert_false(bloat.alive)
	assert_false(toll.alive, "Toll-Takers flee with the other adds")
	assert_true(lamb.alive, "a hero's summon is not an add")
	assert_eq(b.monsters_killed, 1, "fled adds are not kills")
	assert_eq(b.monsters_fled, 3)
	assert_eq(_count_key(b, T.FLED, &"spawnling"), 1)
	assert_eq(_count_key(b, T.FLED, &"brinebloat"), 1)
	assert_eq(_count_key(b, T.FLED, &"toll_taker"), 1)
	assert_eq(u.hp, hp, "a fleeing Bloat does not burst")
	assert_null(BF.last_of(b, T.BURST))
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 200)])
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var fight: Battle = Battle.new(s)
	BF.advance_to(fight, 1)
	assert_true(fight.pending_spawns().size() > 0, "phase 1 adds are still queued")
	var gloam: Unit = _boss_of(fight)
	fight._deal_damage(fight.heroes()[0], gloam, gloam.hp, fight.heroes()[0].id, false, &"test")
	assert_eq(fight.pending_spawns().size(), 0, "queued adds do not arrive")
	assert_eq(fight.monsters().size(), 0)
	fight.step()
	assert_eq(fight.outcome, "win", "the room clears when every add has fled")


func test_canal_bound_push_stops_at_the_edge_and_deals_no_bump() -> void:
	var a: ArenaData = BF.arena()
	a.canal = [Vector2i(0, 0), Vector2i(1, 0)]
	var push1: CardData = BF.card(&"push1", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 1)])
	var push3: CardData = BF.card(&"push3", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 3)])
	var b: Battle = BF.make([BF.hero_class([push1, push3])], 1, a)
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(-1, 0))
	var bystander: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var bound: EnemyData = BF.enemy(30)
	bound.canal_born = true
	bound.canal_bound = true
	var edge: Unit = b.spawn_monster(bound, Vector2i(1, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, hero.id, &"push1", edge.id))
	assert_eq(edge.hex, Vector2i(1, 0), "the push stops on the last canal hex")
	assert_eq(edge.hp, 30, "an edge stop deals no Bump")
	assert_eq(bystander.hp, 30, "a unit past the tether is not hit")
	assert_eq(BF.events_of(b, T.BUMPED).size(), 0)
	var along: Battle = BF.make([BF.hero_class([push3])], 1, a)
	var hero2: Unit = along.heroes()[0]
	along.board.place(hero2, Vector2i(-1, 0))
	var deep: EnemyData = BF.enemy(30)
	deep.canal_born = true
	deep.canal_bound = true
	var swimmer: Unit = along.spawn_monster(deep, Vector2i(0, 0))
	BF.advance_to(along, 1)
	BF.act(along, BattleCommand.play(0, hero2.id, &"push3", swimmer.id))
	assert_eq(swimmer.hex, Vector2i(1, 0), "it still slides along the canal")
	assert_eq(swimmer.hp, 30, "the unused hexes of the push deal no Bump")
	assert_eq(BF.events_of(along, T.BUMPED).size(), 0)
	var loose: Battle = BF.make([BF.hero_class([push1])], 1, a)
	var hero3: Unit = loose.heroes()[0]
	loose.board.place(hero3, Vector2i(-1, 0))
	var bloat: Unit = loose.spawn_monster(_bloat(), Vector2i(1, 0))
	bloat.move = 0
	var before: int = bloat.hp
	BF.advance_to(loose, 1)
	BF.act(loose, BattleCommand.play(0, hero3.id, &"push1", bloat.id))
	assert_eq(bloat.hex, Vector2i(2, 0), "a Canal-born unit that is not canal-bound can leave the water")
	assert_eq(bloat.hp, before, "leaving the canal is not a Bump")


func test_canal_bound_pull_and_knockback_stay_in_the_water() -> void:
	var a: ArenaData = BF.arena()
	a.canal = [Vector2i(0, 0), Vector2i(1, 0)]
	var pull3: CardData = BF.card(&"pull3", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PULL, 3)])
	var pulled: Battle = BF.make([BF.hero_class([pull3])], 1, a)
	var hero: Unit = pulled.heroes()[0]
	pulled.board.place(hero, Vector2i(3, 0))
	var deep: EnemyData = BF.enemy(30, null, 0, true)
	deep.canal_bound = true
	var swimmer: Unit = pulled.spawn_monster(deep, Vector2i(0, 0))
	BF.advance_to(pulled, 1)
	BF.act(pulled, BattleCommand.play(0, hero.id, &"pull3", swimmer.id))
	assert_eq(swimmer.hex, Vector2i(1, 0), "the pull stops on the last canal hex")
	assert_eq(swimmer.hp, 30, "a tethered pull deals no damage")
	assert_eq(hero.hp, hero.max_hp)
	var knock: Battle = BF.make([BF.hero_class()], 1, a)
	knock.board.place(knock.heroes()[0], Vector2i(-2, 0))
	var intent: IntentData = BF.intent([Vector2i(1, 0)], 0)
	intent.push = 2
	var pusher: Unit = knock.spawn_monster(BF.enemy(10, intent, 0, true), Vector2i(0, 0))
	var bound: EnemyData = BF.enemy(30, null, 0, true)
	bound.canal_bound = true
	var boss: Unit = knock.spawn_monster(bound, Vector2i(1, 0))
	var land: Unit = knock.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.advance_to(knock, 1)
	knock._declare(pusher, intent, 0, [] as Array[Vector2i], false)
	BF.advance_to(knock, knock.bell_ticks + 1)
	assert_eq(boss.hex, Vector2i(1, 0), "a knockback stops on the last canal hex")
	assert_eq(boss.hp, 30, "the knockback deals no Bump")
	assert_eq(land.hp, 30, "the unit on the street is not hit")
	assert_true(knock.board.is_water(boss.hex))


func test_push_off_the_map_deals_no_bump() -> void:
	var push1: CardData = BF.card(&"push1", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 4, [BF.effect(EffectData.Kind.PUSH, 1)])
	var b: Battle = BF.make([BF.hero_class([push1])], 1, BF.arena(2))
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(0, 0))
	var rim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, hero.id, &"push1", rim.id))
	assert_eq(rim.hex, Vector2i(2, 0), "the push stops on the last arena hex")
	assert_eq(rim.hp, 30, "the arena edge deals no Bump")
	assert_eq(hero.hp, hero.max_hp)
	assert_eq(BF.events_of(b, T.BUMPED).size(), 0)


func test_old_gloam_steps_only_on_water() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class()])
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var b: Battle = Battle.new(s)
	var boss: Unit = b.monsters()[0]
	var reach: Dictionary[Vector2i, int] = b.board.reachable(boss, boss.move, true)
	for h: Vector2i in reach:
		assert_true(b.board.is_water(h), "%s is water" % h)


func test_flood_drying_reels_a_canal_bound_unit_back() -> void:
	var a: ArenaData = BF.arena()
	a.canal = [Vector2i(0, 0)]
	var b: Battle = BF.make([BF.hero_class()], 1, a)
	b.board.place(b.heroes()[0], Vector2i(-2, 0))
	var data: EnemyData = BF.enemy(30, null, 0, true)
	data.canal_bound = true
	var u: Unit = b.spawn_monster(data, Vector2i(0, 0))
	var street: Vector2i = Vector2i(1, 0)
	b.board.set_cell(street, Board.Cell.CANAL)
	b.board.flood[street] = 1
	b.board.place(u, street)
	assert_true(b.board.is_water(u.hex))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.board.cell(street), Board.Cell.STREET, "the flood dries")
	assert_ne(u.hex, street)
	assert_true(b.board.is_water(u.hex), "the tether puts it back on water")
	assert_eq(u.hp, 30, "reeling deals no Bump")


## Brinebloats spend Old Gloam's add budget: the 1-player count (2) repeated
## once per player, and they count toward the 4 + 4N cap.
func test_brinebloat_add_cap_and_count_are_linear() -> void:
	var one: int = -1
	for players: int in [1, 4, 6]:
		var b: Battle = _gloam_battle(players)
		assert_eq(b.add_alive_cap(), 4 + 4 * players, "cap at %d players" % players)
		var boss: Unit = _boss_of(b)
		BF.advance_to(b, 1)
		b._deal_damage(b.heroes()[0], boss, boss.hp / 2, b.heroes()[0].id, false, &"test")
		assert_eq(boss.phase_index, 1)
		var queued: int = int(_tally(b.pending_spawns()).get(&"brinebloat", 0))
		assert_eq(queued, 2 * players, "Brinebloat count at %d players" % players)
		if one < 0:
			one = queued
		else:
			assert_eq(queued, one * players, "the count scales linearly from 1 player")
		var held: Battle = _gloam_battle(players)
		var hero: Unit = held.heroes()[0]
		hero.max_hp = 100000
		hero.hp = hero.max_hp
		var parked: Array[Unit] = _park_adds(held, held.add_alive_cap())
		assert_eq(parked.size(), held.add_alive_cap(), "the board can hold the cap at %d" % players)
		BF.advance_to(held, 1)
		var gloam: Unit = _boss_of(held)
		held._deal_damage(hero, gloam, gloam.hp / 2, hero.id, false, &"test")
		BF.advance_to(held, 8 * held.bell_ticks + 1)
		assert_eq(_count_key(held, T.SURFACED, &"brinebloat"), 0, "%d players: a full cap holds the Bloats" % players)
		assert_eq(int(_tally(held.pending_spawns()).get(&"brinebloat", 0)), 2 * players)
		assert_lte(_adds_on(held), held.add_alive_cap())


func _boss_of(b: Battle) -> Unit:
	for m: Unit in b.monsters():
		if m.enemy != null and m.enemy.boss:
			return m
	return null


func test_boss_encounter_spawns_spawnlings_on_bells_3_and_6() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 200)])
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var b: Battle = Battle.new(s)
	assert_eq(b.pending_spawns().size(), 4)
	for e: EnemyData in b.pending_spawns():
		assert_eq(e.id, &"spawnling")
	var boss: Unit = b.monsters()[0]
	assert_eq(boss.name, &"old_gloam")
	assert_true(b.board.is_water(boss.hex))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(_count_key(b, T.SURFACED, &"spawnling"), 0)
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_eq(_count_key(b, T.SURFACED, &"spawnling"), 1, "one player: one add per toll")
	BF.advance_to(b, 6 * b.bell_ticks + 1)
	assert_eq(_count_key(b, T.SURFACED, &"spawnling"), 2)
	BF.advance_to(b, 9 * b.bell_ticks + 1)
	assert_eq(_count_key(b, T.SURFACED, &"spawnling"), 3)
	BF.advance_to(b, 12 * b.bell_ticks + 1)
	assert_eq(_count_key(b, T.SURFACED, &"spawnling"), 4, "the 40% share is spent")


func _tally(enemies: Array[EnemyData]) -> Dictionary:
	var out: Dictionary = {}
	for e: EnemyData in enemies:
		out[e.id] = int(out.get(e.id, 0)) + 1
	return out


func _gloam_battle(players: int) -> Battle:
	var party: Array[ClassData] = []
	for _i: int in players:
		party.append(BF.hero_class([], [], 0, null, 200))
	var s: BattleSetup = BF.setup(party)
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	return Battle.new(s)


## The 1-player add list, repeated once per player. Phase 1 is 4 Spawnlings.
## Phase 2 is 1 Toll-Taker, 2 Brinebloats, and 1 Spawnling for the 3 threat
## the equal split does not spend. At most 4 + 4N of them are alive at once.
func test_adds_scale_linearly_for_1_4_and_6_players() -> void:
	for players: int in [1, 4, 6]:
		var b: Battle = _gloam_battle(players)
		var boss: Unit = b.monsters()[0]
		assert_eq(boss.max_hp, 45 * (players + 1), "elite HP × (0.5 + 0.5N)")
		assert_eq(b.add_alive_cap(), 4 + 4 * players)
		var queued: Dictionary = _tally(b.pending_spawns())
		assert_eq(queued[&"spawnling"], 4 * players, "%d players, phase 1" % players)
		assert_eq(queued.size(), 1)
		BF.advance_to(b, 1)
		b._deal_damage(b.heroes()[0], boss, boss.hp / 2, b.heroes()[0].id, false, &"test")
		assert_eq(boss.phase_index, 1)
		queued = _tally(b.pending_spawns())
		assert_eq(queued[&"spawnling"], 5 * players, "%d players" % players)
		assert_eq(queued[&"toll_taker"], players, "%d players" % players)
		assert_eq(queued[&"brinebloat"], 2 * players, "%d players" % players)
		assert_eq(queued.size(), 3)
		var held: Battle = _gloam_battle(players)
		var parked: Array[Unit] = _park_adds(held, held.add_alive_cap())
		assert_eq(parked.size(), held.add_alive_cap())
		BF.advance_to(held, 3 * held.bell_ticks + 1)
		assert_eq(_count_key(held, T.SURFACED, &"spawnling"), 0, "%d players hold the queue" % players)
		assert_eq(_tally(held.pending_spawns())[&"spawnling"], 4 * players)
		held._deal_damage(held.heroes()[0], parked[0], parked[0].hp, held.heroes()[0].id, false, &"test")
		assert_false(parked[0].alive)
		BF.advance_to(held, 5 * held.bell_ticks + 1)
		assert_eq(_count_key(held, T.SURFACED, &"spawnling"), 1, "%d players, one slot" % players)
		assert_lte(_adds_on(held), held.add_alive_cap())


func _park_adds(b: Battle, n: int) -> Array[Unit]:
	var out: Array[Unit] = []
	var seen: Dictionary = {}
	for q: int in range(-6, 7):
		for r: int in range(-6, 7):
			if out.size() >= n:
				return out
			if HexCoord.distance_v(Vector2i(q, r), Vector2i.ZERO) > b.board.arena.radius:
				continue
			var u: Unit = b.spawn_monster(_bloat(), Vector2i(q, r))
			if seen.has(u.id):
				continue
			seen[u.id] = true
			u.max_hp = 800
			u.hp = 800
			out.append(u)
	return out


func _adds_on(b: Battle) -> int:
	var n: int = 0
	for m: Unit in b.monsters():
		if m.enemy == null or not m.enemy.boss:
			n += 1
	return n


func test_phase_2_adds_surface_and_phase_3_seals_the_rest() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 200)])
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var coming: Battle = Battle.new(s)
	var boss: Unit = coming.monsters()[0]
	BF.advance_to(coming, 1)
	coming._deal_damage(coming.heroes()[0], boss, boss.hp - 40, coming.heroes()[0].id, false, &"test")
	assert_eq(boss.phase_index, 1)
	BF.advance_to(coming, 4 * coming.bell_ticks + 1)
	assert_eq(_count_key(coming, T.SURFACED, &"toll_taker"), 1)
	assert_eq(_count_key(coming, T.SURFACED, &"brinebloat"), 2)
	var sealed: Battle = Battle.new(s)
	var gloam: Unit = sealed.monsters()[0]
	BF.advance_to(sealed, 1)
	sealed._deal_damage(sealed.heroes()[0], gloam, gloam.hp - 20, sealed.heroes()[0].id, false, &"test")
	assert_true(sealed.wellsprings_sealed)
	assert_eq(sealed.pending_spawns().size(), 0)
	BF.advance_to(sealed, 6 * sealed.bell_ticks + 1)
	assert_eq(_count_key(sealed, T.SURFACED, &"spawnling"), 0)
	assert_eq(_count_key(sealed, T.SURFACED, &"toll_taker"), 0)


func test_old_gloam_stays_in_the_basin() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 200)])
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var b: Battle = Battle.new(s)
	var boss: Unit = b.monsters()[0]
	BF.advance_to(b, 4 * b.bell_ticks + 1)
	assert_true(boss.alive)
	assert_true(b.board.is_water(boss.hex), "its own move stays on the canal")


func test_boss_fight_is_deterministic() -> void:
	var logs: Array = []
	for i: int in 2:
		var s: BattleSetup = BF.setup([BF.hero_class()], 42)
		s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
		var b: Battle = Battle.new(s)
		BF.advance_to(b, 200)
		logs.append(JSON.stringify(b.event_log()))
	assert_eq(logs[0], logs[1])
