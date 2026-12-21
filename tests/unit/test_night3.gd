extends GutTest
## Night 3, the Chancery Cut (docs/campaign/nights-2-5.md section 3): its
## data, Witness tapes, the Repossessor and Hold, the Galley Press, the
## Auditor's Indemnity, the Notary unlock and art lookups with fallbacks.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const NIGHT3_PATH: String = "res://data/campaign/night3.tres"
const NEW_ENEMIES: Array[StringName] = [&"witness", &"repossessor", &"galley_press", &"auditor"]


func after_each() -> void:
	AssetLookup.enabled = true


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _night() -> NightData:
	return load(NIGHT3_PATH) as NightData


func _at(b: Battle, bell: float) -> void:
	BF.advance_to(b, roundi(bell * float(b.bell_ticks)) + 1)


func _hold_battle(buildings: Array[Vector2i]) -> Battle:
	var a: ArenaData = BF.arena(5)
	a.buildings = buildings
	var s: BattleSetup = BF.setup([BF.hero_class()], 1, a)
	s.encounter.objective = EncounterData.Objective.HOLD
	return Battle.new(s)


# --- Data -----------------------------------------------------------------------

func test_night3_is_listed_with_content_and_unlocks_after_night2() -> void:
	var list: NightList = NightList.load_default()
	var e: NightList.Entry = list.entry(3)
	assert_not_null(e)
	assert_eq(e.display_name, "The Chancery Cut")
	assert_eq(e.boss, "The Auditor")
	assert_eq(e.resource_path, NIGHT3_PATH)
	assert_true(e.has_content())
	assert_eq(e.unlock_classes, PackedStringArray(["notary_of_the_deep"]))
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	assert_false(save.is_unlocked(3), "locked until Night 2 is cleared")
	save.record_clear(2)
	assert_true(save.is_unlocked(3))


func test_night3_mirrors_night2_structure() -> void:
	var n: NightData = _night()
	assert_eq(n.id, &"night3")
	assert_not_null(n.map)
	assert_not_null(n.tides)
	assert_eq(n.intro.id, &"night3_intro")
	assert_eq(n.intro.panels.size(), 4, "four intro panels (section 3.1)")
	assert_eq(n.outro.id, &"night3_outro")
	assert_eq(n.outro.panels.size(), 4, "four outro panels (section 3.4)")
	assert_eq(n.approach.panels.size(), 1)
	var ids: Array[StringName] = []
	for node: MapNodeData in n.map.nodes:
		ids.append(node.id)
		assert_not_null(node.arena, String(node.id))
		assert_eq(node.arena.district, &"chancery_cut", String(node.id))
		assert_false(node.tide_ids.is_empty(), String(node.id))
		for tide_id: String in node.tide_ids:
			assert_not_null(n.tides.tide(StringName(tide_id)), "%s tide %s" % [node.id, tide_id])
	assert_eq(ids, [&"counting_row", &"ledger_street", &"exchange_steps", &"trading_floor"])
	assert_eq(n.map.nodes[1].objective, EncounterData.Objective.HOLD)
	assert_eq(n.map.nodes[3].kind, MapNodeData.Kind.BOSS)


func test_every_tide_enemy_is_in_the_catalogue_and_threat_adds_up() -> void:
	var content: NightContent = NightContent.load_night(NIGHT3_PATH)
	var seen: Dictionary[StringName, bool] = {}
	for t: TideData in content.night.tides.tides:
		var sum: int = 0
		for i: int in t.enemy_ids.size():
			var e: EnemyData = content.catalog.enemy(StringName(t.enemy_ids[i]))
			assert_not_null(e, "%s: %s in the catalogue, no fallback" % [t.id, t.enemy_ids[i]])
			if e != null:
				sum += e.threat * t.counts[i]
				seen[e.id] = true
		assert_eq(t.enemy_ids.size(), t.counts.size(), String(t.id))
		assert_eq(sum, t.threat, "%s threat" % t.id)
	for id: StringName in [&"witness", &"repossessor", &"galley_press", &"auditor", &"dredger", &"bell_jar_abbess"]:
		assert_true(seen.has(id), "%s fights on Night 3" % id)


