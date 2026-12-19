extends GutTest
## The table HUD shows sim faces and does not touch the sim. Layout is in
## test_hud_layout.gd.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const BF: GDScript = preload("res://tests/helpers/battle_fixture.gd")


func before_each() -> void:
	UiInput.setup()


func after_all() -> void:
	Fixture.clean()


func test_landed_faces_match_the_sim_and_are_readable_at_once() -> void:
	var built: Array = _hud_for("stoker")
	var hud: FightHud = built[0]
	var battle: Battle = built[1]
	var hero: Unit = battle.heroes()[0]
	BF.roll(battle, battle.unit(hero.id), &"class_dice")
	var ev: BattleEvent = BF.last_of(battle, BattleEvent.Type.DICE_ROLLED)
	assert_not_null(ev)
	assert_eq(ev.key, &"class_dice")
	var labels: PackedStringArray = ev.detail.split(",")
	var seconds: float = hud._config.tumble_seconds
	assert_almost_eq(seconds, 0.5, 0.001)
	hud.start_roll(ev.key, labels)
	hud.advance_presentation(seconds * 0.5)
	assert_false(hud.roll_readable(&"class_dice"), "still tumbling at half time")
	hud.advance_presentation(seconds * 0.5)
	assert_true(hud.roll_readable(&"class_dice"), "readable on the frame it lands")
	assert_eq(hud.landed_tokens(&"class_dice"), labels)
	for die: DieView in hud._tray(&"class_dice").dice:
		if die.result_token.is_empty():
			continue
		assert_eq(die.rotation, 0.0, "no settle rotation")
		assert_true(die.scale.is_equal_approx(Vector2.ONE), "no settle scale")
		if die.result_token.is_valid_int():
			assert_eq(die.caption(), die.result_token)


func test_shown_faces_are_the_given_labels() -> void:
	var built: Array = _hud_for("stoker")
	var hud: FightHud = built[0]
	var battle: Battle = built[1]
	var host_labels: PackedStringArray = PackedStringArray(["4", "ward", "crack"])
	var state: int = battle.rng.get_state()
	var hash: String = BattleStateHash.of(battle)
	hud.start_roll(&"class_dice", host_labels)
	hud.advance_presentation(hud._config.tumble_seconds)
	assert_eq(hud.landed_tokens(&"class_dice"), host_labels)
	assert_eq(battle.rng.get_state(), state, "showing a roll does not use the sim RNG")
	assert_eq(BattleStateHash.of(battle), hash, "showing a roll does not change the battle")


func test_tumble_does_not_change_rng_or_state() -> void:
	var built: Array = _hud_for("kitchen_witch")
	var hud: FightHud = built[0]
	var battle: Battle = built[1]
	var hero: Unit = battle.heroes()[0]
	BF.roll(battle, battle.unit(hero.id), &"satchel")
	var ev: BattleEvent = BF.last_of(battle, BattleEvent.Type.DICE_ROLLED)
	var state: int = battle.rng.get_state()
	var hash: String = BattleStateHash.of(battle)
	hud.start_roll(ev.key, ev.detail.split(","))
	hud.advance_presentation(0.2)
	hud.advance_presentation(0.3)
	assert_eq(battle.rng.get_state(), state)
	assert_eq(BattleStateHash.of(battle), hash)
	assert_eq(hud.landed_tokens(&"satchel"), ev.detail.split(","))


func test_used_dice_leave_the_bag_until_it_rolls_again() -> void:
	var built: Array = _hud_for("stoker")
	var hud: FightHud = built[0]
	var tray: FightHud.DiceTray = hud._tray(&"class_dice")
	var labels: PackedStringArray = PackedStringArray(["force", "ward"])
	hud.start_roll(&"class_dice", labels)
	hud.advance_presentation(hud._config.tumble_seconds * 0.5)
	hud._fit_pockets({})
	assert_true(tray.dice_row.visible, "dice show while they tumble")
	hud.advance_presentation(hud._config.tumble_seconds)
	hud._fit_pockets({&"class_dice": 2})
	assert_false(tray.dice_row.visible, "landed dice give way to their faces")
	assert_true(tray.face_row.visible)
	hud._fit_pockets({})
	assert_false(tray.dice_row.visible, "used dice do not come back before the next roll")
	hud.start_roll(&"class_dice", labels)
	hud._fit_pockets({})
	assert_true(tray.dice_row.visible, "the next roll brings every die back")


