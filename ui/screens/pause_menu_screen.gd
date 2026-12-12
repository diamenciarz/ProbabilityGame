extends MenuScreen
## Pause menu (menus.md, Pause menu). An overlay: the fight stays visible
## behind it. Only the host can pause; clients get their own button set.

var resume_button: Button
var _countdown: Label


func _init() -> void:
	super()
	is_overlay = true


func build() -> void:
	var s: MenuSession = app.session
	var dim_bg: ColorRect = ColorRect.new()
	dim_bg.color = Color(0, 0, 0, 0.55)
	dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim_bg)
	var box: VBoxContainer = UiKit.vbox(10)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size.x = 420
	var p: PanelContainer = UiKit.panel()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.add_child(box)
	add_child(p)
	var host_name: String = str(s.players[0].get("name", "host")) if s.hosting and not s.players.is_empty() else "the host"
	var banner: Label = UiKit.header("Paused by %s" % host_name)
	banner.name = "Banner"
	box.add_child(banner)
	_countdown = UiKit.label("")
	box.add_child(_countdown)
	if s.hosting:
		resume_button = UiKit.button("Resume", resume)
		resume_button.name = "Resume"
		box.add_child(resume_button)
	box.add_child(UiKit.button("Deck view", func() -> void: app.push(&"deck_view", {"read_only": true})))
	box.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	box.add_child(UiKit.button("Settings", func() -> void: app.push(&"settings")))
	if s.hosting:
		box.add_child(UiKit.button("Leave to lobby", func() -> void:
			app.ask_confirm("Leave the fight and return to the lobby?", _to_lobby)))
		box.add_child(UiKit.button("Quit to title", func() -> void:
			app.ask_confirm("Quit to the title screen? This night's progress is lost.", app.to_title)))
	else:
		box.add_child(UiKit.button("Leave game", func() -> void:
			app.ask_confirm("Leave this game?", app.to_title)))


func _to_lobby() -> void:
	app.return_to(&"lobby")
	app.session.start_lobby(app.settings.get_string("network", "player_name"))


## Resume with the rules' countdown (1 s): the fight stays frozen until it
## runs out.
func resume() -> void:
	resume_button.disabled = true
	var on_resume: Callable = args.get("on_resume", Callable())
	if on_resume.is_valid():
		on_resume.call()
	var secs: float = app.rules.resume_countdown_seconds
	_countdown.text = "Resuming in %s s" % str(secs)
	if secs <= 0.0 or not is_inside_tree():
		app.pop()
		return
	await get_tree().create_timer(secs).timeout
	if app.top() == self:
		app.pop()


## Back from the pause menu resumes (host) or does nothing (client).
func handle_back() -> bool:
	if resume_button != null and not resume_button.disabled:
		resume()
	return true


func on_pause_pressed() -> bool:
	return handle_back()
