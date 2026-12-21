extends MenuScreen
## Settings (menus.md, Settings): Audio, Video, Controls, Accessibility,
## Gameplay, Network, Updates. Every change is applied and saved to user:// at once.

var tabs: TabContainer
var _listening_action: StringName = &""
var _listening_pad: bool = false
var _listen_label: Label
var _warn_label: Label
var _bindings_box: VBoxContainer


func build() -> void:
	layout("Settings")
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(tabs)
	_audio(_tab("Audio"))
	_video(_tab("Video"))
	_controls(_tab("Controls"))
	_accessibility(_tab("Accessibility"))
	_gameplay(_tab("Gameplay"))
	_network(_tab("Network"))
	_updates(_tab("Updates"))


func _tab(title: String) -> VBoxContainer:
	var box: VBoxContainer = UiKit.vbox(10)
	var sc: ScrollContainer = UiKit.scroll(box)
	sc.name = title
	tabs.add_child(sc)
	return box


func on_tab(direction: int) -> bool:
	tabs.current_tab = posmod(tabs.current_tab + direction, tabs.get_tab_count())
	return true


func _store(section: String, key: String, value: Variant) -> void:
	app.settings.set_value(section, key, value)
	app.settings.apply(get_tree())
	if section == "accessibility" and key == "text_size":
		app.apply_text_size()
	app.save_settings()


func _slider(box: Container, text: String, section: String, key: String, min_v: int, max_v: int) -> void:
	UiKit.slider_row(box, text, min_v, max_v, 1, app.settings.get_int(section, key), func(v: float) -> void: _store(section, key, int(v)))


func _check(box: Container, text: String, section: String, key: String) -> CheckButton:
	return UiKit.check_row(box, text, app.settings.get_bool(section, key), func(on: bool) -> void: _store(section, key, on))


func _choice(box: Container, text: String, section: String, key: String, options: PackedStringArray) -> OptionButton:
	return UiKit.option_row(box, text, options, options.find(app.settings.get_string(section, key)), func(i: int) -> void: _store(section, key, options[i]))


func _audio(box: VBoxContainer) -> void:
	for pair: Array in [["Master", "master"], ["Music", "music"], ["Effects", "effects"], ["Voice", "voice"], ["UI", "ui"], ["Bell", "bell"]]:
		_slider(box, str(pair[0]), "audio", str(pair[1]), 0, 100)
	_check(box, "Tick-tock warning", "audio", "tick_tock_warning")


func _video(box: VBoxContainer) -> void:
	_choice(box, "Window mode", "video", "window_mode", GameSettings.WINDOW_MODES)
	_choice(box, "Resolution", "video", "resolution", GameSettings.RESOLUTIONS)
	var caps: PackedStringArray = PackedStringArray()
	for cap: int in GameSettings.FRAME_CAPS:
		caps.append("Off" if cap == 0 else str(cap))
	UiKit.option_row(box, "Frame cap", caps, GameSettings.FRAME_CAPS.find(app.settings.get_int("video", "frame_cap")), func(i: int) -> void: _store("video", "frame_cap", GameSettings.FRAME_CAPS[i]))
	_check(box, "V-sync", "video", "vsync")
	_slider(box, "UI scale (%)", "video", "ui_scale", 75, 150)
	_slider(box, "Screen shake (%)", "video", "screen_shake", 0, 100)
	_check(box, "Flash reduction", "video", "flash_reduction")


func _controls(box: VBoxContainer) -> void:
	_check(box, "Aim assist for hex targeting", "controls", "aim_assist")
	_check(box, "Hold to confirm friendly-fire plays", "controls", "hold_to_confirm_friendly_fire")
	var edge: CheckButton = _check(box, "Pan at the screen edge", "controls", "edge_pan")
	edge.name = "EdgePan"
	box.add_child(UiKit.dim("Select a binding, then press the new key or button. Hand slots default to 1 to 9; set controller chords for them here."))
	_listen_label = UiKit.label("")
	box.add_child(_listen_label)
	_warn_label = UiKit.label("")
	_warn_label.name = "BindingWarning"
	box.add_child(_warn_label)
	_bindings_box = UiKit.vbox(4)
	box.add_child(_bindings_box)
	box.add_child(UiKit.button("Reset all bindings", func() -> void:
		app.settings.set_value("controls", "bindings", {})
		UiInput.apply_bindings({})
		app.save_settings()
		_fill_bindings()))
	_fill_bindings()


