extends GutTest
## Default difficulty (core rules 11.2 and 11.3): monster HP and intent damage
## percent by player count, the rising tide, and the 2.5 s minimum warning on
## every monster attack.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const MIN_WARNING_SECONDS: float = 2.5


func _rules(hp: Array[int], dmg: Array[int]) -> RulesData:
	var r: RulesData = BF.rules()
	r.monster_hp_percent_by_players = PackedInt32Array(hp)
	r.monster_damage_percent_by_players = PackedInt32Array(dmg)
	return r


func _battle(players: int, r: RulesData) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in players:
		classes.append(BF.hero_class())
	return BF.make(classes, 1, null, r)


func test_monster_hp_follows_the_party_size() -> void:
	var r: RulesData = _rules([100, 100, 100, 50, 100, 100], [100, 100, 100, 100, 100, 100])
	var solo: Unit = _battle(1, r).spawn_monster(BF.enemy(20), Vector2i(2, 0))
	assert_eq(solo.max_hp, 20)
	var four: Unit = _battle(4, r).spawn_monster(BF.enemy(20), Vector2i(2, 0))
	assert_eq(four.max_hp, 10, "4 players: 50%")


func test_boss_keeps_its_hp_and_damage() -> void:
	var r: RulesData = _rules([50, 50, 50, 50, 50, 50], [300, 300, 300, 300, 300, 300])
	var b: Battle = _battle(1, r)
	var e: EnemyData = BF.enemy(40, BF.intent([Vector2i(1, 0)], 4))
	e.boss = true
	var m: Unit = b.spawn_monster(e, Vector2i(2, 0))
	assert_eq(m.max_hp, 40)
	assert_eq(b.monster_intent_damage(4, m), 4)


func test_monster_damage_scales_rounds_and_keeps_one() -> void:
	var r: RulesData = _rules([100, 100, 100, 100, 100, 100], [250, 100, 100, 100, 100, 100])
	var b: Battle = _battle(1, r)
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, 0))
	assert_eq(b.monster_intent_damage(3, m), 8, "3 x 2.5 = 7.5 rounds to 8")
	assert_eq(b.monster_intent_damage(0, m), 0, "a 0-damage intent stays 0")
	assert_eq(b.monster_intent_damage(3, null), 8, "the canal takes the percent")
	assert_eq(b.monster_intent_damage(3, b.heroes()[0]), 3, "hero-side intents are not scaled")
	r.monster_damage_percent_by_players = PackedInt32Array([10, 100, 100, 100, 100, 100])
	var low: Battle = _battle(1, r)
	assert_eq(low.monster_intent_damage(2, low.spawn_monster(BF.enemy(20), Vector2i(2, 0))), 1, "at least 1")


func test_declared_intent_carries_scaled_damage() -> void:
	var r: RulesData = _rules([100, 100, 100, 100, 100, 100], [200, 200, 200, 200, 200, 200])
	var b: Battle = _battle(1, r)
	b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(2, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	var started: BattleEvent = BF.last_of(b, BattleEvent.Type.TELEGRAPH_STARTED)
	assert_not_null(started)
	assert_eq(started.amount, 6)


func test_rising_tide_starts_and_climbs() -> void:
	var r: RulesData = BF.rules()
	r.rising_tide_start_bell_by_players = PackedInt32Array([2, 0, 0, 0, 0, 0])
	r.rising_tide_damage = 1
	r.rising_tide_step_bells = 2
	var b: Battle = _battle(1, r)
	b.spawn_monster(BF.enemy(500), Vector2i(4, 0))
	var hero: Unit = b.heroes()[0]
	var hp: int = hero.hp
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.hp, hp, "Bell 1: no tide yet")
	var lost: Array[int] = []
	for bell: int in range(2, 6):
		var before: int = hero.hp
		BF.advance_to(b, bell * b.bell_ticks + 1)
		lost.append(before - hero.hp)
	assert_eq(lost, [1, 1, 2, 2] as Array[int], "Bells 2 to 5")


func test_rising_tide_off_by_default_in_tests() -> void:
	var b: Battle = _battle(1, BF.rules())
	b.spawn_monster(BF.enemy(500), Vector2i(4, 0))
	BF.advance_to(b, 20 * b.bell_ticks + 1)
	assert_eq(b.rising_tide_damage(), 0)


## Live rules: every timing an intent can take warns for at least 2.5 s.
func test_rules_keep_every_warning_at_least_two_and_a_half_seconds() -> void:
	var r: RulesData = BF.auto_rules()
	assert_gte(r.half_bell_seconds, MIN_WARNING_SECONDS, "Snap")
	assert_gte(r.bell_seconds * r.standard_delay_bells, MIN_WARNING_SECONDS, "Standard")
	assert_gte(r.bell_seconds * r.slow_delay_bells, MIN_WARNING_SECONDS, "Slow")
	assert_gte(r.bell_seconds * r.standard_delay_bells * r.gloam_toll_warning_percent / 100.0, MIN_WARNING_SECONDS, "Gloam toll big hit")


## Live rules and data, bot-played fights: every monster or canal intent
## that resolves does so at least 2.5 s after it was declared (Early Bell
## aside, which the heroes in these parties do not carry).
func test_every_enemy_telegraph_in_live_fights_is_at_least_two_and_a_half_seconds() -> void:
	var cases: Array[Array] = [["standard", 1], ["standard", 4], ["old_gloam", 1], ["old_gloam", 4]]
	for c: Array in cases:
		var s: BattleSetup = BattleSetup.new()
		s.rules = BF.auto_rules()
		s.encounter = load("res://data/encounters/%s.tres" % c[0]) as EncounterData
		s.rng_seed = 7
		s.max_seconds = 90.0
		for i: int in int(c[1]):
			var path: String = "res://data/classes/%s.tres" % ("stoker" if i % 2 == 0 else "kitchen_witch")
			s.add_hero(load(path) as ClassData)
		var b: Battle = Battle.new(s)
		var bot: BotPolicy = BotPolicy.new(s.rules, "batch")
		var floor_ticks: int = s.rules.seconds_to_ticks(MIN_WARNING_SECONDS)
		var declared: Dictionary[int, int] = {}
		var checked: int = 0
		var shortest: int = 1 << 30
		var mark: int = 0
		while not b.ended:
			for cmd: BattleCommand in bot.decide(b):
				b.submit(cmd)
			b.step()
			for it: Intent in b.intents:
				if not declared.has(it.uid) and b.hostile(it):
					declared[it.uid] = it.declared_tick
			for k: int in range(mark, b.events.size()):
				var e: BattleEvent = b.events[k]
				if e.type == BattleEvent.Type.TELEGRAPH_RESOLVED and declared.has(e.amount):
					checked += 1
					shortest = mini(shortest, e.tick - declared[e.amount])
			mark = b.events.size()
		assert_gt(checked, 0, "%s at %d players resolved intents" % c)
		assert_gte(shortest, floor_ticks, "%s at %d players: shortest warning %d ticks" % [c[0], c[1], shortest])
