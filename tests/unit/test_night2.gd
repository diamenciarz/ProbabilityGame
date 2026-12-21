extends GutTest
## Night 2, the Brewery Wharves (docs/campaign/nights-2-5.md section 2): its
## data, the rolling kegs the Vat-Mother rolls and a hero can turn back, the
## Head of Froth's split, the Hop Bine's pull, the Drayman's lob, the
## Underwriter unlock and the art lookups with their fallbacks.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const NIGHT2_PATH: String = "res://data/campaign/night2.tres"
const NEW_ENEMIES: Array[StringName] = [&"drayman", &"hop_bine", &"head_of_froth", &"head_of_froth_split", &"vat_mother"]


func after_each() -> void:
	AssetLookup.enabled = true


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _night() -> NightData:
	return load(NIGHT2_PATH) as NightData


func _at(b: Battle, bell: float) -> void:
	BF.advance_to(b, roundi(bell * float(b.bell_ticks)) + 1)


func _shots(b: Battle) -> Array[BattleProjectiles.Shot]:
	var out: Array[BattleProjectiles.Shot] = []
	for s: BattleProjectiles.Shot in b._projectiles.live:
		if s.is_monster():
			out.append(s)
	return out


## Steps until a monster shot is rolling, or `limit` ticks pass.
func _until_keg(b: Battle, limit: int = 600) -> BattleProjectiles.Shot:
	var n: int = 0
	while _shots(b).is_empty() and n < limit and not b.ended:
		b.step()
		n += 1
	var live: Array[BattleProjectiles.Shot] = _shots(b)
	return live[0] if not live.is_empty() else null


# --- Data -----------------------------------------------------------------------

func test_night2_is_listed_with_content_and_unlocks_after_night1() -> void:
	var list: NightList = NightList.load_default()
	var e: NightList.Entry = list.entry(2)
	assert_not_null(e)
	assert_eq(e.display_name, "The Brewery Wharves")
	assert_eq(e.boss, "The Vat-Mother")
	assert_eq(e.resource_path, NIGHT2_PATH)
	assert_true(e.has_content())
	assert_eq(e.unlock_classes, PackedStringArray(["underwriter"]))
	assert_true(e.codex_seen.has("lore/quiet_choir"))
	var save: CampaignSave = CampaignSave.new()
	assert_false(save.is_unlocked(2), "locked until Night 1 is cleared")
	save.record_clear(1)
	assert_true(save.is_unlocked(2))


func test_night2_mirrors_night1_structure() -> void:
	var n: NightData = _night()
	assert_eq(n.id, &"night2")
	assert_not_null(n.map)
	assert_not_null(n.tides)
	assert_eq(n.intro.id, &"night2_intro")
	assert_eq(n.intro.panels.size(), 4, "four intro panels (section 2.1)")
	assert_eq(n.outro.id, &"night2_outro")
	assert_eq(n.outro.panels.size(), 5, "five outro panels (section 2.5)")
	assert_eq(n.approach.panels.size(), 1)
	var ids: Array[StringName] = []
	for node: MapNodeData in n.map.nodes:
		ids.append(node.id)
		assert_not_null(node.arena, String(node.id))
		assert_eq(node.arena.district, &"brewery_wharves", String(node.id))
		assert_false(node.tide_ids.is_empty(), String(node.id))
		for tide_id: String in node.tide_ids:
			assert_not_null(n.tides.tide(StringName(tide_id)), "%s tide %s" % [node.id, tide_id])
	assert_eq(ids, [&"loading_bay", &"hop_yard", &"malthouse_wharf", &"great_vat"])
	assert_eq(n.map.nodes[3].kind, MapNodeData.Kind.BOSS)


func test_every_tide_enemy_is_in_the_catalogue_and_threat_adds_up() -> void:
	var content: NightContent = NightContent.load_night(NIGHT2_PATH)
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
	for id: StringName in [&"drayman", &"hop_bine", &"head_of_froth", &"vat_mother"]:
		assert_true(seen.has(id), "%s fights on Night 2" % id)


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