func _fill_bindings() -> void:
	UiKit.clear(_bindings_box)
	for action: StringName in UiInput.REBINDABLE:
		var row: HBoxContainer = UiKit.hbox()
		var l: Label = UiKit.label(str(UiInput.REBINDABLE[action]))
		l.custom_minimum_size.x = 260
		row.add_child(l)
		for pad: bool in [false, true]:
			var b: Button = UiKit.button(("Pad: " if pad else "Key: ") + UiInput.describe(action, pad), _listen.bind(action, pad))
			b.custom_minimum_size.x = 320
			row.add_child(b)
		_bindings_box.add_child(row)


func _listen(action: StringName, pad: bool) -> void:
	_listening_action = action
	_listening_pad = pad
	_listen_label.text = "Press a %s for \"%s\" (Esc cancels)" % ["controller button" if pad else "key", UiInput.REBINDABLE[action]]


func _input(event: InputEvent) -> void:
	if _listening_action == &"" or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.physical_keycode == KEY_ESCAPE:
		_stop_listening()
	elif (_listening_pad and (event is InputEventJoypadButton or event is InputEventJoypadMotion)) or (not _listening_pad and key != null):
		rebind(_listening_action, event)
		_stop_listening()
	else:
		return
	get_viewport().set_input_as_handled()


func _stop_listening() -> void:
	_listening_action = &""
	_listen_label.text = ""
	_fill_bindings()


