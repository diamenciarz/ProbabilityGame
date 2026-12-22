extends MenuScreen
## Local campaign lobby (menus.md, Lobby): players, Ready, the host's
## difficulty settings, the scaling preview, each player's Burden or Boon,
## chat and the pause request toggle. Solo Campaign and Endless use this
## screen. Host and Join by IP use the network lobby.

var start_button: Button
var ready_toggle: CheckButton
var fathom_spin: SpinBox
var reward_label: Label
var scaling_label: Label
## Skip lessons (menus.md, Lobby): campaign Night 1 only, shown when every
## player's profile has cleared Night 1. The host sets it.
var skip_toggle: CheckButton
var _players: VBoxContainer
var _chat_log: Label
var _chat_field: LineEdit
var _easing_box: VBoxContainer


func build() -> void:
	var s: MenuSession = app.session
	var mode: String = "Campaign, night %d" % s.night if s.mode == MenuSession.Mode.CAMPAIGN else "Endless: The Long Night"
	layout("Lobby: %s" % mode)
	var cols: HBoxContainer = UiKit.hbox(40)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(cols)
	var left: VBoxContainer = UiKit.vbox()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(UiKit.scroll(left))
	var right: VBoxContainer = UiKit.vbox()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(UiKit.scroll(right))

	if s.hosting and s.host_ip != "":
		left.add_child(UiKit.dim("Hosting at %s:%d" % [s.host_ip, s.host_port]))
	left.add_child(UiKit.header("Players"))
	_players = UiKit.vbox(6)
	left.add_child(_players)
	ready_toggle = UiKit.check_row(left, "Ready", bool(s.local_player().get("ready", false)), _on_ready)
	ready_toggle.name = "Ready"
	left.add_child(UiKit.header("Chat"))
	_chat_log = UiKit.dim("")
	left.add_child(_chat_log)
	_chat_field = LineEdit.new()
	_chat_field.placeholder_text = "Say something"
	_chat_field.text_submitted.connect(_on_chat)
	left.add_child(_chat_field)
	UiKit.check_row(left, "Pause requests (clients may ask the host to pause)", s.pause_requests, func(on: bool) -> void: s.pause_requests = on).disabled = not s.hosting

	right.add_child(UiKit.header("Difficulty (host sets, everyone sees)"))
	var fathom_row: HBoxContainer = UiKit.hbox()
	fathom_row.add_child(UiKit.label("Fathom"))
	fathom_spin = SpinBox.new()
	fathom_spin.name = "Fathom"
	fathom_spin.min_value = 0
	fathom_spin.max_value = app.rules.fathom_max
	fathom_spin.value = s.fathom
	fathom_spin.editable = s.hosting
	fathom_spin.value_changed.connect(func(v: float) -> void:
		s.fathom = int(v)
		_refresh())
	fathom_row.add_child(fathom_spin)
	right.add_child(fathom_row)
	reward_label = UiKit.label("")
	reward_label.name = "Reward"
	right.add_child(reward_label)
	if s.mode != MenuSession.Mode.ENDLESS:
		_modifier_toggles(right, ModifierData.Kind.OMEN, "Omens (harder)", s.omens)
	else:
		s.omens.clear()
		right.add_child(UiKit.dim("Fathom is the party's choice. The Long Night uses no Omens."))
	_easing_box = UiKit.vbox()
	right.add_child(_easing_box)
	_fill_easings()
	skip_toggle = UiKit.check_row(right, "Skip lessons (standard tides, no lesson hints)", _skip_on(), _set_skip)
	skip_toggle.name = "SkipLessons"
	skip_toggle.disabled = not s.hosting
	_set_skip(_skip_on())
	right.add_child(UiKit.header("Scaling preview"))
	scaling_label = UiKit.label("")
	scaling_label.name = "Scaling"
	right.add_child(scaling_label)
	right.add_child(UiKit.header("Your Burden or Boon (shown to everyone)"))
	var personal_ids: Array[StringName] = [&""]
	var names: PackedStringArray = ["None"]
	for m: ModifierData in app.codex.modifiers:
		if m.kind == ModifierData.Kind.BURDEN or m.kind == ModifierData.Kind.BOON:
			personal_ids.append(m.id)
			names.append("%s (%s, %+d%%)" % [m.display_name, String(ModifierData.Kind.keys()[m.kind]).capitalize(), m.reward_percent])
	UiKit.option_row(right, "Personal", names, personal_ids.find(s.personal), func(i: int) -> void:
		s.personal = personal_ids[i]
		_refresh())

	start_button = UiKit.button("Start night", func() -> void: app.push(&"class_select"))
	start_button.name = "Start"
	footer.add_child(start_button)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	_refresh()
	UiKit.wrap_labels(cols)


## Core rules 12.3: the Easings unlock when the party fails a Night, so a
## campaign that has not failed one shows them as locked. Refilled each time
## the lobby shows, as a Night may have failed since.
func _fill_easings() -> void:
	var s: MenuSession = app.session
	UiKit.clear(_easing_box)
	if s.save != null and not s.save.easings_unlocked:
		_easing_box.add_child(UiKit.header("Easings (gentler)"))
		var locked: Label = UiKit.dim("Unlocked when the party fails a Night.")
		locked.name = "EasingsLocked"
		_easing_box.add_child(locked)
	else:
		_modifier_toggles(_easing_box, ModifierData.Kind.EASING, "Easings (gentler)", s.easings)


