extends GutTest
## The standard encounter at 1 to 6 players (core rules 11 and 16.7).
## One run per player count. Enemy HP, elite adds, filler adds and threat
## are checked for the whole roster, and every hero's HP, not only hero 0.

const BF := preload("res://tests/helpers/battle_fixture.gd")

const PARTY: Array[String] = ["stoker", "kitchen_witch", "affineur", "bellringer", "lamplighter", "lockkeeper"]
const MIX_IDS: Array[String] = ["spawnling", "drowned_citizen", "lamprey", "dredger", "choir_singer"]
## floor(23 * (1.5N - 0.5)) for N = 1..6.
const THREAT: Array[int] = [23, 57, 92, 126, 161, 195]
## Bell-Jar Abbesses added to the mix (each replaces 6 threat).
const ELITE_ADDS: Array[int] = [0, 0, 1, 1, 2, 2]
## Spawnlings added after the proportional mix to spend leftover threat.
const FILLER_ADDS: Array[int] = [0, 6, 8, 4, 6, 12]
## Spawnlings from the proportional mix, before those filler adds.
const SPAWNLINGS_BEFORE_ADDS: Array[int] = [7, 17, 26, 36, 45, 55]
## Roster HP after elite scaling: regulars keep their base HP.
const ROSTER_HP: Array[int] = [102, 258, 437, 595, 810, 990]
## 24 * (0.5 + 0.5N), the Abbess's scaled max HP.
const ELITE_HP: Array[int] = [24, 36, 48, 60, 72, 84]
const SOLO_HP_PERCENT: int = 125


func test_standard_encounter_scales_with_players(players: int = use_parameters([1, 2, 3, 4, 5, 6])) -> void:
	var index: int = players - 1
	var b: Battle = _fight(players)
	var roster: Array[EnemyData] = _roster(b)
	assert_eq(b.threat_budget, THREAT[index], "threat budget at %d" % players)
	assert_eq(_threat(roster), THREAT[index], "roster spends the budget at %d" % players)
	var counts: Dictionary[String, int] = _counts(roster)
	var elites: int = int(counts.get("bell_jar_abbess", 0))
	assert_eq(elites, ELITE_ADDS[index], "elite adds at %d" % players)
	var mix: Array[int] = _mix(players)
	for i: int in MIX_IDS.size():
		assert_eq(int(counts.get(MIX_IDS[i], 0)), mix[i], "%s at %d players" % [MIX_IDS[i], players])
	var spawnlings: int = int(counts.get("spawnling", 0))
	assert_eq(spawnlings - SPAWNLINGS_BEFORE_ADDS[index], FILLER_ADDS[index], "filler adds at %d" % players)
	var hp_of: Dictionary[String, int] = {}
	for u: Unit in b.units:
		if u.kind != Unit.Kind.MONSTER or u.enemy == null:
			continue
		_assert_enemy_hp(u, players, "on board")
		hp_of[String(u.enemy.id)] = u.max_hp
	for e: EnemyData in roster:
		var id: String = String(e.id)
		if hp_of.has(id):
			continue
		var spawned: Unit = b.spawn_monster(e, Vector2i(0, 0))
		_assert_enemy_hp(spawned, players, "spawned")
		hp_of[id] = spawned.max_hp
	if elites > 0:
		assert_eq(hp_of["bell_jar_abbess"], ELITE_HP[index], "Abbess HP at %d" % players)
	var total: int = 0
	for e: EnemyData in roster:
		total += hp_of[String(e.id)]
	assert_eq(total, ROSTER_HP[index], "roster HP at %d" % players)
	var heroes: Array[Unit] = b.heroes()
	assert_eq(heroes.size(), players)
	for i: int in players:
		var hero: Unit = heroes[i]
		assert_eq(String(hero.hero.class_data.id), PARTY[i], "hero %d class" % i)
		var base_hp: int = hero.hero.class_data.max_hp
		var expected_hp: int = base_hp
		if players == 1:
			expected_hp = roundi(float(base_hp * SOLO_HP_PERCENT) / 100.0)
		assert_eq(hero.max_hp, expected_hp, "hero %d HP" % i)
		assert_eq(hero.hero.last_breath, players == 1, "hero %d Last Breath" % i)


func _fight(players: int) -> Battle:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.rules()
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.rng_seed = 3
	for i: int in players:
		s.add_hero(load("res://data/classes/%s.tres" % PARTY[i]) as ClassData)
	return Battle.new(s)


func _roster(b: Battle) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for u: Unit in b.units:
		if u.enemy != null:
			out.append(u.enemy)
	out.append_array(b.pending_spawns())
	return out


func _threat(roster: Array[EnemyData]) -> int:
	var t: int = 0
	for e: EnemyData in roster:
		t += e.threat
	return t


func _counts(roster: Array[EnemyData]) -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for e: EnemyData in roster:
		var id: String = String(e.id)
		counts[id] = int(counts.get(id, 0)) + 1
	return counts


## Proportional mix plus filler spawnlings, then no elites in this array.
## [spawnling, citizen, lamprey, dredger, choir] for this player count.
func _mix(players: int) -> Array[int]:
	var row: Array[int] = []
	match players:
		1:
			row = [7, 3, 1, 1, 1]
		2:
			row = [23, 7, 2, 2, 2]
		3:
			row = [34, 11, 3, 3, 3]
		4:
			row = [40, 15, 5, 5, 5]
		5:
			row = [51, 19, 6, 6, 6]
		6:
			row = [67, 23, 7, 7, 7]
	return row


func _assert_enemy_hp(u: Unit, players: int, where: String) -> void:
	var e: EnemyData = u.enemy
	var label: String = "%s %s at %d" % [where, e.id, players]
	if e.elite:
		var mult: float = 0.5 + 0.5 * float(players)
		assert_eq(u.max_hp, roundi(float(e.max_hp) * mult), label)
	else:
		assert_eq(u.max_hp, e.max_hp, label)