## Replaces the action's events of the same device type with `event`.
func rebind(action: StringName, event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	for old: InputEvent in InputMap.action_get_events(action):
		var old_pad: bool = old is InputEventJoypadButton or old is InputEventJoypadMotion
		if old_pad == pad:
			InputMap.action_erase_event(action, old)
	var saved: InputEvent = UiInput.deserialize(UiInput.serialize(event))
	var clashes: Array[StringName] = UiInput.conflicts(action, event)
	if _warn_label != null:
		var names: PackedStringArray = PackedStringArray()
		for other: StringName in clashes:
			names.append(str(UiInput.REBINDABLE[other]))
		_warn_label.text = "Warning: %s is also bound to %s." % [UiInput.describe_event(event), ", ".join(names)] if not names.is_empty() else ""
	if saved != null:
		InputMap.action_add_event(action, saved)
	app.save_settings()


func _accessibility(box: VBoxContainer) -> void:
	box.add_child(UiKit.header("Telegraph colours"))
	var aimed: ColorPickerButton = ColorPickerButton.new()
	var marked: ColorPickerButton = ColorPickerButton.new()
	UiKit.option_row(box, "Preset", GameSettings.TELEGRAPH_PRESETS, GameSettings.TELEGRAPH_PRESETS.find(app.settings.get_string("accessibility", "telegraph_preset")), func(i: int) -> void:
		var preset: String = GameSettings.TELEGRAPH_PRESETS[i]
		_store("accessibility", "telegraph_preset", preset)
		if GameSettings.PRESET_COLOURS.has(preset):
			var pair: Array = GameSettings.PRESET_COLOURS[preset]
			_store("accessibility", "aimed_colour", str(pair[0]))
			_store("accessibility", "marked_colour", str(pair[1]))
			aimed.color = Color.html(str(pair[0]))
			marked.color = Color.html(str(pair[1]))
		aimed.disabled = preset != "Custom"
		marked.disabled = preset != "Custom")
	for pair: Array in [[aimed, "Aimed intents", "aimed_colour"], [marked, "Marked intents", "marked_colour"]]:
		var picker: ColorPickerButton = pair[0]
		var key: String = pair[2]
		picker.color = Color.html(app.settings.get_string("accessibility", key))
		picker.custom_minimum_size = Vector2(120, 36)
		picker.disabled = app.settings.get_string("accessibility", "telegraph_preset") != "Custom"
		picker.color_changed.connect(func(c: Color) -> void: _store("accessibility", key, "#" + c.to_html(false).to_upper()))
		var row: HBoxContainer = UiKit.hbox()
		var l: Label = UiKit.label(str(pair[1]))
		l.custom_minimum_size.x = 320
		row.add_child(l)
		row.add_child(picker)
		box.add_child(row)
	var patterns: CheckButton = UiKit.check_row(box, "Telegraph patterns (hatch and tether for aimed, rune sigils for marked): always on", true, func(_on: bool) -> void: pass)
	patterns.disabled = true
	_check(box, "Element icons on every status", "accessibility", "element_icons_on_status")
	_slider(box, "Text size (%)", "accessibility", "text_size", 80, 150)
	_check(box, "Dyslexia-friendly font", "accessibility", "dyslexia_font")
	_check(box, "High-contrast HUD", "accessibility", "high_contrast_hud")
	_check(box, "Subtitles for story intros", "accessibility", "subtitles")
	_check(box, "Reduced motion", "accessibility", "reduced_motion")
	box.add_child(UiKit.dim("Steady Clock (80% speed) is an Easing the host sets in the lobby."))
	box.add_child(UiKit.codex_link("About Steady Clock", "modifier/steady_clock", app))


func _gameplay(box: VBoxContainer) -> void:
	_check(box, "Show Answer previews", "gameplay", "answer_previews")
	_check(box, "Show drawback previews while aiming", "gameplay", "drawback_previews")
	var skid: CheckButton = _check(box, "Show skid-path previews", "gameplay", "skid_path_previews")
	skid.name = "SkidPathPreviews"
	_check(box, "Damage numbers", "gameplay", "damage_numbers")
	_check(box, "Ally-hit warnings", "gameplay", "ally_hit_warnings")
	_check(box, "Auto-fill sockets", "gameplay", "auto_fill_sockets")
	var hints: OptionButton = _choice(box, "Hints", "gameplay", "hints", GameSettings.HINT_MODES)
	hints.name = "Hints"
	var explanations: OptionButton = _choice(box, "Explanations", "gameplay", "explanations", GameSettings.EXPLANATION_MODES)
	explanations.name = "Explanations"
	box.add_child(UiKit.dim("Hints: All, New only or Off. Explanations pause and explain in solo Drills and Trials."))


func _network(box: VBoxContainer) -> void:
	var row: HBoxContainer = UiKit.hbox()
	var l: Label = UiKit.label("Default port")
	l.custom_minimum_size.x = 320
	row.add_child(l)
	var port: SpinBox = SpinBox.new()
	port.min_value = 1
	port.max_value = 65535
	port.value = app.settings.get_int("network", "default_port")
	port.value_changed.connect(func(v: float) -> void: _store("network", "default_port", int(v)))
	row.add_child(port)
	box.add_child(row)
	var row2: HBoxContainer = UiKit.hbox()
	var l2: Label = UiKit.label("Player name")
	l2.custom_minimum_size.x = 320
	row2.add_child(l2)
	var name_field: LineEdit = LineEdit.new()
	name_field.text = app.settings.get_string("network", "player_name")
	name_field.custom_minimum_size.x = 320
	name_field.text_changed.connect(func(t: String) -> void: _store("network", "player_name", t.strip_edges() if t.strip_edges() != "" else "Player"))
	row2.add_child(name_field)
	box.add_child(row2)


func _updates(box: VBoxContainer) -> void:
	var current: String = BuildVersion.display(BuildVersion.current())
	var version: Label = UiKit.label("This build: %s" % (current if current != "" else "dev (not a CI build)"))
	version.name = "UpdateVersionLabel"
	box.add_child(version)
	_check(box, "Check for updates when the game starts", "updates", "check_on_launch")
	var status: Label = UiKit.dim(app.updates.status if app.updates != null else "")
	status.name = "UpdateStatusLabel"
	var notes: Label = UiKit.dim("")
	notes.name = "UpdateNotesLabel"
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b: Button = UiKit.button("Check for updates", func() -> void:
		if app.updates != null:
			app.updates.check(true))
	b.name = "CheckUpdatesButton"
	var install: Button = UiKit.button("Install update and restart", func() -> void:
		if app.updates != null:
			app.updates.apply_pending())
	install.name = "InstallUpdateButton"
	install.visible = app.updates != null and app.updates.pending != null
	box.add_child(b)
	box.add_child(install)
	box.add_child(status)
	box.add_child(notes)
	_refresh_update_notes(notes, install)
	if app.updates != null:
		app.updates.status_changed.connect(func(t: String) -> void:
			status.text = t
			_refresh_update_notes(notes, install))


func _refresh_update_notes(notes: Label, install: Button) -> void:
	if app.updates == null or app.updates.pending == null:
		notes.text = ""
		install.visible = false
		return
	var info: ReleaseInfo = app.updates.pending
	install.visible = true
	var text: String = "%s (%s)" % [info.title, BuildVersion.display(info.version)]
	if info.notes != "":
		text += "\n" + info.notes
	notes.text = text
