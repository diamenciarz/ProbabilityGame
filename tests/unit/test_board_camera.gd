extends GutTest
## Wheel zoom stays inside the configured range and keeps the point under
## the cursor, edge pan obeys its toggle, and the free band stays inside
## the arena.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SETTINGS_PATH: String = "user://gut_board_camera.cfg"

var _view: Vector2 = Vector2(1920, 1080)
## Both axes share one fit zoom, and max zoom still leaves the free band
## smaller than the arena, so a pan in the middle has room to move.
var _arena: Rect2 = Rect2(Vector2.ZERO, Vector2(2628, 1000))


func after_each() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(SETTINGS_PATH)


func after_all() -> void:
	Fixture.clean()


func _rig() -> BoardCamera:
	var cam: BoardCamera = BoardCamera.new()
	cam.fit(_arena, _view)
	return cam


func test_zoom_config_orders_the_limits() -> void:
	assert_eq(BoardCamera.EDGE_MARGIN_PX, 16.0)
	assert_eq(BoardCamera.EDGE_PAN_SPEED, 720.0)
	assert_eq(BoardCamera.WHEEL_FACTOR, 1.12)
	assert_lt(BoardCamera.MIN_ZOOM_SCALE, BoardCamera.START_ZOOM_SCALE)
	assert_lt(BoardCamera.START_ZOOM_SCALE, 1.0)
	assert_gt(BoardCamera.MAX_ZOOM_SCALE, 1.0)
	var fresh: GameSettings = GameSettings.new()
	assert_true(fresh.get_bool("controls", "edge_pan"))
	assert_false(fresh.set_value("controls", "edge_pan", "no"))


func test_start_zoom_is_a_little_wider_than_the_fit() -> void:
	var cam: BoardCamera = _rig()
	assert_almost_eq(cam.zoom, cam.fit_zoom * BoardCamera.START_ZOOM_SCALE, 0.0001)
	assert_lt(cam.zoom, cam.fit_zoom)
	assert_gt(cam.zoom, cam.min_zoom())
	assert_almost_eq(cam.position.x, _arena.get_center().x, 0.01)


func test_zoom_clamps_and_keeps_the_point_under_the_cursor() -> void:
	var cam: BoardCamera = _rig()
	cam.zoom = cam.max_zoom()
	cam.position = _arena.get_center()
	cam.clamp_to(_arena, _view)
	var cursor: Vector2 = _view * 0.5 + Vector2(150, -80)
	var world: Vector2 = cam.world_at(cursor, _view)
	var before: float = cam.zoom
	cam.zoom_at(cursor, _view, -1.0, _arena)
	assert_lt(cam.zoom, before)
	assert_gt(cam.zoom, cam.min_zoom())
	var held: Vector2 = cam.world_at(cursor, _view)
	assert_almost_eq(held.x, world.x, 0.05, "cursor x stays put")
	assert_almost_eq(held.y, world.y, 0.05, "cursor y stays put")
	var stuck: float = cam.max_zoom()
	cam.zoom = stuck
	cam.position = _arena.get_center()
	cam.zoom_at(cursor, _view, 8.0, _arena)
	assert_almost_eq(cam.zoom, cam.max_zoom(), 0.0001)
	for _i: int in 12:
		cam.zoom_at(_view * 0.5, _view, -1.0, _arena)
	assert_almost_eq(cam.zoom, cam.min_zoom(), 0.0001)
	var at_min: Vector2 = cam.position
	cam.zoom_at(_view * 0.5, _view, -3.0, _arena)
	assert_almost_eq(cam.zoom, cam.min_zoom(), 0.0001)
	assert_eq(cam.position, at_min)


func test_edge_pan_toggle_focus_and_hud() -> void:
	var cam: BoardCamera = _rig()
	cam.zoom = cam.max_zoom()
	cam.position = _arena.get_center()
	cam.clamp_to(_arena, _view)
	assert_eq(BoardCamera.edge_direction(Vector2(16, 400), _view), Vector2(-1, 0))
	assert_eq(BoardCamera.edge_direction(Vector2(16.01, 400), _view), Vector2.ZERO)
	assert_eq(BoardCamera.edge_direction(Vector2(_view.x - 16.0, 400), _view), Vector2(1, 0))
	var before: Vector2 = cam.position
	assert_true(cam.pan_edge(Vector2(0, _view.y * 0.5), _view, 0.2, true, false, _arena))
	var step: float = BoardCamera.EDGE_PAN_SPEED * 0.2 / cam.zoom
	assert_almost_eq(before.x - cam.position.x, step, 0.05)
	assert_almost_eq(cam.position.y, before.y, 0.05)
	var corner: Vector2 = cam.position
	assert_true(cam.pan_edge(Vector2.ZERO, _view, 0.2, true, false, _arena))
	var moved: Vector2 = cam.position - corner
	assert_almost_eq(moved.length(), step, 0.05, "a corner is not faster than an edge")
	assert_lt(moved.x, 0.0)
	assert_lt(moved.y, 0.0)
	var stopped: Vector2 = cam.position
	cam.edge_pan_enabled = false
	assert_false(cam.pan_edge(Vector2(0, _view.y * 0.5), _view, 0.2, true, false, _arena))
	assert_eq(cam.position, stopped)
	cam.edge_pan_enabled = true
	assert_false(cam.pan_edge(Vector2(0, _view.y * 0.5), _view, 0.2, false, false, _arena))
	assert_false(cam.pan_edge(Vector2(0, _view.y * 0.5), _view, 0.2, true, true, _arena))
	assert_false(cam.pan_edge(_view * 0.5, _view, 0.2, true, false, _arena))
	assert_eq(cam.position, stopped)


