extends GutTest
## The table HUD shows sim faces, does not touch the sim, and the trays
## do not overlap the hand.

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
	BF.act(battle, BattleCommand.roll(battle.tick, hero.id, &"class_dice"))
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
	BF.act(battle, BattleCommand.roll(battle.tick, hero.id, &"satchel"))
	var ev: BattleEvent = BF.last_of(battle, BattleEvent.Type.DICE_ROLLED)
	var state: int = battle.rng.get_state()
	var hash: String = BattleStateHash.of(battle)
	hud.start_roll(ev.key, ev.detail.split(","))
	hud.advance_presentation(0.2)
	hud.advance_presentation(0.3)
	assert_eq(battle.rng.get_state(), state)
	assert_eq(BattleStateHash.of(battle), hash)
	assert_eq(hud.landed_tokens(&"satchel"), ev.detail.split(","))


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


func test_layout_has_no_overlaps_at_720p_or_1080p() -> void:
	await _assert_layout(Vector2(1280, 720))
	await _assert_layout(Vector2(1920, 1080))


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


func _assert_layout(viewport: Vector2) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(viewport)
	var host := Control.new()
	host.size = viewport
	host.custom_minimum_size = viewport
	vp.add_child(host)
	add_child_autofree(vp)
	var cls: ClassData = load("res://data/classes/bellringer.tres") as ClassData
	var classes: Array[ClassData] = [cls]
	var battle: Battle = BF.make(classes)
	var hud := FightHud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(hud)
	hud.build(battle, battle.heroes()[0], CodexIndex.new())
	# Full-rect anchors compute size from the parent. Pin the HUD to the
	# viewport size directly so the layout pass has a real rectangle.
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.position = Vector2.ZERO
	hud.layout_for(viewport)
	await get_tree().process_frame
	await get_tree().process_frame
	var columns: Array[Control] = [
		hud.dice_column, hud.face_column, hud.hand_column,
	]
	_no_overlap(columns, "columns %s" % viewport)
	var tray_roots: Array[Control] = []
	for tray: FightHud.DiceTray in hud.trays:
		tray_roots.append(tray.root)
		var dice: Array[Control] = []
		for die: DieView in tray.dice:
			dice.append(die)
		_no_overlap(dice, "dice %s %s" % [tray.id, viewport])
	_no_overlap(tray_roots, "trays %s" % viewport)
	var slot_nodes: Array[Control] = []
	for slot: SlotView in hud.slots:
		slot_nodes.append(slot)
	_no_overlap(slot_nodes, "cards %s" % viewport)
	var table_rect: Rect2 = hud.table.get_global_rect()
	for node: Control in columns:
		var rect: Rect2 = node.get_global_rect()
		assert_gt(rect.size.x, 1.0, "%s has width at %s" % [node.name, viewport])
		assert_gt(rect.size.y, 1.0, "%s has height at %s" % [node.name, viewport])
		assert_true(table_rect.grow(2.0).encloses(rect), "%s inside the table at %s (%s vs %s)" % [node.name, viewport, rect, table_rect])
	var hud_rect: Rect2 = hud.get_global_rect().grow(2.0)
	for node_name: String in ["Table", "HeroPanel", "BellDial", "HelpKeys", "Hint"]:
		var node: Control = hud.find_child(node_name, true, false) as Control
		assert_not_null(node, node_name)
		assert_true(hud_rect.encloses(node.get_global_rect()), "%s inside the HUD at %s" % [node_name, viewport])
	var separated: Array[Control] = [
		hud.find_child("Table", true, false),
		hud.find_child("HeroPanel", true, false),
		hud.find_child("BellDial", true, false),
		hud.find_child("HelpKeys", true, false),
		hud.hint,
	]
	_no_overlap(separated, "bands %s" % viewport)


func _no_overlap(nodes: Array[Control], tag: String) -> void:
	for i: int in nodes.size():
		for j: int in range(i + 1, nodes.size()):
			var hit: Rect2 = nodes[i].get_global_rect().intersection(nodes[j].get_global_rect())
			assert_false(hit.size.x > 1.0 and hit.size.y > 1.0, "%s: %s overlaps %s (%s)" % [tag, nodes[i].name, nodes[j].name, hit])
