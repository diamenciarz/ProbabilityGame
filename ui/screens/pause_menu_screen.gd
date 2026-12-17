extends MenuScreen
## Pause menu (menus.md, Pause menu). An overlay: the fight stays visible
## behind it. Only the host can pause; clients get their own button set.

## The keys line a road's pause menu shows (out-the-door.md, Keys).
const ROAD_KEYS: String = "1-9 select a card, press again to fire · Q W E R add a bag face · Space add a class face · Shift Move · Esc cancel"

var resume_button: Button
var _countdown: Label


func _init() -> void:
	super()
	is_overlay = true
	show_prompts = false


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
	box.custom_minimum_size.x = 460
	var p: PanelContainer = UiKit.panel()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.add_child(box)
	add_child(p)
	var host_name: String = str(s.players[0].get("name", "host")) if s.hosting and not s.players.is_empty() else "the host"
	box.add_child(header_bar("Paused by %s" % host_name, s.hosting or bool(args.get("road", false))))
	title_label.clip_text = false
	title_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_countdown = UiKit.label("")
	box.add_child(_countdown)
	# A Road at Dusk beat (onboarding.md 6): the beat's Codex note and the keys.
	var road_note: String = str(args.get("road_note", ""))
	var road: bool = bool(args.get("road", false))
	if road:
		set_title("Paused")
		if road_note != "":
			var note: Label = UiKit.para(road_note)
			note.name = "RoadNote"
			box.add_child(note)
		var keys: Label = UiKit.dim(ROAD_KEYS)
		keys.name = "RoadKeys"
		box.add_child(keys)
		# Watchers' heckles (onboarding.md 4.3): one toggle for the rest of the road.
		if app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null:
			var mine: PartyRoad.Row = app.lobby.party.row(app.lobby.local_peer_id())
			var mute: CheckButton = CheckButton.new()
			mute.name = "MuteHeckles"
			mute.text = "Mute heckles"
			mute.button_pressed = mine != null and mine.mute_heckles
			mute.toggled.connect(func(on: bool) -> void: app.lobby.local_mute_heckles(on))
			box.add_child(mute)
	if s.hosting or road:
		resume_button = UiKit.button("Resume", resume)
		resume_button.name = "Resume"
		box.add_child(resume_button)
	box.add_child(UiKit.button("Deck view", func() -> void: app.push(&"deck_view", {"read_only": true})))
	box.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	box.add_child(UiKit.button("Settings", func() -> void: app.push(&"settings")))
	if road:
		box.add_child(UiKit.button("Quit to title", func() -> void:
			app.ask_confirm("Quit to the title screen? Beats you finished stay done.", app.to_title)))
	elif s.hosting:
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