func test_docs_keys_are_bound_by_default() -> void:
	UiInput.apply_bindings({})
	assert_eq(_bound_key(UiInput.CLASS_DICE_ACTION), KEY_SPACE)
	var bag_keys: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R]
	for i: int in bag_keys.size():
		assert_eq(_bound_key(UiInput.dice_action(i)), bag_keys[i], "bag %d" % (i + 1))
	for i: int in 9:
		assert_eq(_bound_key(UiInput.hand_action(i)), (KEY_1 + i) as Key, "hand slot %d" % (i + 1))


func test_keys_roll_bags_and_ignore_cooling_groups() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.session.quick_fight = true
	var cls: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var screen: FightScreen = app.push(&"fight", {"class_data": cls, "seed": 3}) as FightScreen
	var hero: HeroState = screen.session.hero().hero
	# The keys roll only when dice wait for commands (auto-roll off).
	var manual: RulesData = screen.session.battle.rules.duplicate() as RulesData
	manual.auto_roll_dice = false
	screen.session.battle.rules = manual
	assert_eq(hero.bag_ids()[0], &"satchel")
	_press_key(screen, KEY_Q)
	screen.run_ticks(1)
	assert_false(hero.group(&"satchel").is_ready(), "Q rolls the first bag")
	assert_true(hero.group(&"class_dice").is_ready(), "Q leaves the class dice")
	var rolls: int = BF.events_of(screen.session.battle, BattleEvent.Type.DICE_ROLLED).size()
	_press_key(screen, KEY_Q)
	screen.run_ticks(1)
	assert_eq(BF.events_of(screen.session.battle, BattleEvent.Type.DICE_ROLLED).size(), rolls, "a cooling bag ignores its key")
	_press_key(screen, KEY_W)
	screen.run_ticks(1)
	assert_eq(BF.events_of(screen.session.battle, BattleEvent.Type.DICE_ROLLED).size(), rolls, "a bag the hero lacks does nothing")
	_press_key(screen, KEY_SPACE)
	screen.run_ticks(1)
	assert_false(hero.group(&"class_dice").is_ready(), "Space rolls the class dice")
	rolls = BF.events_of(screen.session.battle, BattleEvent.Type.DICE_ROLLED).size()
	_press_key(screen, KEY_SPACE)
	screen.run_ticks(1)
	assert_eq(BF.events_of(screen.session.battle, BattleEvent.Type.DICE_ROLLED).size(), rolls, "cooling class dice ignore Space")


func test_number_keys_select_cards_and_esc_cancels() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.session.quick_fight = true
	var cls: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var screen: FightScreen = app.push(&"fight", {"class_data": cls, "seed": 3}) as FightScreen
	var u: Unit = screen.session.hero()
	var aimed: int = -1
	for i: int in u.hero.hand.slots.size():
		var t: CardTargeting = screen.session.battle.card_targeting(u, i)
		if t.card != null and t.reason.is_empty() and t.pick != CardTargeting.Pick.NONE:
			aimed = i
			break
	if aimed < 0:
		pending("no aimed card ready in the opening hand")
		return
	_press_key(screen, (KEY_1 + aimed) as Key)
	assert_eq(screen.mode, FightScreen.Mode.CARD)
	assert_eq(screen.selected_slot, aimed)
	_press_key(screen, KEY_ESCAPE)
	assert_eq(screen.mode, FightScreen.Mode.IDLE, "Esc cancels the aim")
	var cooling: int = -1
	for i: int in u.hero.hand.slots.size():
		if screen.session.battle.card_targeting(u, i).reason == "cooldown":
			cooling = i
	if cooling >= 0:
		_press_key(screen, (KEY_1 + cooling) as Key)
		assert_eq(screen.mode, FightScreen.Mode.IDLE, "a cooling card ignores its key")


func _hud_for(class_id: String) -> Array:
	var cls: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
	var classes: Array[ClassData] = [cls]
	var battle: Battle = BF.make(classes)
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var hud := FightHud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(hud)
	hud.build(battle, battle.heroes()[0], CodexIndex.new())
	return [hud, battle]


func _press_key(screen: FightScreen, key: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = true
	screen._input(ev)


func _bound_key(action: StringName) -> Key:
	for ev: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = ev as InputEventKey
		if key != null:
			return key.physical_keycode
	return KEY_NONE
