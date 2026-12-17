extends GutTest
## Criterion 5: player-count scaling and chosen difficulty from data
## (core rules 11, 12, 16.7).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _standard(players: int, fathom: int = 0, mods: Array[String] = []) -> Battle:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.rules()
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.fathom = fathom
	s.rng_seed = 3
	for m: String in mods:
		s.modifiers.append(load("res://data/modifiers/%s.tres" % m) as ModifierData)
	var stoker: ClassData = load("res://data/classes/stoker.tres") as ClassData
	for i: int in players:
		s.add_hero(stoker)
	return Battle.new(s)


func _roster(b: Battle) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for u: Unit in b.units:
		if u.enemy != null:
			out.append(u.enemy)
	out.append_array(b.pending_spawns())
	return out


func _threat(b: Battle) -> int:
	var t: int = 0
	for e: EnemyData in _roster(b):
		t += e.threat
	return t


func test_threat_budget_follows_player_count() -> void:
	var expected: Array[int] = [23, 46, 69, 92, 115, 138]
	for n: int in range(1, 7):
		var b: Battle = _standard(n)
		assert_eq(b.threat_budget, expected[n - 1], "%d players" % n)
		assert_eq(_threat(b), b.threat_budget, "roster spends the whole budget")


func test_solo_fight_is_the_standard_mix() -> void:
	var b: Battle = _standard(1)
	var hp: int = 0
	for e: EnemyData in _roster(b):
		hp += e.max_hp
	assert_eq(hp, 102)
	assert_eq(b.heroes()[0].max_hp, 40, "solo hero HP x1.25")
	assert_true(b.heroes()[0].hero.last_breath)
	assert_eq(b.wellspring_count, 2)


func test_start_share_present_at_bell_zero() -> void:
	var b: Battle = _standard(1)
	var present: int = 0
	for m: Unit in b.monsters():
		present += m.enemy.threat
	assert_gte(present, ceili(23 * b.rules.start_threat_percent / 100.0))
	assert_lt(present, 23)


func test_monster_cap_holds_back_surfacing() -> void:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.rules()
	s.rules.monster_cap_base = 3
	s.rules.monster_cap_per_player = 0
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.rng_seed = 3
	s.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	var b: Battle = Battle.new(s)
	assert_eq(b.monster_cap(), 3)
	assert_lte(b.monsters().size(), 3)
	for bell: int in range(1, 14):
		BF.advance_to(b, bell * 120 + 1)
		assert_lte(b.monsters().size(), 3, "Bell %d" % bell)
	assert_false(b.pending_spawns().is_empty(), "the rest waits to surface")
	assert_eq(_standard(4).monster_cap(), 20, "8 + 3N")


func test_elites_join_by_player_count_with_scaled_hp() -> void:
	assert_false(_roster(_standard(2)).any(func(e: EnemyData) -> bool: return e.elite))
	assert_eq(_roster(_standard(5)).filter(func(e: EnemyData) -> bool: return e.elite).size(), 2, "2 elites at 5 players")
	var b: Battle = _standard(3)
	var elites: Array[EnemyData] = _roster(b).filter(func(e: EnemyData) -> bool: return e.elite)
	assert_eq(elites.size(), 1)
	assert_eq(b.wellspring_count, 3)
	# Elite HP x(0.5 + 0.5N): spawn one directly to read its HP.
	var abbess: Unit = b.spawn_monster(elites[0], Vector2i(0, 0))
	assert_eq(abbess.max_hp, 48)
	var spawnling: Unit = b.spawn_monster(load("res://data/enemies/spawnling.tres") as EnemyData, Vector2i(0, 0))
	assert_eq(spawnling.max_hp, 5, "regular monster HP is not scaled by players")
	assert_eq(_standard(4).heroes()[0].max_hp, 32, "no solo bonus in a party")


func test_fathom_scales_threat_hp_and_damage() -> void:
	var b: Battle = _standard(1, 2)
	assert_eq(b.threat_budget, 27)
	assert_eq(b.intent_damage_bonus, 1)
	assert_eq(b.reward_percent, 130)
	var s: Unit = b.spawn_monster(load("res://data/enemies/spawnling.tres") as EnemyData, Vector2i(0, 0))
	assert_eq(s.max_hp, 6)
	assert_eq(_standard(1, 8).intent_damage_bonus, 4)


func test_omens_and_easings_change_the_fight() -> void:
	var quick: Battle = _standard(1, 0, ["quick_bells", "spring_tide"])
	assert_eq(quick.bell_ticks, 105)
	assert_eq(quick.half_ticks, 53, "1.75 s rounds to the nearest tick")
	assert_eq(quick.wellspring_count, 3)
	assert_eq(quick.reward_percent, 140)
	var easy: Battle = _standard(1, 0, ["second_wind_easing", "gentle_fire"])
	assert_eq(easy.revive_ticks, 30)
	assert_eq(easy.revive_hp, 10)
	assert_eq(easy.friendly_percent, 50)


func test_burdens_and_boons_are_personal() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class(), BF.hero_class()])
	s.heroes[0].modifiers.append(load("res://data/modifiers/glass.tres") as ModifierData)
	s.heroes[0].modifiers.append(load("res://data/modifiers/heavy_hands.tres") as ModifierData)
	var b: Battle = Battle.new(s)
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	assert_eq(b.heroes()[0].max_hp, 14)
	assert_eq(b.heroes()[1].max_hp, 20)
	var first: Unit = b.heroes()[0]
	b._dice.roll_group(first, &"class_dice")
	for f: Face in first.hero.tray.duplicate():
		if f.source_group == &"class_dice":
			b._dice._spend_face(first, f)
	assert_eq(BF.last_of(b, BattleEvent.Type.COOLDOWN_STARTED).amount, 173, "5 s x 1.15, rounded to the nearest tick")