func test_new_monsters_have_routines_and_the_boss_has_two_phases() -> void:
	for id: StringName in NEW_ENEMIES:
		var e: EnemyData = _enemy(String(id))
		assert_not_null(e, String(id))
		assert_false(e.codex_text.is_empty(), "%s Codex text" % id)
	var boss: EnemyData = _enemy("vat_mother")
	assert_true(boss.boss)
	assert_eq(boss.move, 0, "she stays in the vat")
	assert_eq(boss.phases.size(), 2)
	var keg: IntentData = boss.intent
	assert_gt(keg.projectile_range, 0)
	assert_true(keg.reversible)
	assert_eq(keg.projectile_id, &"rolling_keg")
	assert_gt(keg.return_damage, keg.damage * 2, "a returned keg hurts her far more")
	var enc: EncounterData = load("res://data/encounters/vat_mother.tres") as EncounterData
	assert_eq(enc.boss, boss)


# --- Kegs ----------------------------------------------------------------------

func test_vat_mother_rolls_a_keg_that_hits_the_first_unit() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	var boss: Unit = b.spawn_monster(_enemy("vat_mother"), Vector2i(0, 0))
	var keg: BattleProjectiles.Shot = _until_keg(b)
	assert_not_null(keg, "the keg intent resolves into a rolling keg")
	if keg == null:
		return
	assert_eq(keg.caster_id, boss.id)
	assert_eq(keg.hex, Vector2i(1, 0), "it starts beside her, down its lane")
	assert_eq(u.hp, u.max_hp, "nothing is hit while it rolls")
	var hp_before: int = u.hp
	var n: int = 0
	while not _shots(b).is_empty() and n < 600:
		b.step()
		n += 1
	assert_lt(u.hp, hp_before, "the keg bursts on the hero in its lane")
	var hit: BattleEvent = BF.last_of(b, T.PROJECTILE_HIT)
	assert_eq(hit.target, u.id)
	assert_eq(hit.key, &"vat_keg_roll")


func test_a_keg_bursts_on_her_own_adds() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	b.spawn_monster(_enemy("vat_mother"), Vector2i(0, 0))
	var keg: BattleProjectiles.Shot = _until_keg(b)
	assert_not_null(keg)
	var add: Unit = b.spawn_monster(_enemy("spawnling"), keg.hex + HexCoord.DIRECTIONS[keg.direction])
	add.move = 0
	var n: int = 0
	while not _shots(b).is_empty() and n < 600:
		b.step()
		n += 1
	assert_true(add.hp < add.max_hp or not add.alive, "the night shift is in the way")
	assert_eq(u.hp, u.max_hp, "the hero behind it is spared")


func test_a_hero_card_on_the_keg_turns_it_home_and_cancels_her_intent() -> void:
	var sweep: CardData = BF.card(&"sweep", CardData.Group.ARTS, 1.0, CardData.Target.ADJACENT, 1, [BF.effect(EffectData.Kind.DAMAGE, 1)])
	var b: Battle = BF.make([BF.hero_class([sweep])], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(5, 0))
	var boss: Unit = b.spawn_monster(_enemy("vat_mother"), Vector2i(0, 0))
	var keg: BattleProjectiles.Shot = _until_keg(b)
	assert_not_null(keg)
	if keg == null:
		return
	# Meet it: stand right in front of the keg and hit it before it moves.
	assert_true(u.hero.hand.clocks[0].is_ready(), "the card is ready")
	b.relocate(u, keg.hex + HexCoord.DIRECTIONS[keg.direction])
	BF.act(b, BattleCommand.play(b.tick, u.id, &"sweep"))
	assert_true(keg.turned, "a hero hit turns the keg round")
	assert_eq(keg.turned_by, u.id)
	assert_not_null(BF.last_of(b, T.PROJECTILE_TURNED))
	var boss_hp: int = boss.hp
	var n: int = 0
	while b._projectiles.live.has(keg) and n < 900:
		b.step()
		n += 1
	var hit: BattleEvent = BF.last_of(b, T.PROJECTILE_HIT)
	assert_eq(hit.target, boss.id, "it rolls back into the Vat-Mother")
	assert_eq(boss_hp - boss.hp, keg.intent.return_damage, "a returned keg deals its return damage")
	assert_true(b.live_intents_of(boss).is_empty(), "and cancels her live intent")
	var cancelled: bool = false
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_CANCELLED):
		if e.key == &"keg" and e.actor == boss.id:
			cancelled = true
	assert_true(cancelled, "the intent she had declared is cancelled")


