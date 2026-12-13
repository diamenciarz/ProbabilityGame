extends GutTest
## Headless smoke: every menu screen builds, and the Codex lists every class
## and enemy resource under data/.


const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)


func after_all() -> void:
	Fixture.clean()


func test_every_menu_screen_loads() -> void:
	app.session.start_lobby("Tester")
	var stoker: ClassData = app.codex.find_class(&"stoker")
	assert_not_null(stoker, "stoker class")
	app.session.chosen_class = stoker
	app.session.run_deck = RunDeck.from_class(stoker, app.rules)
	app.session.players[0]["class_id"] = stoker.id
	app.push(&"title")
	_assert_title(app.top())
	for id: StringName in _menu_ids():
		if id == &"title":
			continue
		var screen: MenuScreen = app.push(id, _args_for(id))
		assert_not_null(screen, "screen %s" % id)
		assert_eq(screen.name, String(id))
		assert_gt(screen.get_child_count(), 0, "%s built controls" % id)
		if id == &"settings":
			assert_not_null(screen.find_child("Hints", true, false), "Hints control")
			assert_not_null(screen.find_child("Explanations", true, false), "Explanations control")
		if id == &"fight":
			assert_not_null(screen.get("session"), "fight entry still builds a session")
		app.pop()
		await get_tree().process_frame
		assert_eq(app.top().name, "title", "back to title after %s" % id)


## Gameplay offers the skid-path overlay, on by default, and the checkbox stores the bool.
func test_skid_path_toggle_is_shown() -> void:
	var screen: MenuScreen = app.push(&"settings")
	var texts: PackedStringArray = _check_button_texts(screen)
	assert_true(texts.has("Show skid-path previews"), "skid-path toggle is on the settings screen")
	assert_true(texts.has("Show drawback previews while aiming"), "the other gameplay toggles stay")
	var box: CheckButton = screen.find_child("SkidPathPreviews", true, false) as CheckButton
	assert_not_null(box, "named checkbox")
	assert_true(box.button_pressed, "default on")
	assert_true(app.settings.get_bool("gameplay", "skid_path_previews"))
	box.button_pressed = false
	box.toggled.emit(false)
	assert_false(app.settings.get_bool("gameplay", "skid_path_previews"), "the checkbox stores the bool")
	await get_tree().process_frame


func test_codex_lists_every_class_and_enemy() -> void:
	var class_ids: PackedStringArray = _resource_ids("res://data/classes")
	var enemy_ids: PackedStringArray = _resource_ids("res://data/enemies")
	assert_eq(class_ids.size(), 10, "ten class resources")
	assert_gt(enemy_ids.size(), 0, "enemy resources")
	assert_eq(app.codex.classes.size(), class_ids.size())
	assert_eq(app.codex.enemies.size(), enemy_ids.size())
	var codex: MenuScreen = app.push(&"codex")
	codex.call(&"select_category", &"classes")
	var listed: PackedStringArray = _listed_keys(codex)
	for id: String in class_ids:
		var key: String = "class/" + id
		assert_not_null(app.codex.get_entry(key), key)
		assert_true(listed.has(key), "classes tab lists %s" % key)
	codex.call(&"select_category", &"enemies")
	listed = _listed_keys(codex)
	for id: String in enemy_ids:
		var key: String = "enemy/" + id
		assert_not_null(app.codex.get_entry(key), key)
		assert_true(listed.has(key), "enemies tab lists %s" % key)
	await get_tree().process_frame


func _assert_title(screen: MenuScreen) -> void:
	assert_eq(screen.name, "title")
	var timer: Timer = screen.find_child("BellTimer", true, false) as Timer
	assert_not_null(timer, "Bell timer")
	assert_almost_eq(timer.wait_time, app.rules.bell_seconds, 0.001)
	var bell: AudioStreamPlayer = screen.find_child("Bell", true, false) as AudioStreamPlayer
	assert_not_null(bell, "Bell player")
	assert_not_null(bell.stream, "bell_toll.wav")
	assert_eq(String(bell.bus), "Bell")
	var tolled: Array[bool] = [false]
	assert_true(screen.has_signal(&"bell_tolled"))
	screen.connect(&"bell_tolled", func() -> void: tolled[0] = true)
	screen.call(&"_toll")
	assert_true(tolled[0], "a toll emits bell_tolled")


func _menu_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: Variant in MenuApp.SCREENS.keys():
		ids.append(StringName(str(key)))
	return ids


func _args_for(id: StringName) -> Dictionary:
	match id:
		&"fight_result":
			return {"stats": {"outcome": "loss"}, "quick": true}
		&"story_intro":
			return {"night": 2}
		&"night_select":
			return {"slot": 0}
		_:
			return {}


func _resource_ids(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	assert_not_null(dir, dir_path)
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(file_name))
			assert_not_null(res, file_name)
			var id: String = String(res.get(&"id"))
			assert_ne(id, "", "%s has an id" % file_name)
			out.append(id)
		file_name = dir.get_next()
	dir.list_dir_end()
	return out


func _check_button_texts(node: Node) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var button: CheckButton = node as CheckButton
	if button != null:
		out.append(button.text)
	for child: Node in node.get_children():
		out.append_array(_check_button_texts(child))
	return out


func _listed_keys(codex: MenuScreen) -> PackedStringArray:
	var list: ItemList = codex.get(&"list") as ItemList
	assert_not_null(list, "Codex list")
	var out: PackedStringArray = PackedStringArray()
	for i: int in list.item_count:
		out.append(str(list.get_item_metadata(i)))
	return out
