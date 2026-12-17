extends GutTest
## Layout at 1280×720, 1600×900 and 1920×1080 (docs/ui/hud.md, docs/ui/menus.md):
## the Fight HUD's regions never overlap, the cards sit along the bottom, each
## bag holds its own dice and faces, and every menu screen has the shared
## header with nothing clipped or overlapping.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
## Menus with the shared header, the screen under each in brackets when it
## needs one, and whether it has a Back button.
const MENUS: Array[Array] = [
	[&"play", [], true],
	[&"settings", [], true],
	[&"codex", [], true],
	[&"roads", [&"play"], true],
	[&"host", [&"play"], true],
	[&"join", [&"play"], true],
	[&"lobby", [&"play"], true],
	[&"class_select", [&"play"], true],
	[&"deck_view", [&"play"], true],
	[&"night_summary", [&"play"], false],
]


func before_each() -> void:
	UiInput.setup()


func after_all() -> void:
	Fixture.clean()


func _app_at(px: Vector2i) -> MenuApp:
	var vp := SubViewport.new()
	vp.size = px
	add_child_autofree(vp)
	var app: MenuApp = Fixture.make_app()
	vp.add_child(app)
	app.push(&"title")
	app.session.start_lobby("Tester")
	app.session.hosting = true
	return app


func test_fight_hud_regions_never_overlap() -> void:
	for px: Vector2i in SIZES:
		for class_id: String in ["stoker", "kitchen_witch"]:
			var app: MenuApp = _app_at(px)
			app.session.quick_fight = true
			var screen: FightScreen = app.push(&"fight", {"class_data": load("res://data/classes/%s.tres" % class_id), "seed": 7}) as FightScreen
			# Let the dice roll so the bags hold faces.
			for i: int in 8:
				screen.run_ticks(30)
				screen._process(0.1)
				await get_tree().process_frame
			# Land any tumble so the dice lie still in their bags.
			screen.hud.advance_presentation(1.0)
			screen._process(0.0)
			await get_tree().process_frame
			await get_tree().process_frame
			_assert_hud(screen.hud, Vector2(px), "%s %s" % [class_id, px])
			app.get_parent().queue_free()
			await get_tree().process_frame


func _assert_hud(hud: FightHud, view: Vector2, tag: String) -> void:
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, view).grow(0.5)
	var regions: Array[Control] = [
		hud.find_child("HeroPanel", true, false), hud.bell_dial,
		hud.find_child("HelpKeys", true, false), hud.board_area, hud.hint, hud.table,
	]
	for r: Control in regions:
		assert_not_null(r, tag)
		assert_true(screen_rect.encloses(r.get_global_rect()), "%s: %s on screen (%s)" % [tag, r.name, r.get_global_rect()])
	_no_overlap(regions, tag)
	assert_gt(hud.board_area.size.y, FightHud.MIN_BOARD_H - 1.0, "%s: the board keeps room" % tag)
	# Cards along the bottom: in the table, in one row, under the board.
	var table: Rect2 = hud.table.get_global_rect().grow(1.0)
	var cards: Array[Control] = []
	for s: SlotView in hud.slots:
		cards.append(s)
		assert_true(table.encloses(s.get_global_rect()), "%s: %s on the table" % [tag, s.name])
		assert_gt(s.get_global_rect().position.y, hud.board_area.get_global_rect().end.y, "%s: cards below the board" % tag)
	_no_overlap(cards, "%s cards" % tag)
	# Bags: on the table, apart from the cards, each holding its own dice and faces.
	var bags: Array[Control] = []
	for tray: FightHud.DiceTray in hud.trays:
		bags.append(tray.root)
		var bag: Rect2 = tray.root.get_global_rect().grow(1.0)
		assert_true(table.encloses(bag), "%s: bag %s on the table" % [tag, tray.id])
		for die: DieView in tray.dice:
			assert_true(die.get_parent() == tray.dice_row, "%s: die in its own bag" % tag)
		for c: Node in tray.face_row.get_children():
			var fv: FaceView = c as FaceView
			if fv == null or not fv.visible or not tray.face_row.is_visible_in_tree():
				continue
			assert_true(bag.encloses(fv.get_global_rect()), "%s: face inside bag %s (%s vs %s)" % [tag, tray.id, fv.get_global_rect(), bag])
		for row: HBoxContainer in [tray.face_row, tray.dice_row]:
			if row.is_visible_in_tree():
				_no_overlap(_visible_children(row), "%s %s in %s" % [tag, row.name, tray.id])
	var with_cards: Array[Control] = bags.duplicate()
	with_cards.append(hud.hand_column)
	with_cards.append(hud.side_column)
	_no_overlap(with_cards, "%s table" % tag)
	for c: Control in [hud.side_column, hud.move_button]:
		assert_true(table.encloses(c.get_global_rect()), "%s: %s on the table" % [tag, c.name])
	# Every face shown sits in a bag: no loose tray of faces.
	var placed: int = 0
	for fv: FaceView in hud.faces:
		if fv.visible:
			placed += 1
			assert_true(fv.get_parent().name == "Faces", "%s: face in a bag pocket" % tag)
	assert_gt(placed, 0, "%s: the dice rolled into their bags" % tag)
	assert_null(hud.find_child("FaceColumn", true, false), "no separate Tray")


