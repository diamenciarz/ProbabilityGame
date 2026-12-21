extends GutTest
## Night 5, the Constant (docs/campaign/nights-2-5.md section 5): its data,
## the Bell's rhythm, Tuning Weights, Detune, the new monsters, the finale
## and the unlock.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const NIGHT5_PATH: String = "res://data/campaign/night5.tres"
const NEW_ENEMIES: Array[StringName] = [&"hush_acolyte", &"leviathan_tendril", &"precentor"]


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _night() -> NightData:
	return load(NIGHT5_PATH) as NightData


func _at(b: Battle, bell: float) -> void:
	BF.advance_to(b, roundi(bell * float(b.bell_ticks)) + 1)


func _rhythm_battle(arena: ArenaData = null) -> Battle:
	var a: ArenaData = arena if arena != null else load("res://data/arenas/tower_steps.tres") as ArenaData
	var setup: BattleSetup = BF.setup([BF.hero_class()], 3, a)
	setup.encounter.rhythm = true
	setup.encounter.leviathan_surge = true
	setup.encounter.weight_signs_set = true
	setup.encounter.brass_early = true
	setup.encounter.off_board = load("res://data/enemies/leviathan.tres") as EnemyData
	setup.max_seconds = 480.0
	setup.scripted = true
	return Battle.new(setup)


func test_night5_is_listed_with_content_and_unlocks_after_night4() -> void:
	var list: NightList = NightList.load_default()
	var e: NightList.Entry = list.entry(5)
	assert_not_null(e)
	assert_eq(e.display_name, "The Constant")
	assert_eq(e.boss, "The Precentor")
	assert_eq(e.resource_path, NIGHT5_PATH)
	assert_true(e.has_content())
	assert_eq(e.unlock_classes, PackedStringArray())
	var save: CampaignSave = CampaignSave.new()
	assert_false(save.is_unlocked(5), "locked until Night 4 is cleared")
	for night: int in range(1, 5):
		save.record_clear(night)
	assert_true(save.is_unlocked(5))
	var opened: int = save.classes_unlocked.size()
	save.record_clear(5)
	assert_eq(save.classes_unlocked.size(), opened, "Night 5 opens no class")


func test_night5_mirrors_night4_structure() -> void:
	var n: NightData = _night()
	assert_eq(n.id, &"night5")
	assert_true(n.rhythm)
	assert_true(n.leviathan_surge)
	assert_eq(n.intro.panels.size(), 4)
	assert_eq(n.outro.panels.size(), 4)
	assert_eq(n.approach.panels.size(), 1)
	assert_eq(n.intro.panels[0].caption, "Every canal in Lockhaven runs to the Constant.")
	assert_eq(n.outro.panels[1].caption, "We brought them home. Even him.")
	var ids: Array[StringName] = []
	for node: MapNodeData in n.map.nodes:
		ids.append(node.id)
		assert_eq(node.arena.district, &"the_constant", String(node.id))
		assert_eq(node.arena.tuning_objects.size(), 2, String(node.id))
	assert_eq(ids, [&"tower_steps", &"choir_loft", &"ringers_gallery", &"keepers_walk", &"tower_square"])
	assert_eq(n.map.nodes[1].objective, EncounterData.Objective.PROTECT_CITIZENS)
	assert_eq(n.map.nodes[1].citizen_count, 3)
	assert_eq(n.map.nodes[2].objective, EncounterData.Objective.HOLD)
	assert_eq(n.map.nodes[3].objective, EncounterData.Objective.DESTROY)
	assert_eq(n.map.nodes[3].destroy_hp, 30)
	assert_eq(n.map.nodes[3].destroy_bells, 12)
	assert_eq(n.map.nodes[4].kind, MapNodeData.Kind.BOSS)
	assert_eq(n.map.nodes[4].arena.radius, 6)


