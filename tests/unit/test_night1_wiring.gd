extends GutTest
## Every Night 1 monster intent and boss phase id resolves to existing art and
## sound through the NightArt table, the music stems loop in time with the Bell,
## and the music player and art director follow the fight's events
## (docs/art/asset-manifest.md, art guide section 17).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const ENEMIES: Array[String] = ["brinebloat", "toll_taker", "old_gloam"]


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


## Every intent a Night 1 monster can declare, read from its data.
func _intent_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in ENEMIES:
		var e: EnemyData = _enemy(id)
		var all: Array[IntentData] = [e.intent, e.alternate_intent, e.snap_intent]
		for p: BossPhaseData in e.phases:
			all.append_array([p.intent, p.alternate_intent, p.snap_intent, p.opening_intent])
		for it: IntentData in all:
			if it != null and not out.has(it.id):
				out.append(it.id)
	return out


func test_data_has_the_ids_the_table_was_built_for() -> void:
	var ids: Array[StringName] = _intent_ids()
	for id: StringName in [&"brinebloat_bite", &"toll_taker_line", &"gloam_clapper_swing", &"gloam_toll_ring",
			&"gloam_undertoll", &"gloam_toll_ring_peal", &"gloam_clapper_snap"]:
		assert_true(ids.has(id), String(id))
	var phases: Array[StringName] = []
	for p: BossPhaseData in _enemy("old_gloam").phases:
		phases.append(p.id)
	assert_eq(phases, [&"muffled", &"cracked", &"last_peal"] as Array[StringName])


func test_every_intent_resolves_to_existing_assets() -> void:
	for id: StringName in _intent_ids():
		var art: Dictionary = NightArt.intent_art(id)
		assert_false(art.is_empty(), "%s has an entry" % id)
		assert_not_null(NightArt.find("hex_outline", String(art.get("hex_outline", ""))) as Texture2D, "%s outline" % id)
		assert_not_null(NightArt.find("hex_fill", String(art.get("hex_fill", ""))) as Texture2D, "%s fill" % id)
		assert_not_null(NightArt.find("resolve_vfx", String(art.get("resolve_vfx", ""))) as PackedScene, "%s resolve effect" % id)
		assert_not_null(NightArt.find("resolve_sfx", String(art.get("resolve_sfx", ""))) as AudioStream, "%s resolve sound" % id)
		for key: String in ["declare_sfx", "centre", "badge_ring"]:
			if art.has(key):
				assert_not_null(NightArt.find(key, String(art[key])), "%s %s" % [id, key])


func test_every_phase_resolves_to_existing_assets() -> void:
	for p: BossPhaseData in _enemy("old_gloam").phases:
		var art: Dictionary = NightArt.phase_art(p.id)
		assert_false(art.is_empty(), String(p.id))
		var frames: SpriteFrames = NightArt.find("frames", String(art.get("frames", ""))) as SpriteFrames
		assert_not_null(frames, "%s frames" % p.id)
		if frames != null:
			assert_eq(frames.get_frame_texture(&"idle", 0).get_size(), Vector2(512, 592))
		assert_not_null(NightArt.find("enter_vfx", String(art.get("enter_vfx", ""))) as PackedScene, "%s effect" % p.id)
		assert_not_null(NightArt.find("enter_sfx", String(art.get("enter_sfx", ""))) as AudioStream, "%s sound" % p.id)
		assert_not_null(NightArt.find("icon", String(art.get("icon", ""))) as Texture2D, "%s icon" % p.id)
		assert_true(NightMusic.MODES.has(String(art.get("music", ""))), "%s music layer" % p.id)
		if p.id != &"muffled":
			assert_not_null(NightArt.find("sting", String(art.get("sting", ""))) as AudioStream, "%s sting" % p.id)


func test_every_enemy_has_its_effects() -> void:
	for id: String in ENEMIES:
		assert_false(NightArt.enemy_art(StringName(id)).is_empty(), id)
		assert_not_null(AssetLookup.enemy_frames(StringName(id)), id)


func test_table_names_no_missing_file() -> void:
	var table: NightArt = NightArt.for_night(1)
	assert_not_null(table)
	assert_eq(table.missing(), PackedStringArray())