func test_arenas_keep_spawns_on_open_hexes_and_canal_beside_streets() -> void:
	for node: MapNodeData in _night().map.nodes:
		var a: ArenaData = node.arena
		var board: Board = Board.new(a)
		for h: Vector2i in a.hero_spawns + a.monster_spawns:
			assert_ne(board.cell(h), Board.Cell.NONE, "%s %s on the board" % [a.id, h])
			assert_false(board.is_solid(h), "%s %s open" % [a.id, h])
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


func test_new_monsters_have_the_night3_rules_and_the_boss_has_three_phases() -> void:
	for id: StringName in NEW_ENEMIES:
		var e: EnemyData = _enemy(String(id))
		assert_not_null(e, String(id))
		assert_false(e.codex_text.is_empty(), "%s Codex text" % id)
	assert_true(_enemy("witness").pairs)
	assert_true(_enemy("witness").intent.pair_line)
	assert_true(_enemy("repossessor").prefers_buildings)
	assert_true(_enemy("galley_press").immovable)
	assert_eq(_enemy("galley_press").move, 0)
	var boss: EnemyData = _enemy("auditor")
	assert_true(boss.boss)
	assert_true(boss.indemnity)
	assert_eq(boss.max_hp, 90)
	assert_eq(boss.phases.size(), 3)
	assert_true(boss.intent.wall_to_wall)
	assert_eq(boss.phases[2].snap_intent.id, &"auditor_pen_snap")
	assert_eq(boss.phases[2].intent.speed, IntentData.Speed.STANDARD)
	var enc: EncounterData = load("res://data/encounters/auditor.tres") as EncounterData
	assert_eq(enc.boss, boss)


func test_campaign_run_sets_hold_on_ledger_street() -> void:
	var content: NightContent = NightContent.load_night(NIGHT3_PATH)
	var run: CampaignRun = CampaignRun.start(content, SimRng.new(1))
	run.node_index = 1
	var enc: EncounterData = run.current_encounter()
	assert_eq(enc.objective, EncounterData.Objective.HOLD)
	run.node_index = 0
	assert_eq(run.current_encounter().objective, EncounterData.Objective.DEFEND)
	run.node_index = 3
	assert_eq(run.current_encounter().objective, EncounterData.Objective.CLEAR)


# --- Witness --------------------------------------------------------------------

func test_witnesses_pair_and_the_tape_hits_the_line_between_them() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(0, 0))
	var c: Unit = b.spawn_monster(_enemy("witness"), Vector2i(3, 0))
	a.move = 0
	c.move = 0
	assert_eq(a.partner_id, c.id)
	assert_eq(c.partner_id, a.id)
	_at(b, 0)
	var tape: Intent = null
	for it: Intent in b.live_intents_of(a) + b.live_intents_of(c):
		if it.data.pair_line:
			tape = it
	assert_not_null(tape, "the pair declares the tape")
	if tape == null:
		return
	assert_true(b.intent_hexes(tape).has(Vector2i(1, 0)), "the tape covers the hex between them")
	assert_true(b.intent_hexes(tape).has(Vector2i(2, 0)))
	var hp: int = u.hp
	_at(b, 1)
	assert_lt(u.hp, hp, "nothing passes between them")


func test_pushing_a_witness_off_the_line_breaks_the_tape() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(0, 0))
	var c: Unit = b.spawn_monster(_enemy("witness"), Vector2i(3, 0))
	a.move = 0
	c.move = 0
	b.relocate(c, Vector2i(3, 1))
	assert_false(b._night3.tape_intact(a), "off the line the tape is broken")
	assert_eq(b._night3.tape_hexes(a), [] as Array[Vector2i])


func test_the_tape_blots_a_monster_on_the_line() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	b.board.place(b.heroes()[0], Vector2i(-3, 0))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(0, 0))
	var c: Unit = b.spawn_monster(_enemy("witness"), Vector2i(3, 0))
	var prey: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(1, 0))
	a.move = 0
	c.move = 0
	prey.move = 0
	_at(b, 0)
	assert_false(b.live_intents_of(prey).is_empty(), "the spawnling declares before the tape falls")
	_at(b, 1)
	var blotted: bool = not prey.alive
	for e: BattleEvent in BF.events_of(b, T.STATUS_APPLIED):
		if e.target == prey.id and e.key == &"blotted":
			blotted = true
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_ROTATED):
		if e.target == prey.id or e.actor == prey.id:
			blotted = true
	assert_true(blotted, "the tape Blots the monster it hits")


