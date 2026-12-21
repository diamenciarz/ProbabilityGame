extends GutTest
## Road at Dusk party and dusk polish (onboarding.md 4 and 5): heckle bubbles
## over enemies that keep off telegraphs, Free look and the shoulder buttons
## while watching, and the dusk vignette before a later night's intro.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func after_all() -> void:
	Fixture.clean()


func _app() -> MenuApp:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	return app


# --- Heckle bubbles -----------------------------------------------------------

const AREA: Rect2 = Rect2(0, 0, 1280, 720)
const BUBBLE: Vector2 = Vector2(160, 40)
const ICON: Vector2 = Vector2(36, 30)


func test_a_bubble_sits_above_its_enemy_when_clear() -> void:
	var at: Vector2 = Vector2(640, 360)
	var spot: Dictionary = HeckleBubble.place(at, 30.0, BUBBLE, ICON, 8.0, [], AREA)
	assert_eq(spot["spot"], HeckleBubble.Spot.ABOVE)
	assert_false(spot["shrunk"])
	var r: Rect2 = spot["rect"]
	assert_eq(r.size, BUBBLE)
	assert_lt(r.end.y, at.y - 30.0, "clear of the body")


func test_a_bubble_moves_off_a_telegraph_to_the_next_clear_side() -> void:
	var at: Vector2 = Vector2(640, 360)
	var above: Rect2 = HeckleBubble.rect_on(HeckleBubble.Spot.ABOVE, at, 30.0, BUBBLE, 8.0)
	var blocked: Array[Rect2] = [above.grow(-4)]
	var spot: Dictionary = HeckleBubble.place(at, 30.0, BUBBLE, ICON, 8.0, blocked, AREA)
	assert_eq(spot["spot"], HeckleBubble.Spot.RIGHT)
	assert_false((spot["rect"] as Rect2).intersects(blocked[0]))


func test_a_bubble_with_no_clear_side_shrinks_to_an_icon() -> void:
	var at: Vector2 = Vector2(640, 360)
	# Telegraphs above and below leave a strip too thin for the full bubble.
	var blocked: Array[Rect2] = [Rect2(0, 0, 1280, 300), Rect2(0, 375, 1280, 345)]
	var spot: Dictionary = HeckleBubble.place(at, 10.0, Vector2(160, 60), Vector2(36, 18), 2.0, blocked, AREA)
	assert_true(spot["shrunk"])
	for b: Rect2 in blocked:
		assert_false((spot["rect"] as Rect2).intersects(b))


func test_a_bubble_stays_on_screen() -> void:
	var spot: Dictionary = HeckleBubble.place(Vector2(640, 20), 30.0, BUBBLE, ICON, 8.0, [], AREA)
	assert_ne(spot["spot"], HeckleBubble.Spot.ABOVE, "no room above the top edge")
	assert_true(AREA.encloses(spot["rect"]))


func test_the_shipped_style_loads_and_has_a_frame() -> void:
	var style: HeckleBubbleStyle = load(HeckleBubbleStyle.PATH) as HeckleBubbleStyle
	assert_not_null(style)
	assert_not_null(style.panel)
	assert_not_null(style.icon_panel)


func _layer(units: Dictionary, blocked: Array[Rect2]) -> HeckleLayer:
	var layer: HeckleLayer = HeckleLayer.new()
	layer.setup(func(id: int) -> Variant: return units.get(id, null), func() -> Array[Rect2]: return blocked, func() -> float: return 100.0)
	add_child_autofree(layer)
	layer.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.size = AREA.size
	return layer