func test_music_stems_share_length_and_fit_whole_bells() -> void:
	assert_almost_eq(NightMusic.BELL_SECONDS, 5.0, 0.0001, "96 BPM, 8 beats a Bell")
	var table: NightArt = NightArt.for_night(1)
	var lengths: Array[float] = []
	for layer: String in NightMusic.LAYERS:
		var stream: AudioStreamOggVorbis = load(table.music[layer]) as AudioStreamOggVorbis
		assert_not_null(stream, layer)
		if stream != null:
			lengths.append(stream.get_length())
	assert_eq(lengths.size(), 4)
	for len_s: float in lengths:
		assert_almost_eq(len_s, 100.0, 0.05, "100 s loop")
		var bells: float = len_s / NightMusic.BELL_SECONDS
		assert_almost_eq(bells, roundf(bells), 0.01, "a whole number of Bells")


func test_music_follows_the_boss() -> void:
	var m: NightMusic = NightMusic.new()
	m.muted = true
	add_child_autofree(m)
	m.play_night(NightArt.for_night(1))
	assert_eq(m.mode, "night")
	m.set_mode("boss")
	m.advance(NightMusic.FADE_S + 0.1)
	assert_almost_eq(m.level("boss"), 1.0, 0.001)
	assert_almost_eq(m.level("peal"), 0.0, 0.001)
	m.advance(1.0)  # clock now about 3.1 s
	m.phase_break("res://assets/music/night1/sting_last_peal.ogg", "peal")
	assert_eq(m.mode, "break")
	assert_eq(m.stings.size(), 1)
	m.advance(0.5)
	assert_almost_eq(m.level("night"), 0.0, 0.001, "cut to the ambience")
	assert_almost_eq(m.level("ambience"), 1.0, 0.001)
	m.advance(4.0)  # 7.6 s: one Bell has passed, but not the downbeat at 10 s
	assert_eq(m.mode, "break")
	m.advance(2.5)  # 10.1 s
	assert_eq(m.mode, "peal", "back on the Bell downbeat")
	m.advance(NightMusic.FADE_S)
	assert_almost_eq(m.level("peal"), 1.0, 0.001)
	m.boss_defeated("res://assets/music/night1/sting_defeated.ogg")
	assert_eq(m.mode, "night")


func test_downbeats_are_bell_multiples() -> void:
	assert_almost_eq(NightMusic.next_downbeat(0.0), 0.0, 0.0001)
	assert_almost_eq(NightMusic.next_downbeat(0.1), 5.0, 0.0001)
	assert_almost_eq(NightMusic.next_downbeat(12.0), 15.0, 0.0001)


func test_director_plays_phase_art_and_music_from_events() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var boss: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var played: PackedStringArray = PackedStringArray()
	var d: NightArtDirector = NightArtDirector.new()
	add_child_autofree(d)
	d.attach(null, b, null, 0, func(f: String) -> void: played.append(f), true)
	assert_not_null(d.table, "the night is picked from the monsters")
	assert_eq(d.music.mode, "boss")
	b._deal_damage(u, boss, 32, u.id, false, &"test")
	b._deal_damage(u, boss, boss.hp - 20, u.id, false, &"test")
	for e: BattleEvent in b.events:
		d.on_event(e)
	assert_true(d.vfx_played.has("bosses/old_gloam_phase2"))
	assert_true(d.vfx_played.has("bosses/old_gloam_phase3"))
	assert_true(played.has("bosses/old_gloam_phase2"))
	assert_true(played.has("bosses/old_gloam_undertoll"), "Undertoll declare")
	assert_eq(d.music.mode, "break")
	assert_eq(Array(d.music.stings), ["res://assets/music/night1/sting_cracked.ogg", "res://assets/music/night1/sting_last_peal.ogg"])


func test_standard_fight_has_no_night_music() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(5), Vector2i(2, 0))
	var d: NightArtDirector = NightArtDirector.new()
	add_child_autofree(d)
	d.attach(null, b, null, 0, func(_f: String) -> void: pass, true)
	assert_null(d.table)
	assert_eq(d.music.mode, "off")


