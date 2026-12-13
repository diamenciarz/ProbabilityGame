extends GutTest
## The fight screen is a view and input layer over the core Battle: a full
## fight played through its input layer ends exactly as the same fight
## played straight into the core, pause freezes every timer, aiming uses
## the core's targets, and art falls back to shapes.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SEED: int = 7

var app: MenuApp


func before_each() -> void:
	AssetLookup.enabled = true
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_each() -> void:
	AssetLookup.enabled = true


func after_all() -> void:
	Fixture.clean()


func _class(id: String) -> ClassData:
	return load(FightRunner.CLASS_DIR.path_join(id + ".tres")) as ClassData


func _fight(class_id: String, autoplay: bool = false, rng_seed: int = SEED) -> FightScreen:
	app.session.quick_fight = true
	return app.push(&"fight", {"class_data": _class(class_id), "seed": rng_seed, "autoplay": autoplay}) as FightScreen


func _play_out(screen: FightScreen) -> void:
	var guard: int = 0
	while not screen.session.battle.ended and guard < 100:
		screen.run_ticks(300)
		guard += 1


func test_full_fight_through_the_screen_matches_the_core() -> void:
	for class_id: String in ["stoker", "kitchen_witch"]:
		var screen: FightScreen = _fight(class_id, true)
		_play_out(screen)
		var b: Battle = screen.session.battle
		assert_true(b.ended, "%s fight ended" % class_id)
		assert_eq(screen.autoplay.unsent, 0, "every bot command could be entered as input")
		# The same fight straight into the core with the same bot.
		var direct: Dictionary = FightRunner.run_one(FightSession.create(_class(class_id), SEED).battle.setup, "batch")
		assert_eq(b.result(), direct, "%s: same result as the core sim" % class_id)
		assert_true(screen.sounds_played.has("bell_toll"), "Bell sound")
		assert_true(screen.sounds_played.has("card_play"), "card sound")
		screen.finish()
		assert_eq(app.top().name, "fight_result")
		var time_label: Label = app.top().find_child("Time", true, false) as Label
		assert_not_null(time_label, "time stat shown")
		for stat: String in ["HPlost", "Cardsplayed", "Volleys"]:
			assert_not_null(app.top().find_child(stat, true, false), stat)
		var back: Button = app.top().find_child("BackToMenu", true, false) as Button
		assert_not_null(back)
		back.pressed.emit()
		assert_eq(app.stack_ids(), PackedStringArray(["title"]), "back to the menu")


func test_lockkeeper_autoplay_seeds_finish() -> void:
	for rng_seed: int in [1, 2]:
		var screen: FightScreen = _fight("lockkeeper", true, rng_seed)
		_play_out(screen)
		assert_true(screen.session.battle.ended, "seed %d finished" % rng_seed)
		assert_eq(screen.autoplay.unsent, 0, "seed %d: every command entered" % rng_seed)
		screen.finish()
		var back: Button = app.top().find_child("BackToMenu", true, false) as Button
		assert_not_null(back, "seed %d result" % rng_seed)
		back.pressed.emit()


func test_pause_freezes_every_timer_and_resumes_after_the_countdown() -> void:
	var screen: FightScreen = _fight("stoker")
	screen.press_roll(&"class_dice")
	screen.run_ticks(40)
	var b: Battle = screen.session.battle
	screen.open_pause()
	assert_eq(app.top().name, "pause_menu")
	assert_true(b.clock.paused)
	var t: int = b.tick
	var dice: int = b.heroes()[0].hero.group(&"class_dice").remaining
	screen.run_ticks(200)
	assert_eq(b.tick, t, "clock frozen")
	assert_eq(b.heroes()[0].hero.group(&"class_dice").remaining, dice, "dice timer frozen")
	app.top().call(&"resume")
	var countdown: int = b.rules.seconds_to_ticks(b.rules.resume_countdown_seconds)
	assert_eq(b.resume_countdown, countdown, "1 s countdown")
	screen.run_ticks(countdown - 1)
	assert_true(b.clock.paused, "still frozen during the countdown")
	assert_string_contains(screen.hud.countdown.text, "Resuming")
	screen.run_ticks(2)
	assert_false(b.clock.paused)
	assert_eq(b.tick, t + 1, "running again")


func test_cards_aim_at_core_targets_and_explain_invalid_ones() -> void:
	var screen: FightScreen = _fight("kitchen_witch")
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	var slot: int = -1
	for i: int in u.hero.hand.slots.size():
		var c: CardData = u.hero.hand.slots[i]
		if c != null and c.target == CardData.Target.UNIT and b.card_targeting(u, i).reason.is_empty():
			slot = i
			break
	assert_gt(slot, -1, "a unit-target card in hand")
	screen.press_slot(slot)
	assert_eq(screen.mode, FightScreen.Mode.CARD)
	screen.run_ticks(0)
	assert_eq(screen.board.valid_hexes, b.card_targeting(u, slot).valid_hexes, "highlights come from the core")
	var events: int = b.events.size()
	screen.click_hex(u.hex + Vector2i(0, 4))
	assert_eq(screen.mode, FightScreen.Mode.CARD, "still aiming after an invalid pick")
	assert_ne(screen.hud.hint.text, "", "the reason is shown")
	b.step()
	for i: int in range(events, b.events.size()):
		assert_ne(b.events[i].type, BattleEvent.Type.CARD_PLAYED, "nothing was played")
	screen.cancel()
	assert_eq(screen.mode, FightScreen.Mode.IDLE)


