extends GutTest
## Night 4, the Foundry Locks (docs/campaign/nights-2-5.md section 4): its
## data, the Slag Hauler's charge, the Riveter's plate, the Kiln Toad's steam,
## the Unrung's Mould, slag pours and phases, the Half-Drowned unlock and the
## art lookups with their fallbacks.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const NIGHT4_PATH: String = "res://data/campaign/night4.tres"
const NEW_ENEMIES: Array[StringName] = [&"slag_hauler", &"riveter", &"kiln_toad", &"the_unrung"]


func after_each() -> void:
	AssetLookup.enabled = true


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _night() -> NightData:
	return load(NIGHT4_PATH) as NightData


func _at(b: Battle, bell: float) -> void:
	BF.advance_to(b, roundi(bell * float(b.bell_ticks)) + 1)


func _moulded(m: Unit) -> bool:
	return m.shell > 0 and m.shell_guard != null and m.shell_guard.kind == GuardData.Kind.MOULD


# --- Data -----------------------------------------------------------------------

func test_night4_is_listed_with_content_and_unlocks_after_night3() -> void:
	var list: NightList = NightList.load_default()
	var e: NightList.Entry = list.entry(4)
	assert_not_null(e)
	assert_eq(e.display_name, "The Foundry Locks")
	assert_eq(e.boss, "The Unrung")
	assert_eq(e.resource_path, NIGHT4_PATH)
	assert_true(e.has_content())
	assert_eq(e.unlock_classes, PackedStringArray(["the_half_drowned"]))
	var save: CampaignSave = CampaignSave.new()
	assert_false(save.is_unlocked(4), "locked until Night 3 is cleared")
	save.record_clear(1)
	save.record_clear(2)
	assert_false(save.is_unlocked(4), "Night 2 clear does not open Night 4")
	save.record_clear(3)
	assert_true(save.is_unlocked(4))


func test_night4_mirrors_night2_structure() -> void:
	var n: NightData = _night()
	assert_eq(n.id, &"night4")
	assert_not_null(n.map)
	assert_not_null(n.tides)
	assert_eq(n.intro.id, &"night4_intro")
	assert_eq(n.intro.panels.size(), 4, "four intro panels (section 4.1)")
	assert_eq(n.outro.id, &"night4_outro")
	assert_eq(n.outro.panels.size(), 4, "four outro panels (section 4.4)")
	assert_eq(n.approach.panels.size(), 1)
	var ids: Array[StringName] = []
	for node: MapNodeData in n.map.nodes:
		ids.append(node.id)
		assert_not_null(node.arena, String(node.id))
		assert_eq(node.arena.district, &"foundry_locks", String(node.id))
		assert_false(node.tide_ids.is_empty(), String(node.id))
		for tide_id: String in node.tide_ids:
			assert_not_null(n.tides.tide(StringName(tide_id)), "%s tide %s" % [node.id, tide_id])
	assert_eq(ids, [&"pouring_yard", &"lock_gates", &"kiln_floor", &"casting_pit"])
	assert_eq(n.map.nodes[3].kind, MapNodeData.Kind.BOSS)


func test_every_tide_enemy_is_in_the_catalogue_and_threat_adds_up() -> void:
	var content: NightContent = NightContent.load_night(NIGHT4_PATH)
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
	for id: StringName in NEW_ENEMIES:
		assert_true(seen.has(id), "%s fights on Night 4" % id)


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


func test_new_monsters_have_routines_and_the_boss_has_three_phases() -> void:
	for id: StringName in NEW_ENEMIES:
		var e: EnemyData = _enemy(String(id))
		assert_not_null(e, String(id))
		assert_false(e.codex_text.is_empty(), "%s Codex text" % id)
		assert_gt(e.routines.size() + e.phases.size(), 0, "%s routines" % id)
	var hauler: EnemyData = _enemy("slag_hauler")
	assert_eq(hauler.max_hp, 12)
	assert_eq(hauler.threat, 3)
	assert_eq(hauler.intent.charge_range, 4)
	assert_eq(hauler.intent.damage, 4)
	var riveter: EnemyData = _enemy("riveter")
	assert_eq(riveter.max_hp, 8)
	assert_true(riveter.canal_born)
	assert_not_null(riveter.routines[0].steps[0].intent.grant_guard)
	var toad: EnemyData = _enemy("kiln_toad")
	assert_eq(toad.max_hp, 10)
	assert_eq(toad.intent.push, 1)
	var boss: EnemyData = _enemy("the_unrung")
	assert_true(boss.boss)
	assert_eq(boss.max_hp, 90)
	assert_eq(boss.move, 0, "it stays in the pit")
	assert_true(boss.immovable)
	assert_eq(boss.phases.size(), 3)
	assert_true(boss.phases[0].hold_until_mould_break)
	assert_eq(boss.phases[0].guards[0].kind, GuardData.Kind.MOULD)
	assert_eq(boss.phases[0].intent.lay_terrain, &"slag")
	assert_true(boss.phases[2].seal_wellsprings)
	var enc: EncounterData = load("res://data/encounters/the_unrung.tres") as EncounterData
	assert_eq(enc.boss, boss)
	assert_eq(enc.arenas[0].id, &"casting_pit")
	assert_eq(enc.arenas[0].monster_spawns[0], Vector2i(0, -2), "the Unrung stands in the pit")