# --- Repossessor and Hold -------------------------------------------------------

func test_repossessor_walks_to_the_building() -> void:
	var b: Battle = _hold_battle([Vector2i(0, -4), Vector2i(1, -4), Vector2i(2, -4)])
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	var repo: Unit = b.spawn_monster(_enemy("repossessor"), Vector2i(0, 2))
	var before: int = HexCoord.distance_v(repo.hex, Vector2i(0, -4))
	_at(b, 1)
	var after: int = HexCoord.distance_v(repo.hex, Vector2i(0, -4))
	assert_lt(after, before, "the bailiff walks toward the building")


func test_hold_is_lost_when_fewer_than_half_the_building_hexes_stand() -> void:
	var hexes: Array[Vector2i] = [Vector2i(0, -4), Vector2i(1, -4), Vector2i(2, -4)]
	var b: Battle = _hold_battle(hexes)
	assert_eq(b.buildings_at_start, 3)
	b._spawning._damage_building(hexes[0], 12, -1, &"test")
	b._spawning._damage_building(hexes[1], 12, -1, &"test")
	assert_true(b._night3.hold_failed(), "one hex of three is fewer than half")
	b.step()
	assert_true(b.ended)
	assert_eq(b.outcome, "loss")


func test_defend_does_not_lose_when_the_building_falls() -> void:
	var a: ArenaData = BF.arena(5)
	a.buildings = [Vector2i(0, -4), Vector2i(1, -4), Vector2i(2, -4)]
	var b: Battle = BF.make([BF.hero_class()], 1, a)
	b.spawn_monster(BF.enemy(30), Vector2i(0, 2))
	b._spawning._damage_building(Vector2i(0, -4), 12, -1, &"test")
	b._spawning._damage_building(Vector2i(1, -4), 12, -1, &"test")
	b.step()
	assert_false(b.ended, "Defend is lost only when every hero is down")


# --- Galley Press ---------------------------------------------------------------

func test_galley_press_is_immovable_and_declares_a_slow_line() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var press: Unit = b.spawn_monster(_enemy("galley_press"), Vector2i(0, 0))
	assert_true(press.push_immune)
	assert_eq(press.move, 0)
	var hex: Vector2i = press.hex
	b._push(press, 0, 2, u.id)
	assert_eq(press.hex, hex, "the press does not move")
	_at(b, 2)
	var found: bool = false
	for it: Intent in b.intents:
		if it.owner_id == press.id and it.data.id == &"galley_wet_type":
			found = true
			assert_eq(it.data.speed, IntentData.Speed.SLOW)
			assert_gt(b.intent_hexes(it).size(), 3, "a long line of wet type")
	assert_true(found, "the press rolls out wet type")


# --- Auditor --------------------------------------------------------------------

func test_auditor_indemnity_pays_hits_with_bound_adds() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	var boss: Unit = b.spawn_monster(_enemy("auditor"), Vector2i(0, 0))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(1, 0))
	var c: Unit = b.spawn_monster(_enemy("witness"), Vector2i(-1, 0))
	b._night3.refresh_indemnity(boss)
	assert_eq(boss.indemnity_ids.size(), 2)
	var boss_hp: int = boss.hp
	var add_hp: int = a.hp + c.hp
	b.scripted_damage(b.heroes()[0], boss, 10)
	assert_eq(boss.hp, boss_hp, "the Auditor pays nothing while the tapes stand")
	assert_eq(a.hp + c.hp, add_hp - 10, "the bound adds pay the hit")