func test_edge_pan_setting_persists() -> void:
	var saved: GameSettings = GameSettings.new()
	assert_true(saved.set_value("controls", "edge_pan", false))
	assert_eq(saved.save(SETTINGS_PATH), OK)
	var loaded: GameSettings = GameSettings.new()
	assert_eq(loaded.load_from(SETTINGS_PATH), OK)
	assert_false(loaded.get_bool("controls", "edge_pan"))
	assert_true(loaded.get_bool("controls", "aim_assist"), "other control settings stay")


func test_bounds_clamp_holds_the_free_band_inside_the_arena() -> void:
	var cam: BoardCamera = _rig()
	cam.zoom = cam.max_zoom()
	cam.position = Vector2(-100000, -100000)
	cam.clamp_to(_arena, _view)
	_assert_inside(cam)
	var held: Vector2 = cam.position
	assert_false(cam.pan_edge(Vector2(0, 0), _view, 5.0, true, false, _arena))
	assert_eq(cam.position, held, "already on the corner, further pan does not leave")
	_assert_inside(cam)
	cam.position = _arena.get_center()
	cam.pan_edge(Vector2(_view.x, _view.y * 0.5), _view, 0.15, true, false, _arena)
	assert_gt(cam.position.x, _arena.get_center().x)
	_assert_inside(cam)
	# Zoomed out past the fit, the band is larger than the arena, so pan locks.
	cam.fit(_arena, _view)
	var framed: Vector2 = cam.position
	assert_false(cam.pan_edge(Vector2(_view.x, 400), _view, 1.0, true, false, _arena))
	assert_eq(cam.position, framed)


func test_pointer_over_the_hud_ignores_pass_through_controls() -> void:
	var hud: Control = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.position = Vector2.ZERO
	hud.size = Vector2(400, 300)
	add_child_autofree(hud)
	var band: Button = Button.new()
	band.position = Vector2(0, 250)
	band.size = Vector2(120, 40)
	band.custom_minimum_size = Vector2(120, 40)
	hud.add_child(band)
	await get_tree().process_frame
	assert_true(BoardCamera.blocks_pointer(hud, band.get_global_rect().get_center()))
	assert_false(BoardCamera.blocks_pointer(hud, Vector2(20, 20)))
	band.visible = false
	assert_false(BoardCamera.blocks_pointer(hud, band.position + Vector2(10, 10)))
	assert_false(BoardCamera.blocks_pointer(null, Vector2(10, 10)))


func test_fight_wheel_clamps_and_the_options_menu_saves_edge_pan() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.quick_fight = true
	var class_data: ClassData = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	var screen: FightScreen = app.push(&"fight", {"class_data": class_data, "seed": 7}) as FightScreen
	screen._process(0.0)
	var rig: BoardCamera = screen.board.camera_rig
	assert_true(rig.fitted)
	assert_almost_eq(rig.zoom, rig.fit_zoom * BoardCamera.START_ZOOM_SCALE, 0.0001)
	assert_eq(screen.board.camera.zoom, screen.board.user_zoom)
	assert_true(rig.edge_pan_enabled)
	var cursor: Vector2 = screen.size * 0.5
	assert_false(BoardCamera.blocks_pointer(screen.hud, cursor), "screen centre is the board")
	var up: InputEventMouseButton = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_WHEEL_UP
	up.pressed = true
	up.factor = 1.0
	up.position = cursor
	screen._gui_input(up)
	assert_gt(screen.board.camera.zoom.x, rig.fit_zoom * BoardCamera.START_ZOOM_SCALE)
	for _i: int in 16:
		screen._gui_input(up)
	assert_almost_eq(screen.board.camera.zoom.x, rig.max_zoom(), 0.0001)
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	down.pressed = true
	down.factor = 1.0
	down.position = cursor
	for _i: int in 20:
		screen._gui_input(down)
	assert_almost_eq(screen.board.camera.zoom.x, rig.min_zoom(), 0.0001)
	var panel: Control = screen.hud.find_child("HeroPanel", true, false) as Control
	var on_hud: Vector2 = panel.get_global_rect().get_center()
	assert_true(BoardCamera.blocks_pointer(screen.hud, on_hud))
	var held: float = screen.board.camera.zoom.x
	up.position = on_hud
	screen._gui_input(up)
	assert_almost_eq(screen.board.camera.zoom.x, held, 0.0001, "wheel over the HUD does not zoom")
	app.pop()
	await get_tree().process_frame
	var options: MenuScreen = app.push(&"settings")
	var edge: CheckButton = options.find_child("EdgePan", true, false) as CheckButton
	assert_not_null(edge)
	assert_true(edge.button_pressed)
	edge.button_pressed = false
	var loaded: GameSettings = GameSettings.new()
	assert_eq(loaded.load_from(app.settings_path), OK)
	assert_false(loaded.get_bool("controls", "edge_pan"))


func _assert_inside(cam: BoardCamera) -> void:
	var vis: Rect2 = cam.free_view_rect(_view)
	assert_gte(vis.position.x, _arena.position.x - 0.05)
	assert_gte(vis.position.y, _arena.position.y - 0.05)
	assert_lte(vis.end.x, _arena.end.x + 0.05)
	assert_lte(vis.end.y, _arena.end.y + 0.05)