# --- Charge, plate, steam -------------------------------------------------------

func test_slag_hauler_charges_and_stops_at_the_first_unit() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var hauler: Unit = b.spawn_monster(_enemy("slag_hauler"), Vector2i(0, 0))
	hauler.move = 0
	_at(b, 0)
	var it: Intent = b.live_intents_of(hauler)[0]
	assert_eq(it.data.id, &"hauler_charge")
	assert_eq(it.facing, 0, "it charges down the line the hero stands in")
	assert_true(b.intent_hexes(it).has(u.hex), "the lane is telegraphed")
	var hp: int = u.hp
	_at(b, 1)
	assert_eq(hauler.hex, Vector2i(2, 0), "it stops on the hex before the hero")
	assert_lt(u.hp, hp, "the first unit in the lane is hit")


func test_a_charge_stops_at_water_and_does_not_drown_the_hauler() -> void:
	var a: ArenaData = BF.arena(5)
	a.canal = [Vector2i(2, 0)]
	var b: Battle = BF.make([BF.hero_class()], 1, a)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	var hauler: Unit = b.spawn_monster(_enemy("slag_hauler"), Vector2i(0, 0))
	hauler.move = 0
	_at(b, 0)
	_at(b, 1)
	assert_eq(hauler.hex, Vector2i(1, 0), "the canal stops the charge")
	assert_true(hauler.alive)
	assert_eq(u.hp, u.max_hp, "the hero behind the canal is spared")


func test_riveter_plates_its_biggest_neighbour() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-4, 0))
	var riveter: Unit = b.spawn_monster(_enemy("riveter"), Vector2i(0, 0))
	riveter.move = 0
	var small: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(1, 0))
	small.move = 0
	var big: Unit = b.spawn_monster(_enemy("lamprey"), Vector2i(0, 1))
	big.move = 0
	_at(b, 0)
	var it: Intent = b.live_intents_of(riveter)[0]
	assert_eq(it.data.id, &"riveter_plate")
	_at(b, 1)
	assert_eq(big.shell, 3, "the Lamprey, with the most HP, takes the plate")
	assert_eq(big.shell_guard.kind, GuardData.Kind.BARNACLE)
	assert_eq(small.shell, 0, "the Spawnling is left unplated")


func test_kiln_toad_steam_pushes_every_unit_around_it_outward() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var toad: Unit = b.spawn_monster(_enemy("kiln_toad"), Vector2i(0, 0))
	toad.move = 0
	# A body that does not leap: a Spawnling pounces onto the hero's hex
	# after the steam, which would hide the outward push.
	var other: Unit = b.spawn_monster(BF.enemy(8), Vector2i(-1, 0))
	other.move = 0
	_at(b, 0)
	# Steam Burst opens with a wind-up, then the ring.
	_at(b, 1)
	var it: Intent = b.live_intents_of(toad)[0]
	assert_eq(it.data.id, &"toad_steam")
	var hp: int = u.hp
	_at(b, 2)
	assert_lt(u.hp, hp, "the hero in the ring is hit")
	assert_eq(u.hex, Vector2i(2, 0), "the hero is blown outward")
	assert_eq(other.hex, Vector2i(-2, 0), "a monster beside it is blown outward too")


# --- The Mould ------------------------------------------------------------------