func test_the_layer_shows_one_bubble_per_watcher_tagged_in_their_ring() -> void:
	var units: Dictionary = {7: Vector2(400, 400), 8: Vector2(800, 400)}
	var layer: HeckleLayer = _layer(units, [])
	var ring: Color = FightPalette.PLAYER_RINGS[2]
	assert_true(layer.add(2, 7, "We waited up.", ring, 4.0))
	assert_true(layer.add(3, 8, "Come down to the water.", FightPalette.PLAYER_RINGS[3], 4.0))
	assert_eq(layer.bubbles.size(), 2)
	assert_eq(layer.bubbles[0].tag.color, ring)
	assert_eq(layer.bubbles[0].text_label.text, "We waited up.")
	assert_true(layer.add(2, 8, "Second line.", ring, 4.0))
	assert_eq(layer.bubbles.size(), 2, "a watcher's new line replaces their last")
	assert_false(layer.add(2, 99, "Nobody there.", ring, 4.0), "no bubble for an enemy that is gone")


func test_bubbles_follow_keep_clear_and_go() -> void:
	var units: Dictionary = {7: Vector2(400, 400)}
	var tele: Rect2 = Rect2(300, 250, 200, 100)
	var layer: HeckleLayer = _layer(units, [tele])
	layer.add(2, 7, "Mind the toll.", Color.WHITE, 4.0)
	var b: HeckleBubble = layer.bubbles[0]
	assert_false(b.get_rect().intersects(tele), "off the telegraph")
	units[7] = Vector2(700, 500)
	layer.layout()
	assert_true(b.get_rect().get_center().distance_to(Vector2(700, 500)) < 250.0, "follows its enemy")
	layer._process(4.1)
	assert_eq(layer.bubbles.size(), 0, "gone after its time")
	layer.add(2, 7, "Again.", Color.WHITE, 4.0)
	units.erase(7)
	layer.layout()
	assert_eq(layer.bubbles.size(), 0, "gone with its enemy")


func test_the_fight_screen_gives_enemy_anchors_and_blocked_telegraphs() -> void:
	_app()
	app.session.quick_fight = true
	var class_data: ClassData = load(FightRunner.CLASS_DIR.path_join("kitchen_witch.tres")) as ClassData
	var screen: FightScreen = app.push(&"fight", {"class_data": class_data, "seed": 7}) as FightScreen
	var b: Battle = screen.session.battle
	for i: int in 40:
		if not b.intents.is_empty():
			break
		screen.run_ticks(15)
	var monster: Unit = null
	for u: Unit in b.units:
		if u.kind == Unit.Kind.MONSTER and u.alive:
			monster = u
	assert_not_null(monster)
	assert_typeof(screen.heckle_anchor(monster.id), TYPE_VECTOR2)
	assert_null(screen.heckle_anchor(999999))
	assert_gt(screen.hex_screen_width(), 0.0)
	assert_false(b.intents.is_empty())
	assert_false(screen.heckle_blocked().is_empty(), "telegraphs and intent glyphs are blocked")


# --- Watching: shoulder buttons and Free look ---------------------------------

func test_shoulder_buttons_cycle_through_the_walkers() -> void:
	var p: PartyRoad = PartyRoad.new()
	p.join(1, 11, 0.0)
	p.join(2, 5, 0.0)
	p.join(3, 0, 0.0)
	p.join(4, 6, 0.0)
	assert_eq(p.watchable_for(3), [1, 2, 4] as Array[int])
	assert_eq(p.next_walker(3, 0, 1), 1)
	assert_eq(p.next_walker(3, 0, -1), 4)
	assert_eq(p.next_walker(3, 2, 1), 4)
	assert_eq(p.next_walker(3, 4, 1), 1, "wraps round")
	assert_eq(p.next_walker(3, 1, -1), 4)
	assert_eq(p.watchable_for(1), [2, 4] as Array[int], "never yourself")
	assert_eq(PartyRoad.new().next_walker(3, 0, 1), 0)


func test_free_look_pans_the_street_and_snaps_back() -> void:
	var panel: WatchPanel = WatchPanel.new()
	panel.board = Control.new()
	panel.add_child(panel.board)
	add_child_autofree(panel)
	panel.pan_look(Vector2(30, -10))
	assert_eq(panel.look_offset, Vector2(30, -10))
	panel.pan_look(Vector2(5000, 0))
	assert_almost_eq(panel.look_offset.length(), WatchPanel.LOOK_MAX, 0.01, "capped")
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	panel.snap_back()
	panel._on_board_input(press)
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.relative = Vector2(12, 8)
	panel._on_board_input(drag)
	assert_eq(panel.look_offset, Vector2(12, 8), "right drag pans")
	press = press.duplicate() as InputEventMouseButton
	press.pressed = false
	panel._on_board_input(press)
	assert_eq(panel.look_offset, Vector2.ZERO, "release snaps back")