func test_toll_taker_fits_its_canvas_and_stands_taller() -> void:
	var frames: SpriteFrames = AssetLookup.enemy_frames(&"toll_taker")
	var citizen: SpriteFrames = AssetLookup.enemy_frames(&"drowned_citizen")
	var img: Image = frames.get_frame_texture(&"idle", 0).get_image()
	assert_eq(img.get_size(), Vector2i(256, 296))
	var used: Rect2i = img.get_used_rect()
	var c_used: Rect2i = citizen.get_frame_texture(&"idle", 0).get_image().get_used_rect()
	assert_gt(used.size.y, c_used.size.y, "taller than a standard citizen")
	for anim: StringName in frames.get_animation_names():
		for i: int in frames.get_frame_count(anim):
			var r: Rect2i = frames.get_frame_texture(anim, i).get_image().get_used_rect()
			assert_true(r.position.x > 0 and r.end.x < 256, "%s %d inside the canvas sideways" % [anim, i])


func test_board_draws_night_telegraphs_and_swaps_boss_sprites() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var boss: Unit = b.spawn_monster(_enemy("old_gloam"), Vector2i(2, 0))
	b.spawn_monster(_enemy("toll_taker"), Vector2i(-2, 1))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var board: BoardView = BoardView.new()
	add_child_autofree(board)
	board.setup(b, u.id)
	board.refresh()
	var d: NightArtDirector = NightArtDirector.new()
	add_child_autofree(d)
	d.attach(board, b, null, 1, func(_f: String) -> void: pass, true)
	var v: UnitView = board.view_of(boss.id)
	assert_eq(v.sprite.sprite_frames.resource_path, "res://assets/sprites/enemies/old_gloam/old_gloam_frames.tres")
	var start: int = b.events.size()
	b._deal_damage(u, boss, boss.hp - 20, u.id, false, &"test")
	BF.advance_to(b, b.tick + 30)
	for i: int in range(start, b.events.size()):
		d.on_event(b.events[i])
	board.refresh()
	assert_eq(v.sprite.sprite_frames.resource_path, "res://assets/sprites/enemies/old_gloam/old_gloam_phase3_frames.tres")
	assert_false(b.intents.is_empty(), "live intents to draw")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(is_instance_valid(board))


## Push and skid path art: every variant loads, and the path lines stay 2 px on
## screen at 0.6x zoom (first-night.md 1.8, check 11).
func test_push_path_art_loads_and_survives_zoom() -> void:
	var re: RegEx = RegEx.create_from_string("stroke-width=\"([0-9.]+)\"")
	for v: String in ["enemy", "player", "ally_hit"]:
		for part: String in ["path_step_", "path_arrow_", "bump_"]:
			assert_not_null(AssetLookup.telegraph("paths/" + part + v), part + v)
		var text: String = FileAccess.get_file_as_string("res://assets/ui/telegraphs/paths/path_step_%s.svg" % v)
		var widest: float = 0.0
		for m: RegExMatch in re.search_all(text):
			var w: float = m.get_string(1).to_float()
			if w < 12.0:
				widest = maxf(widest, w)
		assert_gte(widest, 7.0, "path_step_%s line width" % v)
	for marker: String in ["canal_splash", "canal_drowned"]:
		assert_not_null(AssetLookup.telegraph("paths/" + marker), marker)


func test_path_overlay_theme_matches_the_svgs() -> void:
	var theme: Theme = load("res://assets/ui/theme/path_overlay_theme.tres") as Theme
	assert_not_null(theme)
	for v: String in ["enemy", "player", "ally_hit"]:
		assert_true(theme.has_color(StringName(v), &"PathOverlay"), v)
		var hex: String = "#" + theme.get_color(StringName(v), &"PathOverlay").to_html(false).to_upper()
		var svg: String = FileAccess.get_file_as_string("res://assets/ui/telegraphs/paths/path_step_%s.svg" % v).to_upper()
		assert_true(svg.contains(hex), "%s colour %s in its step SVG" % [v, hex])
		for part: String in ["step_", "arrow_", "bump_"]:
			assert_not_null(theme.get_icon(StringName(part + v), &"PathOverlay"), part + v)
	for c: String in ["outline", "splash_ring", "splash_water"]:
		assert_true(theme.has_color(StringName(c), &"PathOverlay"), c)
	var water: String = "#" + theme.get_color(&"splash_water", &"PathOverlay").to_html(false).to_upper()
	assert_true(FileAccess.get_file_as_string("res://assets/ui/telegraphs/paths/canal_splash.svg").to_upper().contains(water))
	for m: String in ["canal_splash", "canal_drowned"]:
		assert_not_null(theme.get_icon(StringName(m), &"PathOverlay"), m)