func test_move_destinations_come_from_class_data() -> void:
	var witch: FightScreen = _fight("kitchen_witch")
	witch.press_move()
	assert_eq(witch.mode, FightScreen.Mode.MOVE)
	witch.run_ticks(0)
	var u: Unit = witch.session.hero()
	var opt: MoveOption = witch.session.battle.move_option(u)
	assert_eq(opt.id, &"butter_glide")
	assert_eq(witch.board.valid_hexes, opt.destinations)
	var far: int = 0
	for h: Vector2i in opt.destinations:
		far = maxi(far, HexCoord.distance_v(u.hex, h))
	assert_gt(far, 1, "Butter Glide reaches past the next hex")
	var dest: Vector2i = opt.destinations[opt.destinations.size() - 1]
	witch.click_hex(dest)
	witch.run_ticks(1)
	assert_eq(u.hex, dest, "the hero glided")
	app.pop()
	var stoker: FightScreen = _fight("stoker")
	var so: MoveOption = stoker.session.battle.move_option(stoker.session.hero())
	assert_eq(so.id, &"steam_dash", "the Stoker dashes instead of stepping")
	assert_true(so.is_class_move)
	assert_false(so.destinations.is_empty())


func test_board_camera_fits_and_hover_highlights() -> void:
	var screen: FightScreen = _fight("stoker")
	screen._process(0.0)
	var board: BoardView = screen.board
	var r: Rect2 = board.arena_rect()
	var xf: Transform2D = board.get_viewport().get_canvas_transform()
	var view: Rect2 = Rect2(Vector2.ZERO, screen.size)
	for corner: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		assert_true(view.grow(1.0).has_point(xf * corner), "arena corner %s on screen" % corner)
	var u: Unit = screen.session.hero()
	var screen_pos: Vector2 = xf * FightPalette.hex_center(u.hex)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = screen_pos
	screen._gui_input(motion)
	assert_true(board.has_hover)
	assert_eq(board.hover, u.hex, "hovered hex is the one under the pointer")


func test_sprites_come_from_the_lookup_and_fall_back_to_shapes() -> void:
	var screen: FightScreen = _fight("stoker")
	var v: UnitView = screen.board.view_of(screen.session.hero_id)
	assert_not_null(v.sprite, "hero sprite from assets/sprites/heroes/stoker")
	assert_eq(v.sprite.scale, Vector2(0.5, 0.5))
	assert_eq(v.sprite.offset, Vector2(0, -84))
	app.pop()
	AssetLookup.enabled = false
	var bare: FightScreen = _fight("stoker")
	var bv: UnitView = bare.board.view_of(bare.session.hero_id)
	assert_null(bv.sprite, "no file: shape fallback")
	bare.run_ticks(120)
	assert_true(bare.session.battle.tick > 0, "the fight runs without art")


func _set_slot(screen: FightScreen, i: int, card: CardData) -> void:
	var h: HeroState = screen.session.hero().hero
	h.hand.slots[i] = card
	h.hand.clocks[i].remaining = 0


func _free_beside(b: Battle, h: Vector2i) -> Vector2i:
	for d: int in 6:
		var c: Vector2i = h + HexCoord.DIRECTIONS[d]
		if b.board.cell(c) == Board.Cell.STREET and b.board.unit_at(c) == null:
			return c
	return h


func test_aiming_previews_targets_friendly_fire_and_drawbacks() -> void:
	var screen: FightScreen = _fight("kitchen_witch")
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	var shovel: CardData = load("res://data/cards/shovel.tres") as CardData
	var jammer: CardData = (load("res://data/cards/quill_flick.tres") as CardData).duplicate() as CardData
	var jam: DrawbackData = DrawbackData.new()
	jam.kind = DrawbackData.Kind.JAM
	jam.amount = 2
	var spoil: DrawbackData = DrawbackData.new()
	spoil.kind = DrawbackData.Kind.SPOIL
	jammer.drawbacks = [jam, spoil]
	_set_slot(screen, 0, shovel)
	_set_slot(screen, 1, jammer)
	_set_slot(screen, 2, BattleFixture.strike())
	var m: Unit = b.spawn_monster(BattleFixture.enemy(30), _free_beside(b, u.hex))
	# Shovel: the target hex, and Enrage on a target that survives.
	screen.press_slot(0)
	board_hover(screen, m.hex)
	screen.run_ticks(0)
	assert_eq(screen.board.area_hexes, [m.hex] as Array[Vector2i], "hit hexes from aim_preview")
	assert_eq(screen.board.danger_hexes, screen.preview.friendly_hexes)
	var row: Label = screen.hud.drawback_box.find_child("Drawback_enrage", true, false) as Label
	assert_not_null(row, "Enrage line shown while aiming")
	assert_eq(row.text, b.aim_preview(u, 0, m.hex).drawbacks[0].text, "text comes from the core")
	assert_string_contains(row.text, "survives")
	screen.cancel()
	screen.run_ticks(0)
	assert_eq(screen.hud.drawback_box.get_child_count(), 0, "nothing aimed, no preview")
	# Jam and Spoil: the slot that would lock and the face that would go.
	var face: Face = b.give_face(u, Face.Kind.WARD)
	screen.press_slot(1)
	board_hover(screen, m.hex)
	screen.run_ticks(0)
	assert_eq(screen.hud.slots[2].jam_preview, 2.0, "slot 3 shows the Jam")
	var spoiled: bool = false
	for fv: FaceView in screen.hud.faces:
		if fv.visible and fv.uid == face.uid:
			spoiled = fv.spoiled
	assert_true(spoiled, "the Tray marks the face Spoil would take")
	assert_not_null(screen.hud.drawback_box.find_child("Drawback_jam", true, false))
	assert_not_null(screen.hud.drawback_box.find_child("Drawback_spoil", true, false))
	screen.cancel()


