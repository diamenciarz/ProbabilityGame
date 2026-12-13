extends GutTest
## Criterion 4: sample content loads and matches the docs.

const DATA_DIRS: Array[String] = [
	"res://data/dice", "res://data/dice_groups", "res://data/cards", "res://data/classes",
	"res://data/enemies", "res://data/encounters", "res://data/elements", "res://data/statuses",
	"res://data/combos", "res://data/summons", "res://data/modifiers", "res://data/arenas", "res://data/rules",
	"res://data/campaign", "res://data/party",
]


func test_every_data_file_loads() -> void:
	var count: int = 0
	for dir_path: String in DATA_DIRS:
		for file_name: String in ResourceLoader.list_directory(dir_path):
			if file_name.ends_with(".tres"):
				var res: Resource = load(dir_path.path_join(file_name))
				assert_not_null(res, file_name)
				count += 1
	assert_gt(count, 80)


func test_dice_match_core_rules() -> void:
	var d8: DiceData = load("res://data/dice/copper_d8.tres") as DiceData
	assert_eq(Array(d8.faces), ["1", "2", "3", "4", "X", "X", "motion", "crack"])
	assert_eq(d8.pip_range(), Vector2i(1, 4))
	var firebox: DiceGroupData = load("res://data/dice_groups/firebox.tres") as DiceGroupData
	assert_eq(firebox.cooldown_seconds, 5.0)
	assert_eq(firebox.dice.size(), 3)
	assert_eq(firebox.attunement(0), &"steam")


func test_rules_hold_section_16_numbers() -> void:
	var r: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	assert_eq(r.tick_rate, 30)
	assert_eq(r.bell_seconds, 5.0)
	assert_eq(r.half_bell_seconds, 2.5)
	assert_eq(r.routine_tell_seconds, 0.6)
	assert_eq(r.routine_wait_bells, 2)
	assert_eq(r.attention_new_per_bell, 2)
	assert_eq(r.attention_live, 3)
	assert_eq(r.close_hp_percent, 25)
	assert_eq(r.tray_size, 6)
	assert_eq(r.face_lifetime_seconds, 8.0)
	assert_eq(r.elements.size(), 8)
	assert_eq(r.combos.size(), 13)
	assert_eq(r.base_threat, 23)
	assert_eq(r.step_cooldown_seconds, 2.5)
	assert_eq(r.volley_window_seconds, 1.5)
	assert_eq(r.volley_percents, PackedInt32Array([100, 100, 100]), "no Volley bonus (core rules 16.3)")
	assert_eq(r.building_hp, 12)
	assert_not_null(r.combo_for(&"steam", &"milk"))
	assert_eq(r.combo_for(&"steam", &"milk").id, &"froth")
	assert_null(r.combo_for(&"brine", &"milk"))


func test_sample_class_is_the_stoker() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	assert_eq(c.max_hp, 32)
	assert_eq(c.class_dice.id, &"firebox")
	assert_eq(c.gauge.max_value, 10)
	assert_eq(c.keepsakes.size(), 2)
	assert_gt(c.deck.size(), 9)
	var shovel: CardData = c.keepsakes[0]
	assert_eq(shovel.id, &"shovel")
	assert_eq(shovel.cooldown_seconds, 5.0)
	assert_eq(c.hand_size, 4)
	assert_eq(c.deck.size(), 10, "starter deck: 10 cards")
	assert_eq(shovel.base_damage(), 2)


func test_sample_enemies_match_tiers() -> void:
	var lamprey: EnemyData = load("res://data/enemies/lamprey.tres") as EnemyData
	assert_eq(lamprey.max_hp, 14)
	assert_eq(lamprey.intent.damage, 6)
	assert_eq(lamprey.intent.push, 1)
	assert_eq(lamprey.intent.offsets.size(), 3)
	assert_eq(lamprey.routines.size(), 3)
	assert_eq(lamprey.routines[0].id, &"lamprey_lunge_thrash")
	var abbess: EnemyData = load("res://data/enemies/bell_jar_abbess.tres") as EnemyData
	assert_true(abbess.elite)
	assert_eq(abbess.intent.speed, IntentData.Speed.SLOW)
	assert_eq(abbess.snap_intent.speed, IntentData.Speed.SNAP)
	assert_eq(abbess.routines.size(), 3)
	assert_eq(abbess.routines[0].id, &"abbess_vespers")
	var enc: EncounterData = load("res://data/encounters/standard.tres") as EncounterData
	var hp: int = 0
	for i: int in enc.enemies.size():
		hp += enc.enemies[i].max_hp * enc.counts[i]
	assert_eq(hp, 102, "standard encounter totals 102 HP")
	var shell: int = 0
	for i: int in enc.enemies.size():
		var g: GuardData = enc.enemies[i].guard(GuardData.Kind.BARNACLE)
		if g != null:
			shell += g.shell * enc.counts[i]
	assert_eq(shell, 7, "plus 7 shell (Lamprey 3, Dredger 4)")
	assert_eq(abbess.intent.damage, 10)
	assert_false(abbess.intent.dread, "a heavy attack, not Dread (core rules 6.4)")
	assert_eq(abbess.snap_intent.damage, 5)
	assert_eq(enc.elites_by_players, PackedInt32Array([0, 0, 1, 1, 2, 2]))