func test_every_tide_enemy_is_in_the_catalogue_and_threat_adds_up() -> void:
	var content: NightContent = NightContent.load_night(NIGHT5_PATH)
	var seen: Dictionary[StringName, bool] = {}
	for t: TideData in content.night.tides.tides:
		var sum: int = 0
		for i: int in t.enemy_ids.size():
			var e: EnemyData = content.catalog.enemy(StringName(t.enemy_ids[i]))
			assert_not_null(e, "%s: %s in the catalogue, no fallback" % [t.id, t.enemy_ids[i]])
			if e != null:
				sum += e.threat * t.counts[i]
				seen[e.id] = true
		assert_eq(sum, t.threat, "%s threat" % t.id)
	for id: StringName in NEW_ENEMIES:
		assert_true(seen.has(id), "%s fights on Night 5" % id)


func test_arenas_keep_spawns_open_and_canal_beside_streets() -> void:
	for node: MapNodeData in _night().map.nodes:
		var a: ArenaData = node.arena
		var board: Board = Board.new(a)
		var taken: Dictionary[Vector2i, bool] = {}
		for h: Vector2i in a.hero_spawns + a.monster_spawns + a.citizen_spawns:
			assert_eq(board.cell(h), Board.Cell.STREET, "%s %s street" % [a.id, h])
			assert_false(taken.has(h), "%s %s free" % [a.id, h])
			taken[h] = true
		for obj: TuningObjectData in a.tuning_objects:
			assert_eq(board.cell(obj.hex), Board.Cell.STREET, "%s weight on street" % a.id)
			assert_false(taken.has(obj.hex), "%s weight hex free" % a.id)
			taken[obj.hex] = true
		if a.citizen_exit != Vector2i.ZERO:
			assert_eq(board.cell(a.citizen_exit), Board.Cell.STREET, "%s citizen exit" % a.id)
			assert_false(taken.has(a.citizen_exit), "%s citizen exit free" % a.id)
		if node.destroy_hp > 0:
			assert_eq(board.cell(a.destroy_hex), Board.Cell.STREET, "%s destroy hex" % a.id)
			assert_false(taken.has(a.destroy_hex), "%s destroy hex free" % a.id)
		for h: Vector2i in a.canal + a.wellsprings:
			var street: bool = false
			for d: Vector2i in HexCoord.DIRECTIONS:
				if board.cell(h + d) == Board.Cell.STREET:
					street = true
			assert_true(street, "%s canal %s beside a street" % [a.id, h])
		if node.building != "":
			assert_eq(a.buildings.size(), 3, String(a.id))
			for h: Vector2i in a.buildings:
				for s: Vector2i in a.hero_spawns:
					assert_lt(h.y, s.y, "%s building north of the heroes" % a.id)


func test_new_monsters_and_the_boss_match_the_night() -> void:
	var hush: EnemyData = _enemy("hush_acolyte")
	assert_eq(hush.max_hp, 9)
	assert_eq(hush.threat, 2)
	assert_eq(hush.intent.id, &"call_the_deep")
	assert_eq(hush.alternate_intent.id, &"detune")
	assert_true(hush.alternate_intent.interruptible)
	var tendril: EnemyData = _enemy("leviathan_tendril")
	assert_eq(tendril.max_hp, 18)
	assert_eq(tendril.threat, 4)
	assert_true(tendril.immovable)
	assert_true(tendril.canal_bound)
	assert_eq(tendril.intent.push_turn, 1)
	assert_eq(tendril.intent.damage, 5)
	var boss: EnemyData = _enemy("precentor")
	assert_eq(boss.max_hp, 150)
	assert_true(boss.boss)
	assert_eq(boss.phases.size(), 3)
	assert_eq(boss.phases[0].hp_below_percent, 100)
	assert_eq(boss.phases[1].hp_below_percent, 65)
	assert_eq(boss.phases[2].hp_below_percent, 30)
	assert_true(boss.phases[2].seal_wellsprings)
	var enc: EncounterData = load("res://data/encounters/precentor.tres") as EncounterData
	assert_eq(enc.add_threat_percent, 60)
	assert_not_null(enc.rhythm_goal)
	assert_eq(enc.rhythm_goal.meter_size, 8)
	assert_eq(enc.off_board.id, &"leviathan")