func test_the_unrung_starts_moulded_and_ordinary_hits_cannot_crack_it() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(0, 0))
	assert_true(_moulded(boss), "the fight opens with the Mould on")
	assert_true(boss.immovable())
	var hp: int = boss.hp
	var hero_hp: int = u.hp
	b.scripted_damage(u, boss, 20)
	assert_eq(boss.hp, hp, "a card-sized hit does not crack the Mould")
	assert_true(_moulded(boss))
	assert_eq(u.hp, hero_hp - 1, "the Mould reflects 1")
	assert_eq(boss.phase_index, 0, "HP loss does not leave the Moulded phase")


func test_a_hero_bump_does_not_break_the_mould() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(1, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(2, 0))
	b._push(u, 0, 1, u.id)
	assert_true(_moulded(boss), "a hero body does not open the Mould")
	assert_eq(boss.phase_index, 0)


func test_a_monster_bumped_into_the_mould_shatters_it() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-4, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(2, 0))
	var body: Unit = b.spawn_monster(_enemy("spawnling"), Vector2i(1, 0))
	body.move = 0
	b._push(body, 0, 1, u.id)
	assert_false(_moulded(boss), "a monster Bumped into the Mould shatters it")
	assert_eq(boss.phase_index, 1, "Quenched starts as soon as the Mould breaks")
	assert_true(boss.statuses.has(&"exposed"), "the Unrung is Exposed")
	assert_true(b.live_intents_of(boss).is_empty() or b.live_intents_of(boss)[0].data.id != &"unrung_pour", "the live pour is cancelled")


func test_a_hauler_charge_into_the_mould_shatters_it() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(2, 0))
	var hauler: Unit = b.spawn_monster(_enemy("slag_hauler"), Vector2i(0, 0))
	hauler.move = 0
	_at(b, 0)
	_at(b, 1)
	assert_eq(hauler.hex, Vector2i(1, 0), "the Hauler stops against the Mould")
	assert_false(_moulded(boss), "the charge is a body hitting the Mould")
	assert_eq(boss.phase_index, 1)


func test_a_pick_opens_the_mould() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(0, 0))
	b._damage.pick_guards(boss)
	assert_false(_moulded(boss))
	assert_eq(boss.phase_index, 1)
	assert_true(boss.statuses.has(&"exposed"))


func test_the_moulded_phase_holds_even_below_half_hp() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(0, 0))
	boss.hp = 10
	b.scripted_damage(u, boss, 1)
	assert_true(_moulded(boss))
	assert_eq(boss.phase_index, 0, "the next phase waits for the Mould to break")
	b._damage.pick_guards(boss)
	assert_eq(boss.phase_index, 2, "below half HP, breaking the Mould goes on to Rung")


func test_the_unrung_pour_lays_slag() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(2, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(0, 0))
	_at(b, 0)
	var it: Intent = b.live_intents_of(boss)[0]
	assert_eq(it.data.id, &"unrung_pour")
	_at(b, 1)
	assert_true(b.board.terrain.has(u.hex) or b.board.terrain.has(Vector2i(1, 0)), "the pour leaves slag")
	var laid: StatusData = b.board.terrain.get(u.hex, b.board.terrain.get(Vector2i(1, 0))) as StatusData
	assert_eq(laid.id, &"slag")
	assert_eq(laid.terrain_enter_damage, 1)


func test_quenched_rings_step_out_then_step_in() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var boss: Unit = b.spawn_monster(_enemy("the_unrung"), Vector2i(0, 0))
	b._damage.pick_guards(boss)
	_at(b, 0)
	var first: Intent = b.live_intents_of(boss)[0]
	assert_eq(first.data.id, &"unrung_near_ring", "Quenched opens with the near ring")
	_at(b, 1)
	var second: Intent = b.live_intents_of(boss)[0]
	assert_eq(second.data.id, &"unrung_far_ring", "then the far ring")


# --- Unlock ----------------------------------------------------------------------

func test_winning_night4_unlocks_the_half_drowned() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	save.record_clear(2)
	save.record_clear(3)
	assert_true(save.is_class_unlocked(&"notary_of_the_deep"), "Night 3 opens the Notary")
	assert_false(save.is_class_unlocked(&"the_half_drowned"))
	assert_true(save.record_clear(4))
	assert_true(save.is_class_unlocked(&"the_half_drowned"))
	assert_true(save.is_unlocked(5), "Night 5 opens")


# --- Art lookups and fallbacks ------------------------------------------------

