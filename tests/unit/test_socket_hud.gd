extends GutTest
## The fight HUD draws the selected card's sockets (art guide section 31): one
## per card socket, by type, empty, valid, invalid or filled, read from the
## host's socketed faces. A fill plays the effect and click, a refusal the
## knock, Esc empties them, and missing art falls back to the old text hint.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	AssetLookup.enabled = true
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	UiInput.apply_bindings({})


func after_each() -> void:
	AssetLookup.enabled = true
	UiInput.apply_bindings({})


func after_all() -> void:
	Fixture.clean()


func _fight() -> FightScreen:
	app.session.quick_fight = true
	var class_data: ClassData = load(FightRunner.CLASS_DIR.path_join("kitchen_witch.tres")) as ClassData
	return app.push(&"fight", {"class_data": class_data, "seed": 7}) as FightScreen


## A slot that can be selected and a group with a face that fits one socket.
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


func _selected() -> Array:
	var screen: FightScreen = _fight()
	var found: Dictionary = _find(screen)
	assert_false(found.is_empty(), "a card and a face that fit")
	screen.press_slot(int(found["slot"]))
	screen.run_ticks(1)
	return [screen, int(found["slot"]), found["group"]]


func test_selected_card_shows_one_socket_per_slot_with_needs_badges() -> void:
	var sel: Array = _selected()
	var screen: FightScreen = sel[0]
	var card: CardData = screen.session.hero().hero.hand.slots[sel[1]]
	var rail: SocketRail = screen.hud.socket_rail
	assert_true(screen.hud.sockets_drawn(), "the rail is drawn")
	assert_true(rail.has_node("Parts/Rail"), "the rail bar")
	assert_eq(screen.hud.socket_states.size(), card.sockets.size())
	for i: int in card.sockets.size():
		assert_eq(rail.state_of(i), "empty", "socket %d starts empty" % i)
		assert_eq(rail.has_needs_badge(i), card.sockets[i].required, "needs badge on socket %d" % i)
		var tex: TextureRect = rail.get_node("Parts/Socket%d" % i) as TextureRect
		assert_eq(tex.texture, AssetLookup.socket(FightHud.socket_art_type(card.sockets[i].kind), "empty"), "socket %d art" % i)
	screen.cancel()
	screen.run_ticks(1)
	assert_false(screen.hud.sockets_drawn(), "nothing is drawn once the card is deselected")


func test_valid_and_invalid_follow_the_hovered_face() -> void:
	var sel: Array = _selected()
	var screen: FightScreen = sel[0]
	var b: Battle = screen.session.battle
	var h: HeroState = screen.session.hero().hero
	var card: CardData = h.hand.slots[sel[1]]
	assert_gt(h.tray.size(), 0, "a face in the Tray")
	var f: Face = h.tray[0]
	screen.hud.hovered_face = f.uid
	screen.run_ticks(1)
	for i: int in card.sockets.size():
		var want: String = "valid" if b._cards._face_fits(f, card.sockets[i]) else "invalid"
		assert_eq(screen.hud.socket_rail.state_of(i), want, "socket %d reads the hovered face" % i)
	screen.hud.hovered_face = -1
	screen.run_ticks(1)
	assert_eq(screen.hud.socket_states, _all("empty", card.sockets.size()), "empty again off the face")


func test_fill_plays_effect_and_click_and_cancel_empties() -> void:
	var sel: Array = _selected()
	var screen: FightScreen = sel[0]
	var h: HeroState = screen.session.hero().hero
	var card: CardData = h.hand.slots[sel[1]]
	var hud: FightHud = screen.hud
	screen.press_dice_key(sel[2])
	screen.run_ticks(1)
	var at: int = -1
	for i: int in h.socketed.size():
		if h.socketed[i] != null:
			at = i
	assert_gt(at, -1, "the host socketed a face")
	assert_eq(hud.socket_rail.state_of(at), "filled")
	assert_not_null(hud.socket_rail.get_node_or_null("Parts/Face%d" % at), "the face icon sits on it")
	assert_false(hud.socket_rail.has_needs_badge(at), "a filled socket drops its badge")
	assert_eq(hud.socket_rail.fx_played, 1, "fill effect")
	assert_eq(hud.socket_sounds, ["fill"] as Array[String], "fill click")
	assert_eq(hud.socket_rail.get_node("Effects").get_child_count(), 1)
	screen.cancel()
	screen.run_ticks(1)
	assert_eq(h.socketed_count(), 0)
	screen.press_slot(sel[1])
	screen.run_ticks(1)
	assert_eq(hud.socket_states, _all("empty", card.sockets.size()), "Esc left every socket empty")


func test_refused_key_plays_the_knock_and_flashes_invalid() -> void:
	var sel: Array = _selected()
	var screen: FightScreen = sel[0]
	var h: HeroState = screen.session.hero().hero
	var card: CardData = h.hand.slots[sel[1]]
	var hud: FightHud = screen.hud
	for tries: int in card.sockets.size() + 2:
		screen.press_dice_key(sel[2])
		screen.run_ticks(1)
		if hud.socket_sounds.has("reject"):
			break
	assert_true(hud.socket_sounds.has("reject"), "a key that adds nothing knocks")
	var open: int = -1
	for i: int in card.sockets.size():
		if hud.socket_rail.state_of(i) != "filled":
			open = i
	if open >= 0:
		assert_eq(hud.socket_rail.state_of(open), "invalid", "open sockets flash invalid")
		hud.update_from(screen.session, sel[1], false, -1, 0.4)
		assert_ne(hud.socket_rail.state_of(open), "invalid", "the flash ends after 0.3 s")


func test_missing_art_falls_back_to_the_text_hint_without_errors() -> void:
	var sel: Array = _selected()
	var screen: FightScreen = sel[0]
	AssetLookup.enabled = false
	screen.run_ticks(1)
	assert_false(screen.hud.sockets_drawn(), "no art, no rail")
	screen.press_dice_key(sel[2])
	screen.run_ticks(1)
	assert_string_contains(screen.hud.hint.text, "goes in", "the old hint line")
	screen.hud.socket_filled(0)
	screen.hud.socket_rejected()
	assert_eq(screen.hud.socket_sounds.size(), 0, "no sound files, no sounds")
	assert_eq(screen.hud.socket_rail.fx_played, 0, "no effect file, no effect")


func _all(state: String, n: int) -> Array[String]:
	var out: Array[String] = []
	for i: int in n:
		out.append(state)
	return out