func test_weights_shift_the_next_bell_and_settle() -> void:
	var b: Battle = _rhythm_battle()
	_at(b, 0)
	var brass: Unit = null
	for u: Unit in b.units:
		if u.name == &"brass_weight":
			brass = u
	assert_not_null(brass)
	assert_eq(brass.tuning_shift, -0.5, "brass makes the next Bell earlier")
	var before: int = b.next_bell_tick
	b._deal_damage(b.heroes()[0], brass, 2, b.heroes()[0].id, true, &"strike")
	assert_lt(b.next_bell_tick, before, "a hit pulls the next Bell earlier")
	assert_almost_eq(b._night5.offsets[0], -0.5, 0.01)
	var mid: int = b.next_bell_tick
	b._night5.on_weight_hit(brass)
	assert_eq(b.next_bell_tick, mid, "the Weight settles for 1 s")
	assert_eq(brass.hp, brass.max_hp, "a Weight has no HP to lose")


func test_detune_moves_the_second_note_and_a_hit_interrupts_it() -> void:
	var b: Battle = _rhythm_battle()
	_at(b, 0)
	var hush: Unit = b.spawn_monster(_enemy("hush_acolyte"), Vector2i(0, 1))
	var detune: IntentData = hush.enemy.alternate_intent
	b._declare(hush, detune, 0, [], false)
	assert_eq(b.live_intents_of(hush).size(), 1)
	b._deal_damage(b.heroes()[0], hush, 1, b.heroes()[0].id, true, &"strike")
	assert_eq(b.live_intents_of(hush).size(), 0, "hero damage interrupts Detune")
	b._declare(hush, detune, 0, [], false)
	_at(b, 1)
	assert_ne(b._night5.offsets[0], 0.0, "an uninterrupted Detune moves the note that is now next")


func test_the_precentor_kneels_and_the_finale_waits_for_the_meter() -> void:
	var content: NightContent = NightContent.load_night(NIGHT5_PATH)
	var run: CampaignRun = CampaignRun.start(content, SimRng.new(2))
	run.node_index = 4
	var enc: EncounterData = run.current_encounter()
	assert_true(enc.rhythm)
	assert_not_null(enc.rhythm_goal)
	assert_false(enc.leviathan_surge, "the Surge does not run in the finale")
	var setup: BattleSetup = BF.setup([BF.hero_class( [], [], 0, null, 40)], 4, enc.arenas[0])
	setup.encounter = enc
	setup.max_seconds = 480.0
	var b: Battle = Battle.new(setup)
	_at(b, 0)
	var boss: Unit = null
	for m: Unit in b.monsters():
		if m.enemy != null and m.enemy.id == &"precentor":
			boss = m
	assert_not_null(boss)
	assert_eq(boss.max_hp, 150)
	b._deal_damage(b.heroes()[0], boss, 999, b.heroes()[0].id, true, &"strike")
	assert_true(boss.kneeling)
	assert_true(boss.alive)
	assert_false(b.ended, "kneeling alone does not end the finale")
	b._night5.slumber = enc.rhythm_goal.meter_size
	_at(b, 1)
	assert_eq(b.outcome, "win")


func test_campaign_copies_rhythm_onto_the_opening_fight() -> void:
	var content: NightContent = NightContent.load_night(NIGHT5_PATH)
	var run: CampaignRun = CampaignRun.start(content, SimRng.new(7))
	assert_true(run.weight_signs_set)
	var enc: EncounterData = run.current_encounter()
	assert_true(enc.rhythm)
	assert_true(enc.leviathan_surge)
	assert_eq(enc.objective, EncounterData.Objective.DEFEND)
	assert_true(enc.weight_signs_set)