func test_a_hero_shot_meeting_a_keg_turns_it() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(5, 0))
	b.spawn_monster(_enemy("vat_mother"), Vector2i(0, 0))
	var keg: BattleProjectiles.Shot = _until_keg(b)
	assert_not_null(keg)
	var hero_shot: BattleProjectiles.Shot = BattleProjectiles.Shot.new()
	hero_shot.id = 999
	hero_shot.caster_id = u.id
	hero_shot.card = BF.strike()
	hero_shot.hex = keg.hex
	b._projectiles._clash(hero_shot, keg)
	assert_true(keg.turned)
	assert_eq(keg.direction, 3, "now rolling back west")


func test_an_untouched_keg_never_turns_and_only_reversible_shots_turn() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(4, 0))
	b.spawn_monster(_enemy("vat_mother"), Vector2i(0, 0))
	var keg: BattleProjectiles.Shot = _until_keg(b)
	assert_not_null(keg)
	var monster: Unit = b.monsters()[0]
	assert_eq(b._projectiles.turn_at([keg.hex], monster), 0, "a monster cannot turn it")
	assert_eq(b._projectiles.turn_at([keg.hex], u), 1)
	assert_eq(b._projectiles.turn_at([keg.hex], u), 0, "it turns once")


# --- Head of Froth, Hop Bine, Drayman ---------------------------------------------

func test_head_of_froth_splits_on_a_big_hit_even_when_it_kills() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-4, 0))
	var froth: Unit = b.spawn_monster(_enemy("head_of_froth"), Vector2i(0, 0))
	b.scripted_damage(u, froth, 3)
	assert_true(froth.alive, "a small hit does not split it")
	assert_eq(b.monsters().size(), 1)
	b.scripted_damage(u, froth, 20)
	assert_false(froth.alive)
	var halves: int = 0
	for m: Unit in b.monsters():
		if m.enemy.id == &"head_of_froth_split":
			halves += 1
			assert_eq(HexCoord.distance_v(m.hex, Vector2i(0, 0)) <= 2, true, "halves land beside it")
	assert_eq(halves, 2)
	var split: BattleEvent = BF.last_of(b, T.UNIT_SPLIT)
	assert_eq(split.amount, 2)
	assert_eq(split.key, &"head_of_froth")


func test_froth_dollops_do_not_split_again() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-4, 0))
	var dollop: Unit = b.spawn_monster(_enemy("head_of_froth_split"), Vector2i(0, 0))
	b.scripted_damage(u, dollop, 10)
	assert_false(dollop.alive)
	assert_eq(b.monsters().size(), 0)


func test_hop_bine_drags_a_monster_as_readily_as_a_hero() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var bine: Unit = b.spawn_monster(_enemy("hop_bine"), Vector2i(0, 0))
	bine.move = 0
	var other: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_at(b, 0)
	var it: Intent = b.live_intents_of(bine)[0]
	assert_eq(it.data.id, &"hop_bine_lash")
	assert_eq(it.facing, 0, "it lashes down the line the hero stands in")
	_at(b, 1)
	assert_eq(other.hex, Vector2i(1, 0), "the monster in the line is pulled a hex towards it")


func test_drayman_lobs_over_walls() -> void:
	var a: ArenaData = BF.arena(5)
	a.walls = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, -1)]
	var b: Battle = BF.make([BF.hero_class()], 1, a)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var d: Unit = b.spawn_monster(_enemy("drayman"), Vector2i(0, 0))
	d.move = 0
	_at(b, 0)
	var it: Intent = b.live_intents_of(d)[0]
	assert_eq(it.data.id, &"drayman_cask_lob")
	assert_true(b.intent_hexes(it).has(u.hex), "the cask is marked on the hero behind the wall")
	var hp: int = u.hp
	_at(b, 1)
	assert_lt(u.hp, hp, "cover does not stop a lobbed cask")