func test_kick_landing_is_previewed_on_the_board() -> void:
	var screen: FightScreen = _fight("stoker")
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	# Kick is no longer on any card; the preview code is still there.
	var sluice: CardData = (load("res://data/cards/open_the_sluice.tres") as CardData).duplicate() as CardData
	var kick_drawback: DrawbackData = DrawbackData.new()
	kick_drawback.kind = DrawbackData.Kind.KICK
	kick_drawback.amount = 1
	sluice.drawbacks = [kick_drawback] as Array[DrawbackData]
	_set_slot(screen, 0, sluice)
	var d: int = -1
	for k: int in 6:
		var front: Vector2i = u.hex + HexCoord.DIRECTIONS[k]
		var back: Vector2i = u.hex + HexCoord.DIRECTIONS[(k + 3) % 6]
		if not b.board.is_solid(front) and b.board.cell(back) == Board.Cell.STREET and b.board.unit_at(back) == null:
			d = k
			break
	assert_gt(d, -1, "a direction with room behind")
	screen.press_slot(0)
	board_hover(screen, u.hex + HexCoord.DIRECTIONS[d])
	screen.run_ticks(0)
	var kick: AimPreview.DrawbackCost = screen.preview.cost_of(DrawbackData.Kind.KICK)
	assert_not_null(kick)
	assert_eq(screen.board.kick_path, kick.kick_path)
	assert_eq(screen.board.kick_path.back(), u.hex + HexCoord.DIRECTIONS[(d + 3) % 6], "lands straight behind")
	screen.cancel()
	screen.run_ticks(0)
	assert_true(screen.board.kick_path.is_empty(), "cleared on cancel")


func test_skid_path_setting_reaches_the_board() -> void:
	var screen: FightScreen = _fight("stoker")
	screen.run_ticks(0)
	assert_true(screen.board.show_skid_paths, "on by default")
	assert_true(app.settings.set_value("gameplay", "skid_path_previews", false))
	screen.run_ticks(0)
	assert_false(screen.board.show_skid_paths, "the checkbox hides the overlay")
	assert_true(app.settings.set_value("gameplay", "skid_path_previews", true))
	screen.run_ticks(0)
	assert_true(screen.board.show_skid_paths, "turning it back on shows the overlay")


func board_hover(screen: FightScreen, h: Vector2i) -> void:
	screen.board.set_hover(h, true)


## Dread telegraphs and guard icons draw with the art and, without it, as
## shapes; the screen reacts to the Dread and guard events.
func test_dread_telegraph_and_guards_show_with_and_without_art() -> void:
	for art: bool in [true, false]:
		AssetLookup.enabled = art
		var screen: FightScreen = _fight("stoker")
		screen.run_ticks(2)
		var b: Battle = screen.session.battle
		var u: Unit = b.unit(screen.session.hero_id)
		var hexes: Array[Vector2i] = []
		# No intent is Dread in the data any more; the Dread view code is still there.
		var surge: IntentData = b.rules.surge_intent.duplicate() as IntentData
		surge.dread = true
		for o: Vector2i in surge.offsets:
			hexes.append(u.hex + o)
		b._declare(null, surge, 0, hexes, false)
		var m: Unit = b.monsters()[0]
		b._raise_riposte(m, load("res://data/guards/riposte_unreached.tres") as GuardData)
		m.shell = 3
		screen.run_ticks(1)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_eq(b.dread_on(u).size(), 1)
		assert_true(screen.sounds_played.has("dread_warn"), "low drum on declare")
		var v: UnitView = screen.board.view_of(m.id)
		assert_true(v.riposte, "Riposte icon over the monster")
		assert_eq(v.shell, 3, "shell number over the monster")
		assert_true(screen._describe(m).contains("Riposte"))
		app.pop()
	AssetLookup.enabled = true