# --- Dusk vignette -------------------------------------------------------------

func test_nights_two_to_five_have_a_dusk_vignette_at_their_meeting_spot() -> void:
	assert_null(DuskVignetteData.for_night(1), "Night 1 opens with the roads instead")
	for n: int in range(2, 6):
		var d: DuskVignetteData = DuskVignetteData.for_night(n)
		assert_not_null(d, "Night %d" % n)
		assert_eq(d.night, n)
		assert_eq(d.meeting_spot, RoadData.MEETING_SPOTS[n - 1])
		assert_almost_eq(d.seconds_per_shot(3) * 4.0, d.total_seconds, 0.001)
		assert_string_contains(d.caption_for(&"stoker", "Stoker"), "Stoker")


func test_a_later_night_intro_opens_with_the_dusk_vignette() -> void:
	_app()
	app.session.chosen_class = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	app.session.night = 2
	app.push(&"story_intro", {"night": 2})
	await wait_process_frames(2)
	assert_eq(app.top().name, "dusk_vignette")
	var dusk: MenuScreen = app.top()
	dusk.set(&"auto_advance", false)
	assert_eq(dusk.call(&"shot_count"), 2, "the Stoker's shot, then the party together")
	assert_string_contains((dusk.find_child("Caption", true, false) as Label).text, "Stoker")
	dusk.call(&"advance")
	assert_eq((dusk.find_child("Caption", true, false) as Label).text, RoadData.MEETING_SPOTS[1])
	dusk.call(&"advance")
	assert_eq(app.top().name, "story_intro", "the intro goes on after the vignette")


func test_the_dusk_vignette_turns_by_itself_and_night_one_has_none() -> void:
	_app()
	app.session.chosen_class = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	app.push(&"story_intro", {"night": 3})
	await wait_process_frames(2)
	var dusk: MenuScreen = app.top()
	assert_eq(dusk.name, "dusk_vignette")
	dusk._process(float(dusk.get(&"seconds_left")) + 0.01)
	assert_eq(dusk.get(&"index"), 1)
	dusk._process(30.0)
	assert_eq(app.top().name, "story_intro")
	app.pop()
	app.push(&"story_intro", {"night": 1})
	await wait_process_frames(2)
	assert_eq(app.top().name, "story_intro")


func test_the_painted_bubble_points_at_its_enemy_and_mirrors_on_the_left() -> void:
	AssetLookup.enabled = true
	var units: Dictionary = {7: Vector2(640, 400)}
	var blocked: Array[Rect2] = []
	var layer: HeckleLayer = _layer(units, blocked)
	layer.add(2, 7, "Come down to the water.", Color.WHITE, 4.0)
	var b: HeckleBubble = layer.bubbles[0]
	assert_not_null(AssetLookup.heckle_bubble(), "the painted bubble ships")
	assert_eq(b.spot, HeckleBubble.Spot.ABOVE)
	assert_almost_eq(b.position.x + b.tip_x(), 640.0, 1.0, "the pointer is over the enemy")
	assert_almost_eq(b.tip_x(), AssetLookup.HECKLE_BUBBLE_TIP.x * 0.5, 0.01)
	# Telegraphs above and to the right: the bubble goes left, mirrored.
	blocked.append(Rect2(0, 0, 1280, 380))
	blocked.append(Rect2(660, 0, 620, 720))
	layer.layout()
	assert_eq(b.spot, HeckleBubble.Spot.LEFT)
	assert_lt(b.get_rect().end.x, 640.0)
	assert_eq(b._flip(), Vector2(-1, 1))
