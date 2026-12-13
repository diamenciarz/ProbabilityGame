extends GutTest
## Night 1 tides are waves of one fight. The next wave waits one Bell.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type


func _enemy(id: StringName) -> EnemyData:
	var e: EnemyData = BF.enemy(40)
	e.id = id
	e.threat = 1
	e.move = 0
	return e


func _wave(id: StringName, enemy: EnemyData, count: int, max_bells: int) -> WaveData:
	var w := WaveData.new()
	w.id = id
	w.max_bells = max_bells
	var enemies: Array[EnemyData] = [enemy]
	w.enemies = enemies
	w.counts = PackedInt32Array([count])
	return w


func _battle(opening: WaveData, later: Array[WaveData]) -> Battle:
	var a: ArenaData = BF.arena()
	a.wellsprings = [Vector2i(0, 2)]
	a.monster_spawns = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-2, 1)]
	var enc: EncounterData = BF.encounter(a)
	enc.id = opening.id
	enc.exact_mix = true
	enc.max_bells = opening.max_bells
	enc.enemies = opening.enemies
	enc.counts = opening.counts
	enc.next_waves = later
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 400)], 1, a)
	s.encounter = enc
	return Battle.new(s)


func _kill(b: Battle) -> void:
	var live: Array[Unit] = []
	for m: Unit in b.monsters():
		live.append(m)
	for m: Unit in live:
		b._deal_damage(b.heroes()[0], m, m.hp, b.heroes()[0].id, false, &"test")


func _has(b: Battle, id: StringName) -> bool:
	for u: Unit in b.monsters():
		if u.enemy != null and u.enemy.id == id:
			return true
	for e: EnemyData in b.pending_spawns():
		if e.id == id:
			return true
	return false


func _on_board(b: Battle, id: StringName) -> bool:
	for u: Unit in b.monsters():
		if u.enemy != null and u.enemy.id == id and u.alive:
			return true
	return false


func test_a_cleared_wave_breathes_for_one_bell() -> void:
	var opening: WaveData = _wave(&"a", _enemy(&"wave_a"), 2, 20)
	var later: Array[WaveData] = [_wave(&"b", _enemy(&"wave_b"), 2, 20)]
	var b: Battle = _battle(opening, later)
	assert_eq(b.monsters().size(), 1, "35% of the opening wave is on the board")
	assert_eq(b.monsters()[0].enemy.id, &"wave_a")
	assert_false(_has(b, &"wave_b"))
	_kill(b)
	BF.advance_to(b, 1)
	assert_eq(b.bell_index, 0)
	assert_false(b.ended, "the fight does not end between waves")
	var advanced: BattleEvent = BF.last_of(b, T.WAVE_ADVANCED)
	assert_not_null(advanced)
	assert_eq(advanced.tick, 0)
	assert_eq(advanced.amount, 1)
	assert_eq(advanced.key, &"b")
	assert_not_null(BF.last_of(b, T.WELLSPRING_BUBBLING), "the next wave bubbles during the breather")
	assert_false(_on_board(b, &"wave_b"))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(b.bell_index, 1)
	assert_true(_on_board(b, &"wave_b"), "the next wave surfaces on the Bell after the breather")
	assert_false(b.ended)


func test_max_bells_starts_the_next_wave_with_monsters_still_up() -> void:
	var opening: WaveData = _wave(&"a", _enemy(&"wave_a"), 2, 1)
	var later: Array[WaveData] = [_wave(&"b", _enemy(&"wave_b"), 2, 20)]
	var b: Battle = _battle(opening, later)
	BF.advance_to(b, 1)
	assert_null(BF.last_of(b, T.WAVE_ADVANCED), "Bell 0 is not yet max_bells")
	assert_true(_on_board(b, &"wave_a"))
	BF.advance_to(b, b.bell_ticks + 1)
	var advanced: BattleEvent = BF.last_of(b, T.WAVE_ADVANCED)
	assert_not_null(advanced)
	assert_eq(advanced.tick, b.bell_ticks)
	assert_true(_on_board(b, &"wave_a"), "the earlier wave is not cleared")
	assert_false(_on_board(b, &"wave_b"))
	BF.advance_to(b, b.bell_ticks * 2 + 1)
	assert_true(_on_board(b, &"wave_b"))
	assert_false(b.ended)


func test_the_fight_ends_when_the_last_wave_is_defeated() -> void:
	var opening: WaveData = _wave(&"a", _enemy(&"wave_a"), 2, 20)
	var later: Array[WaveData] = [_wave(&"b", _enemy(&"wave_b"), 2, 20)]
	var b: Battle = _battle(opening, later)
	var guard: int = 0
	while not b.ended and guard < 16:
		_kill(b)
		BF.advance_to(b, b.tick + b.bell_ticks)
		guard += 1
	assert_true(b.ended)
	assert_eq(b.outcome, "win")
	assert_true(_has(b, &"wave_b") or b.monsters_killed > 2, "wave b was part of the fight")
	assert_not_null(BF.last_of(b, T.WAVE_ADVANCED))


func test_lamp_quay_brings_the_second_tide_into_the_same_fight() -> void:
	var run := CampaignRun.start(NightContent.load_night(), SimRng.new(3))
	run.finish_intro()
	run.begin_from_map()
	var enc: EncounterData = run.current_encounter()
	var s: BattleSetup = BF.setup([BF.hero_class([], [], 0, null, 400)], 3, enc.arenas[0])
	s.encounter = enc
	var b: Battle = Battle.new(s)
	assert_false(_has(b, &"drowned_citizen"), "tide 1b is not in the opening wave")
	var guard: int = 0
	while not _has(b, &"drowned_citizen") and not b.ended and guard < 20:
		_kill(b)
		BF.advance_to(b, b.tick + b.bell_ticks)
		guard += 1
	assert_true(_has(b, &"drowned_citizen"))
	assert_false(b.ended, "citizens arrive before the fight is over")
	assert_eq(BF.last_of(b, T.WAVE_ADVANCED).key, &"1b")