## One flag per lobby player: the local profile's own record, and what each
## other row reported.
func cleared_flags() -> Array[bool]:
	var out: Array[bool] = []
	for p: Dictionary in app.session.players:
		out.append(app.unlocks.has_cleared(1) if bool(p.get("local", false)) else bool(p.get("cleared_night1", false)))
	return out


func skip_available() -> bool:
	var s: MenuSession = app.session
	return s.mode == MenuSession.Mode.CAMPAIGN and s.campaign != null and CampaignRun.skip_lessons_available(s.night, cleared_flags())


func _skip_on() -> bool:
	return app.session.campaign != null and app.session.campaign.skip_lessons


func _set_skip(on: bool) -> void:
	var s: MenuSession = app.session
	if s.campaign == null:
		return
	s.campaign.skip_lessons = on and skip_available()
	if s.save != null:
		s.save.skip_lessons = s.campaign.skip_lessons


func _modifier_toggles(parent: Container, kind: ModifierData.Kind, title: String, chosen: Array[StringName]) -> void:
	parent.add_child(UiKit.header(title))
	for m: ModifierData in app.codex.modifiers:
		if m.kind != kind:
			continue
		var cb: CheckButton = UiKit.check_row(parent, "%s (reward %+d%%)" % [m.display_name, m.reward_percent], chosen.has(m.id), func(on: bool) -> void:
			if on and not chosen.has(m.id):
				chosen.append(m.id)
			elif not on:
				chosen.erase(m.id)
			_refresh())
		cb.disabled = not app.session.hosting
		UiKit.tag_codex(cb, "modifier/" + m.id, app)


## Reward multiplier from Fathom and every chosen modifier.
func reward_multiplier() -> float:
	var pct: int = app.session.fathom * app.rules.fathom_reward_percent
	for id: StringName in app.session.modifier_ids():
		for m: ModifierData in app.codex.modifiers:
			if m.id == id:
				pct += m.reward_percent
	return 1.0 + pct / 100.0


## Core rules section 11 for this party size.
func scaling_text(players: int) -> String:
	var r: RulesData = app.rules
	var mult: float = r.threat_base + r.threat_per_player * players
	var elites: int = 0
	for enc: EncounterData in app.codex.encounters:
		if enc.elite != null and not enc.elites_by_players.is_empty():
			elites = maxi(elites, enc.elites_by_players[clampi(players - 1, 0, enc.elites_by_players.size() - 1)])
	var wells: int = r.wellsprings_by_players[clampi(players - 1, 0, r.wellsprings_by_players.size() - 1)]
	var cap: int = r.monster_cap_base + r.monster_cap_per_player * players
	return "%d player%s · threat ×%s · elites %d · Wellsprings %d · up to %d monsters on the board" % [players, "" if players == 1 else "s", str(snappedf(mult, 0.01)), elites, wells, cap]


func _refresh() -> void:
	var s: MenuSession = app.session
	UiKit.clear(_players)
	for p: Dictionary in s.players:
		var row: HBoxContainer = UiKit.hbox()
		var cls: ClassData = app.codex.find_class(p.get("class_id", &""))
		row.add_child(UiKit.label("%s · %s · ping %s · %s" % [p["name"], cls.display_name if cls != null else "choosing class", "-" if bool(p.get("local", false)) else str(p.get("ping", 0)), "Ready" if bool(p.get("ready", false)) else "Not ready"]))
		if s.hosting and not bool(p.get("local", false)):
			row.add_child(UiKit.button("Kick", func() -> void:
				s.players.erase(p)
				_refresh()))
		_players.add_child(row)
	reward_label.text = "Reward ×%s" % str(snappedf(reward_multiplier(), 0.01))
	scaling_label.text = scaling_text(s.players.size())
	skip_toggle.visible = skip_available()
	if not skip_toggle.visible and _skip_on():
		_set_skip(false)
	skip_toggle.set_pressed_no_signal(_skip_on())
	start_button.disabled = not (s.hosting and s.all_ready())
	start_button.tooltip_text = "" if not start_button.disabled else ("Everyone must be ready" if s.hosting else "The host starts the night")
	_chat_log.text = "\n".join(s.chat.slice(-6)) if not s.chat.is_empty() else "No messages."
	UiKit.wrap_labels(content)


func _on_ready(on: bool) -> void:
	app.session.local_player()["ready"] = on
	_refresh()


func _on_chat(text: String) -> void:
	if text.strip_edges() == "":
		return
	app.session.chat.append("%s: %s" % [app.session.local_player().get("name", "You"), text.strip_edges()])
	_chat_field.clear()
	_refresh()


func has_unsaved_choice() -> bool:
	return true


func on_shown() -> void:
	_fill_easings()
	_refresh()
	ready_toggle.grab_focus()
