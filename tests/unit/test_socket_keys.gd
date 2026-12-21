extends GutTest
## Fight screen: with a card selected Space (class dice) and Q to R (bags 1 to 4)
## put a face into the card's open sockets; Esc gives them back. With no card
## selected the keys keep their old meaning (docs/ui/hud.md, core rules 5.5).

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	AssetLookup.enabled = true
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	UiInput.apply_bindings({})


func after_each() -> void:
	UiInput.apply_bindings({})


func after_all() -> void:
	Fixture.clean()


func _fight() -> FightScreen:
	app.session.quick_fight = true
	var class_data: ClassData = load(FightRunner.CLASS_DIR.path_join("kitchen_witch.tres")) as ClassData
	return app.push(&"fight", {"class_data": class_data, "seed": 7}) as FightScreen


func _press(screen: FightScreen, key: Key) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	screen._input(ev)


## A slot that takes a pick (so it can be selected) with a group whose face fits one of its sockets.
func _find(screen: FightScreen) -> Dictionary:
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	for tries: int in 40:
		for slot: int in u.hero.hand.slots.size():
			var t: CardTargeting = b.card_targeting(u, slot)
			if t.card == null or not t.reason.is_empty() or t.pick == CardTargeting.Pick.NONE:
				continue
			for gid: StringName in u.hero.dice_group_ids():
				if b.socket_pick(u, slot, gid).reason.is_empty():
					return {"slot": slot, "group": gid}
		screen.run_ticks(15)
	return {}


func _key_of(group: StringName, u: Unit) -> Key:
	if group == ClassData.CLASS_DICE_GROUP:
		return KEY_SPACE
	return UiInput.DICE_KEYS[u.hero.bag_ids().find(group)]


func test_dice_key_with_a_card_selected_sockets_a_face_and_esc_returns_it() -> void:
	var screen: FightScreen = _fight()
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	var found: Dictionary = _find(screen)
	assert_false(found.is_empty(), "a card and a face that fit")
	var slot: int = int(found["slot"])
	var group: StringName = found["group"]
	screen.press_slot(slot)
	assert_eq(screen.mode, FightScreen.Mode.CARD)
	var tray_before: int = u.hero.tray.size()
	_press(screen, _key_of(group, u))
	screen.run_ticks(1)
	assert_eq(u.hero.socket_slot, slot, "the face went into the selected card")
	assert_eq(u.hero.socketed_count(), 1)
	assert_eq(u.hero.tray.size(), tray_before - 1)
	assert_true(screen.hud.sockets_drawn(), "the drawn socket shows the fill, not a hint line")
	var ev: InputEventAction = InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	screen._input(ev)
	screen.run_ticks(1)
	assert_eq(screen.mode, FightScreen.Mode.IDLE)
	assert_eq(u.hero.socketed_count(), 0, "Esc sent the face back")
	assert_eq(u.hero.tray.size(), tray_before)
	assert_eq(b.check_command(BattleCommand.unsocket(b.tick, u.id)), "nothing socketed")


func test_right_click_cancel_also_returns_the_faces() -> void:
	var screen: FightScreen = _fight()
	var u: Unit = screen.session.hero()
	var found: Dictionary = _find(screen)
	screen.press_slot(int(found["slot"]))
	screen.press_dice_key(found["group"])
	screen.run_ticks(1)
	assert_eq(u.hero.socketed_count(), 1)
	screen.cancel()
	screen.run_ticks(1)
	assert_eq(u.hero.socketed_count(), 0)


func test_a_key_with_no_card_selected_keeps_its_old_meaning() -> void:
	var screen: FightScreen = _fight()
	var u: Unit = screen.session.hero()
	screen.run_ticks(30)
	var tray: int = u.hero.tray.size()
	_press(screen, KEY_SPACE)
	screen.run_ticks(1)
	assert_eq(screen.mode, FightScreen.Mode.IDLE)
	assert_eq(u.hero.socketed_count(), 0)
	assert_eq(u.hero.tray.size(), tray, "nothing moved")
	assert_string_contains(screen.hud.hint.text.to_lower(), "roll themselves", "Space is still the roll key, which the core refuses while dice roll themselves")


func test_a_face_no_socket_reads_gives_feedback_and_costs_nothing() -> void:
	var screen: FightScreen = _fight()
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	screen.run_ticks(30)
	var slot: int = -1
	for i: int in u.hero.hand.slots.size():
		var t: CardTargeting = b.card_targeting(u, i)
		if t.card != null and t.reason.is_empty() and t.pick != CardTargeting.Pick.NONE:
			slot = i
			break
	assert_gt(slot, -1)
	screen.press_slot(slot)
	# Fill every socket the card has with whatever fits, then press again.
	var guard: int = 0
	while guard < 12:
		guard += 1
		var sent: bool = false
		for gid: StringName in u.hero.dice_group_ids():
			if b.socket_pick(u, slot, gid).reason.is_empty():
				screen.press_dice_key(gid)
				screen.run_ticks(1)
				sent = true
		if not sent:
			break
	var held: int = u.hero.socketed_count()
	var tray: int = u.hero.tray.size()
	var hash_before: String = BattleStateHash.of(b)
	for gid: StringName in u.hero.dice_group_ids():
		if not b.socket_pick(u, slot, gid).reason.is_empty():
			screen.press_dice_key(gid)
			assert_ne(screen.hud.hint.text, "", "the refusal is explained")
	assert_eq(u.hero.socketed_count(), held)
	assert_eq(u.hero.tray.size(), tray)
	assert_eq(BattleStateHash.of(b), hash_before, "a refused key costs nothing")
	assert_eq(screen.mode, FightScreen.Mode.CARD, "still selected")


## A ready card that can be aimed, with a class-dice face in the Tray that
## fits one of its sockets. The face is put there by hand, so the test does
## not depend on what the class dice roll for this seed.
func _class_face_slot(screen: FightScreen) -> int:
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	var group: StringName = ClassData.CLASS_DICE_GROUP
	for tries: int in 40:
		for slot: int in u.hero.hand.slots.size():
			var t: CardTargeting = b.card_targeting(u, slot)
			if t.card == null or not t.reason.is_empty() or t.pick == CardTargeting.Pick.NONE or t.card.sockets.is_empty():
				continue
			if b.socket_pick(u, slot, group).reason.is_empty():
				return slot
			for symbol: StringName in Face.ALL:
				var f: Face = Face.of(symbol, 2 if Face.COMMONS.has(symbol) else 1)
				f.source_group = group
				f.uid = b._next_uid
				b._next_uid += 1
				f.added_tick = b.tick
				u.hero.tray.append(f)
				if b.socket_pick(u, slot, group).reason.is_empty():
					return slot
				u.hero.tray.erase(f)
		screen.run_ticks(15)
	return -1


func test_keys_follow_the_rebinding() -> void:
	var screen: FightScreen = _fight()
	var u: Unit = screen.session.hero()
	var slot: int = _class_face_slot(screen)
	assert_gt(slot, -1, "a card with a class-dice face that fits")
	UiInput.apply_bindings({"dice_class": ["key:%d:0" % KEY_X]})
	screen.press_slot(slot)
	_press(screen, KEY_SPACE)
	screen.run_ticks(1)
	assert_eq(u.hero.socketed_count(), 0, "Space is no longer the class dice")
	_press(screen, KEY_X)
	screen.run_ticks(1)
	assert_eq(u.hero.socketed_count(), 1, "the rebound key sockets the face")