func test_story_panels_point_at_the_night4_folder_and_fall_back() -> void:
	var n: NightData = _night()
	var paths: Array[String] = []
	for seq: StorySequenceData in [n.intro, n.outro]:
		for i: int in seq.panels.size():
			paths.append(AssetLookup.story_panel_path(seq.id, i, seq.panels[i].art))
	for k: int in 8:
		var name: String = AssetLookup.night4_story_art(k >= 4, k + 1 if k < 4 else k - 3)
		assert_eq(paths[k], AssetLookup.STORY_ART % name)
		var tex: Texture2D = AssetLookup.story_panel(n.intro.id if k < 4 else n.outro.id, k if k < 4 else k - 4, n.intro.panels[k].art if k < 4 else n.outro.panels[k - 4].art)
		if ResourceLoader.exists(paths[k]):
			assert_not_null(tex, "%s is on disk" % paths[k])
		else:
			assert_null(tex, "%s missing: the screen shows the words" % paths[k])
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_panel(&"night4_intro", 0, n.intro.panels[0].art), "missing art: the screen shows the words")


func test_night4_monster_art_paths_and_fallbacks() -> void:
	assert_eq(AssetLookup.ENEMY_FRAMES % [&"unrung", &"unrung"], "res://assets/sprites/enemies/unrung/unrung_frames.tres")
	AssetLookup.enabled = false
	for id: StringName in NEW_ENEMIES:
		assert_null(AssetLookup.enemy_frames(id), "%s draws its shape without art" % id)
	assert_null(AssetLookup.district_backdrop(&"foundry_locks"))
	assert_null(AssetLookup.district_tile(&"foundry_locks", "tile_floor_cobble"), "no art: the board draws plain hexes")
	assert_null(AssetLookup.night4_tile(&"foundry_floor"))
	assert_null(AssetLookup.night4_backdrop())
	assert_null(AssetLookup.night4_story_panel(false, 1))
	assert_null(AssetLookup.night4_windup(&"slag_hauler", &"hauler_charge"))
	assert_null(AssetLookup.story_music(&"night4_intro"))
	AssetLookup.enabled = true
	assert_eq(AssetLookup.district_tile(&"foundry_locks", "tile_floor_cobble"), AssetLookup.night4_tile(&"foundry_floor") if AssetLookup.night4_tile(&"foundry_floor") != null else AssetLookup.tile("tile_floor_cobble"))
	assert_eq(AssetLookup.district_tile(&"tallow_quay", "tile_floor_cobble"), AssetLookup.tile("tile_floor_cobble"))
	if AssetLookup.night4_backdrop() != null:
		assert_eq(AssetLookup.district_backdrop(&"foundry_locks"), AssetLookup.night4_backdrop())
	else:
		assert_null(AssetLookup.district_backdrop(&"foundry_locks"))
	var table: NightArt = NightArt.for_night(4)
	assert_not_null(table)
	for id: StringName in NEW_ENEMIES:
		for data: IntentData in _enemy(String(id)).listed_intents():
			assert_true(table.intents.has(data.id), "%s has a row in night4_art" % data.id)
	assert_true(table.phases.has(&"moulded"))
	assert_true(table.phases.has(&"quenched"))
	assert_true(table.phases.has(&"rung"))
	assert_eq(String(table.phases[&"moulded"]["frames"]), "res://assets/sprites/enemies/unrung/unrung_frames.tres")
	assert_eq(String(table.phases[&"quenched"]["frames"]), "res://assets/sprites/enemies/unrung/unrung_phase2_frames.tres")
	assert_eq(String(table.phases[&"rung"]["frames"]), "res://assets/sprites/enemies/unrung/unrung_phase2_frames.tres")
	assert_eq(String(table.intents[&"hauler_charge"]["resolve_sfx"]), "enemies/slag_hauler_charge")
	assert_eq(String(table.intents[&"toad_fill"]["resolve_sfx"]), "enemies/kiln_toad_slam")
	assert_eq(String(table.intents[&"toad_steam"]["resolve_sfx"]), "enemies/kiln_toad_vent")
	assert_eq(String(table.intents[&"unrung_pour"]["resolve_sfx"]), "bosses/unrung_slag_pour")
	assert_eq(String(table.phases[&"rung"]["enter_sfx"]), "bosses/unrung_mould_shatter")
	assert_true(NightArt.all().has(table), "Night 4's table loads even when Night 3's is missing")