func test_killing_or_pushing_a_bound_add_breaks_indemnity() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	var boss: Unit = b.spawn_monster(_enemy("auditor"), Vector2i(0, 0))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(1, 0))
	var c: Unit = b.spawn_monster(_enemy("witness"), Vector2i(-1, 0))
	b._night3.refresh_indemnity(boss)
	b.relocate(a, Vector2i(4, 0))
	b.relocate(c, Vector2i(-4, 0))
	b._night3.refresh_indemnity(boss)
	assert_true(boss.indemnity_ids.is_empty(), "a clerk pushed far away drops the tape")
	var hp: int = boss.hp
	b.scripted_damage(b.heroes()[0], boss, 7)
	assert_eq(boss.hp, hp - 7, "with no tapes the Auditor takes the hit")


func test_an_area_on_a_bound_add_and_the_auditor_hits_the_add_twice() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	var boss: Unit = b.spawn_monster(_enemy("auditor"), Vector2i(0, 0))
	var a: Unit = b.spawn_monster(_enemy("witness"), Vector2i(1, 0))
	b.spawn_monster(_enemy("witness"), Vector2i(-1, 0))
	b._night3.refresh_indemnity(boss)
	var before: int = a.hp
	b.scripted_damage(b.heroes()[0], a, 3)
	b.scripted_damage(b.heroes()[0], boss, 3)
	assert_lt(a.hp, before - 3, "the add takes its own hit and the Auditor's share")


func test_auditor_row_runs_wall_to_wall() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	b.board.place(b.heroes()[0], Vector2i(0, 3))
	var boss: Unit = b.spawn_monster(_enemy("auditor"), Vector2i(0, 0))
	boss.move = 0
	_at(b, 0)
	var row: Intent = null
	for it: Intent in b.live_intents_of(boss):
		if it.data.wall_to_wall:
			row = it
	assert_not_null(row, "the Auditor declares a row")
	if row == null:
		return
	var hexes: Array[Vector2i] = b.intent_hexes(row)
	assert_gt(hexes.size(), 3, "the row runs toward the edge")
	assert_eq(row.data.speed, IntentData.Speed.SLOW, "phase 1 rows are Slow")


# --- Unlock ----------------------------------------------------------------------

func test_winning_night3_unlocks_the_notary() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	save.record_clear(2)
	assert_false(save.is_class_unlocked(&"notary_of_the_deep"))
	assert_true(save.record_clear(3))
	assert_true(save.is_class_unlocked(&"notary_of_the_deep"))
	assert_true(save.is_unlocked(4), "Night 4 opens")


# --- Art lookups and fallbacks ------------------------------------------------

func test_story_panels_point_at_the_night3_folder_and_fall_back() -> void:
	var n: NightData = _night()
	var paths: Array[String] = []
	for seq: StorySequenceData in [n.intro, n.outro]:
		for i: int in seq.panels.size():
			paths.append(AssetLookup.story_panel_path(seq.id, i, seq.panels[i].art))
	for k: int in 8:
		var name: String = AssetLookup.night3_story_art(k >= 4, k + 1 if k < 4 else k - 3)
		assert_eq(paths[k], AssetLookup.STORY_ART % name)
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_panel(&"night3_intro", 0, n.intro.panels[0].art), "missing art: the screen shows the words")
	assert_null(AssetLookup.night3_story_panel(false, 1))