func test_menus_have_the_shared_header_and_fit() -> void:
	for px: Vector2i in SIZES:
		for row: Array in MENUS:
			var app: MenuApp = _app_at(px)
			for under: StringName in row[1]:
				app.push(under)
			var args: Dictionary = {"won": true} if row[0] == &"night_summary" else {}
			var screen: MenuScreen = app.push(row[0], args)
			await get_tree().process_frame
			await get_tree().process_frame
			var tag: String = "%s %s" % [row[0], px]
			assert_not_null(screen.header, "%s: header" % tag)
			assert_eq(screen.back_button != null, bool(row[2]), "%s: Back button" % tag)
			assert_not_null(screen.breadcrumb_label, tag)
			assert_true(screen.breadcrumb_label.text.begins_with("Title"), "%s: breadcrumbs start at the title (%s)" % [tag, screen.breadcrumb_label.text])
			_assert_fits(screen, Vector2(px), tag)
			var page: Array[Control] = [screen.header, screen.content, screen.footer]
			_no_overlap(page, tag)
			var prompts_top: float = float(px.y) - 36.0
			assert_true(screen.footer.get_global_rect().end.y <= prompts_top + 1.0, "%s: footer clear of the key prompts" % tag)
			app.get_parent().queue_free()
			await get_tree().process_frame


func test_pause_menu_has_header_and_fits() -> void:
	for px: Vector2i in SIZES:
		var app: MenuApp = _app_at(px)
		app.session.quick_fight = true
		app.push(&"fight", {"class_data": load("res://data/classes/stoker.tres"), "seed": 7})
		var pause: MenuScreen = app.push(&"pause_menu", {})
		await get_tree().process_frame
		await get_tree().process_frame
		var tag: String = "pause %s" % px
		assert_not_null(pause.back_button, tag)
		assert_eq(pause.breadcrumb_label.text, "Title" + MenuScreen.CRUMB_SEPARATOR + "Fight", tag)
		_assert_fits(pause, Vector2(px), tag)
		app.get_parent().queue_free()
		await get_tree().process_frame


func test_play_groups_the_modes() -> void:
	var app: MenuApp = _app_at(Vector2i(1280, 720))
	var play: MenuScreen = app.push(&"play")
	var groups: Dictionary = {
		"CampaignGroup": ["Campaign", "Standardfight"],
		"EndlessGroup": ["Endless"],
		"RoadsGroup": ["Roads"],
		"MultiplayerGroup": ["Host", "JoinbyIP"],
	}
	for g: String in groups:
		var group: Node = play.find_child(g, true, false)
		assert_not_null(group, g)
		for b: String in groups[g]:
			assert_not_null(group.find_child(b, true, false), "%s in %s" % [b, g])


## Every visible Control outside a scroll area is on screen, and no two
## visible children of a box or grid overlap.
func _assert_fits(root: Control, view: Vector2, tag: String) -> void:
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, view).grow(1.0)
	var stack: Array[Control] = [root]
	while not stack.is_empty():
		var c: Control = stack.pop_back()
		if not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x > 0.0 and r.size.y > 0.0:
			assert_true(screen_rect.encloses(r), "%s: %s clipped (%s)" % [tag, c.get_path(), r])
		if c is ScrollContainer:
			continue
		if c is BoxContainer or c is GridContainer:
			_no_overlap(_visible_children(c), "%s in %s" % [tag, c.name])
		for n: Node in c.get_children():
			if n is Control:
				stack.append(n as Control)


func _visible_children(c: Control) -> Array[Control]:
	var out: Array[Control] = []
	for n: Node in c.get_children():
		var cc: Control = n as Control
		if cc != null and cc.visible and cc.size.x > 0.0 and cc.size.y > 0.0:
			out.append(cc)
	return out


func _no_overlap(nodes: Array[Control], tag: String) -> void:
	for i: int in nodes.size():
		for j: int in range(i + 1, nodes.size()):
			var hit: Rect2 = nodes[i].get_global_rect().intersection(nodes[j].get_global_rect())
			assert_false(hit.size.x > 1.0 and hit.size.y > 1.0, "%s: %s overlaps %s (%s)" % [tag, nodes[i].name, nodes[j].name, hit])