# --- Unlock ----------------------------------------------------------------------

func test_winning_night2_unlocks_the_underwriter_and_the_quiet_choir() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	assert_true(save.is_class_unlocked(&"scrap_shepherd"))
	assert_false(save.is_class_unlocked(&"underwriter"))
	assert_true(save.record_clear(2))
	assert_true(save.is_class_unlocked(&"underwriter"))
	assert_true(save.codex_seen.has("lore/quiet_choir"))
	assert_true(ResourceLoader.exists("res://data/lore/quiet_choir.tres"))
	assert_true(save.is_unlocked(3), "Night 3 opens")


# --- Art lookups and fallbacks ------------------------------------------------

func test_story_panels_point_at_the_night2_folder_and_fall_back() -> void:
	var n: NightData = _night()
	var paths: Array[String] = []
	for seq: StorySequenceData in [n.intro, n.outro]:
		for i: int in seq.panels.size():
			paths.append(AssetLookup.story_panel_path(seq.id, i, seq.panels[i].art))
	for k: int in 9:
		var name: String = AssetLookup.night2_story_art(k >= 4, k + 1 if k < 4 else k - 3)
		assert_eq(paths[k], AssetLookup.STORY_ART % name)
		assert_true(ResourceLoader.exists(paths[k]), "%s is on main" % paths[k])
	AssetLookup.enabled = false
	assert_null(AssetLookup.story_panel(&"night2_intro", 0, n.intro.panels[0].art), "missing art: the screen shows the words")


func test_night2_monster_art_paths_and_fallbacks() -> void:
	assert_eq(AssetLookup.ENEMY_FRAMES % [&"vat_mother", &"vat_mother"], "res://assets/sprites/enemies/vat_mother/vat_mother_frames.tres")
	AssetLookup.enabled = false
	for id: StringName in NEW_ENEMIES:
		assert_null(AssetLookup.enemy_frames(id), "%s draws its shape without art" % id)
	assert_null(AssetLookup.projectile_body(&"rolling_keg"))
	assert_null(AssetLookup.projectile_body(&"rolling_keg", true))
	assert_null(AssetLookup.district_backdrop(&"brewery_wharves"))
	assert_null(AssetLookup.district_tile(&"brewery_wharves", "tile_floor_cobble"), "no art: the board draws plain hexes")
	AssetLookup.enabled = true
	assert_eq(AssetLookup.district_tile(&"brewery_wharves", "tile_floor_cobble"), AssetLookup.night2_tile(&"wharf_planks"))
	assert_eq(AssetLookup.district_tile(&"tallow_quay", "tile_floor_cobble"), AssetLookup.tile("tile_floor_cobble"))
	assert_not_null(AssetLookup.district_backdrop(&"brewery_wharves"))
	assert_not_null(AssetLookup.projectile_body(&"rolling_keg", true))
	assert_ne(AssetLookup.projectile_body(&"rolling_keg", true), AssetLookup.projectile_body(&"rolling_keg"), "a turned keg has its own body")
	for id: StringName in NEW_ENEMIES:
		assert_not_null(AssetLookup.enemy_frames(id), "%s has its own frames on main" % id)
		for data: IntentData in _enemy(String(id)).listed_intents():
			assert_not_null(AssetLookup.monster_windup_sound(id, data.id), "%s wind-up sound" % data.id)
	assert_not_null(IntentTelegraphArt.windup(&"drayman", &"drayman_cask_lob"), "Night 2 wind-up poses come from the art table")
	var table: NightArt = NightArt.for_night(2)
	assert_not_null(table)
	for id: StringName in NEW_ENEMIES:
		for data: IntentData in _enemy(String(id)).listed_intents():
			assert_true(table.intents.has(data.id), "%s has a row in night2_art" % data.id)
	assert_true(table.phases.has(&"brewing"))
	assert_true(table.phases.has(&"boiling_over"))
