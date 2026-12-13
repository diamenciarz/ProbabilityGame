extends GutTest
## Menus criterion 4: settings persist to user:// and reload.

const PATH: String = "user://gut_settings_test.cfg"


func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func test_settings_round_trip() -> void:
	var s: GameSettings = GameSettings.new()
	assert_true(s.set_value("audio", "music", 35))
	assert_true(s.set_value("video", "window_mode", "Fullscreen"))
	assert_true(s.set_value("accessibility", "telegraph_preset", "Tritanopia"))
	assert_true(s.set_value("accessibility", "reduced_motion", true))
	assert_true(s.set_value("network", "player_name", "Tester"))
	s.remember_address("10.0.0.2:24600")
	s.set_value("controls", "bindings", {"ui_accept": ["key:4194309:0"]})
	assert_eq(s.save(PATH), OK)
	var loaded: GameSettings = GameSettings.new()
	assert_eq(loaded.load_from(PATH), OK)
	assert_eq(loaded.get_int("audio", "music"), 35)
	assert_eq(loaded.get_string("video", "window_mode"), "Fullscreen")
	assert_eq(loaded.get_string("accessibility", "telegraph_preset"), "Tritanopia")
	assert_true(loaded.get_bool("accessibility", "reduced_motion"))
	assert_eq(loaded.get_string("network", "player_name"), "Tester")
	assert_eq(Array(loaded.recent_addresses()), ["10.0.0.2:24600"])
	var b: Dictionary = loaded.get_value("controls", "bindings")
	assert_eq(b.get("ui_accept"), ["key:4194309:0"])
	assert_eq(loaded.get_int("audio", "master"), 80, "untouched values keep defaults")
	assert_eq(loaded.get_string("gameplay", "hints"), "New only")
	assert_eq(loaded.get_string("gameplay", "explanations"), "On")
	assert_true(loaded.get_bool("gameplay", "skid_path_previews"))


func test_missing_file_gives_defaults_and_bad_types_are_refused() -> void:
	var s: GameSettings = GameSettings.new()
	assert_ne(s.load_from("user://does_not_exist.cfg"), OK)
	assert_eq(s.get_int("video", "ui_scale"), 100)
	assert_false(s.set_value("video", "ui_scale", "big"))
	assert_false(s.set_value("video", "no_such_key", 1))


func test_recent_addresses_keep_the_last_five() -> void:
	var s: GameSettings = GameSettings.new()
	for i: int in 7:
		s.remember_address("10.0.0.%d:1" % i)
	s.remember_address("10.0.0.3:1")
	var list: PackedStringArray = s.recent_addresses()
	assert_eq(list.size(), 5)
	assert_eq(list[0], "10.0.0.3:1")


func test_bindings_serialise() -> void:
	UiInput.setup()
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = KEY_J
	var back: InputEventKey = UiInput.deserialize(UiInput.serialize(ev)) as InputEventKey
	assert_eq(back.physical_keycode, KEY_J)
	var jb: InputEventJoypadButton = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_Y
	assert_eq((UiInput.deserialize(UiInput.serialize(jb)) as InputEventJoypadButton).button_index, JOY_BUTTON_Y)
	UiInput.apply_bindings({})


func test_duplicate_binding_is_reported_per_context() -> void:
	UiInput.apply_bindings({})
	var q: InputEventKey = InputEventKey.new()
	q.physical_keycode = KEY_Q
	assert_eq(UiInput.conflicts(&"dice_bag_2", q), [&"dice_bag_1"] as Array[StringName])
	assert_true(UiInput.conflicts(&"dice_bag_1", q).is_empty(), "its own key is no clash")
	var w: InputEventKey = InputEventKey.new()
	w.physical_keycode = KEY_W
	assert_true(UiInput.conflicts(&"ui_up", w).is_empty(), "WASD for menus does not clash with a bag key")
	assert_eq(UiInput.conflicts(&"dice_bag_3", w), [&"dice_bag_2"] as Array[StringName])
	var p: InputEventKey = InputEventKey.new()
	p.physical_keycode = KEY_P
	assert_eq(UiInput.conflicts(&"hand_slot_1", p), [&"pause_menu"] as Array[StringName])


func test_rebound_keys_persist_across_a_restart() -> void:
	UiInput.apply_bindings({})
	var path: String = "user://test_rebind.cfg"
	var s: GameSettings = GameSettings.new()
	InputMap.action_erase_events(&"dice_bag_1")
	var j: InputEventKey = InputEventKey.new()
	j.physical_keycode = KEY_J
	InputMap.action_add_event(&"dice_bag_1", j)
	s.set_value("controls", "bindings", UiInput.current_bindings())
	s.save(path)
	UiInput.apply_bindings({})
	assert_eq(UiInput.short_key(&"dice_bag_1"), "Q")
	var loaded: GameSettings = GameSettings.new()
	loaded.load_from(path)
	UiInput.apply_bindings(loaded.get_value("controls", "bindings"))
	assert_eq(UiInput.short_key(&"dice_bag_1"), "J")
	assert_eq(UiInput.short_key(&"dice_bag_2"), "W", "others keep their defaults")
	DirAccess.remove_absolute(path)
	UiInput.apply_bindings({})