func test_night3_monster_art_paths_and_fallbacks() -> void:
	assert_eq(AssetLookup.ENEMY_FRAMES % [&"auditor", &"auditor"], "res://assets/sprites/enemies/auditor/auditor_frames.tres")
	assert_eq(AssetLookup.night3_sprite_id(&"witness"), &"witness_clerk")
	AssetLookup.enabled = false
	for id: StringName in NEW_ENEMIES:
		assert_null(AssetLookup.enemy_frames(id), "%s draws its shape without art" % id)
	assert_null(AssetLookup.district_backdrop(&"chancery_cut"))
	assert_null(AssetLookup.district_tile(&"chancery_cut", "tile_floor_cobble"), "no art: the board draws plain hexes")
	assert_null(AssetLookup.night3_tile(&"exchange_floor"))
	assert_null(AssetLookup.auditor_frames(1))
	AssetLookup.enabled = true
	assert_eq(AssetLookup.district_tile(&"chancery_cut", "tile_floor_cobble"), AssetLookup.night3_tile(&"exchange_floor"))
	assert_eq(AssetLookup.district_tile(&"chancery_cut", "tile_water_canal"), AssetLookup.night3_tile(&"chancery_canal"))
	assert_eq(AssetLookup.district_tile(&"chancery_cut", "tile_wall"), AssetLookup.night3_tile(&"ledger_wall"))
	assert_eq(AssetLookup.district_tile(&"tallow_quay", "tile_floor_cobble"), AssetLookup.tile("tile_floor_cobble"))
	assert_not_null(AssetLookup.district_backdrop(&"chancery_cut"))
	assert_not_null(AssetLookup.night3_tile(&"counting_house"))
	assert_eq(AssetLookup.enemy_frames(&"witness"), AssetLookup.enemy_frames(&"witness_clerk"), "Witness draws the clerk sprites")
	for id: StringName in NEW_ENEMIES:
		assert_not_null(AssetLookup.enemy_frames(id), "%s has its own frames on main" % id)
	var windups: Dictionary[StringName, Array] = {
		&"witness": [&"witness_tape", &"witness_poke"],
		&"repossessor": [&"repossessor_foreclose", &"repossessor_stamp"],
		&"galley_press": [&"galley_wet_type"],
		&"auditor": [&"auditor_row", &"auditor_pen_snap"],
	}
	for id: StringName in windups:
		var frames_name: StringName = AssetLookup.night3_sprite_id(id)
		for intent_id: StringName in windups[id]:
			assert_not_null(AssetLookup.monster_windup_sound(id, intent_id), "%s %s wind-up sound" % [id, intent_id])
			assert_not_null(IntentTelegraphArt.windup(frames_name, intent_id), "%s %s wind-up pose" % [id, intent_id])
	assert_not_null(IntentTelegraphArt.windup(&"auditor_phase2", &"auditor_closing_row"))
	assert_not_null(IntentTelegraphArt.windup(&"auditor_phase2", &"auditor_row"))
	var table: NightArt = NightArt.for_night(3)
	assert_not_null(table)
	for id: StringName in NEW_ENEMIES:
		for data: IntentData in _enemy(String(id)).listed_intents():
			assert_true(table.intents.has(data.id), "%s has a row in night3_art" % data.id)
	assert_eq(String(table.intents[&"witness_tape"]["resolve_sfx"]), "enemies/witness_tape_snap")
	assert_eq(String(table.intents[&"witness_poke"]["resolve_sfx"]), "enemies/witness_blot")
	assert_eq(String(table.intents[&"repossessor_stamp"]["resolve_sfx"]), "enemies/repossessor_swing")
	assert_eq(String(table.intents[&"galley_wet_type"]["resolve_sfx"]), "enemies/galley_press_type_line")
	assert_eq(String(table.intents[&"auditor_row"]["resolve_sfx"]), "bosses/auditor_ledger_row")
	assert_eq(String(table.intents[&"auditor_closing_row"]["resolve_sfx"]), "bosses/auditor_closing_bell")
	assert_eq(String(table.intents[&"auditor_pen_snap"]["resolve_sfx"]), "bosses/auditor_tape_snap")
	assert_true(table.phases.has(&"co_sign"))
	assert_true(table.phases.has(&"audit"))
	assert_true(table.phases.has(&"closing_bell"))
	assert_eq(String(table.phases[&"closing_bell"]["frames"]), "res://assets/sprites/enemies/auditor/auditor_phase2_frames.tres")
	assert_eq(String(table.phases[&"closing_bell"]["enter_sfx"]), "bosses/auditor_closing_bell")
	assert_eq(table.music["ambience"], "res://assets/music/night3/ambience.ogg")
	assert_eq(table.music["night"], "res://assets/music/night3/night.ogg")
	assert_eq(table.music["boss"], "res://assets/music/night3/boss.ogg")
	assert_eq(table.music["peal"], "res://assets/music/night3/peal.ogg")
	assert_eq(String(table.phases[&"audit"]["sting"]), "res://assets/music/night3/phase_sting.ogg")
	assert_eq(String(table.enemies[&"auditor"]["death_sting"]), "res://assets/music/night3/boss_defeated.ogg")
