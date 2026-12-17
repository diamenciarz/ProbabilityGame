extends MenuScreen
## Play (menus.md, Play): the modes in four groups. Campaign (Campaign,
## Standard fight), Endless, Roads, and Multiplayer (Host, Join by IP). Solo
## play is a host with no clients.


var notice: Label


func build() -> void:
	var c: VBoxContainer = layout("Play")
	notice = UiKit.label("")
	notice.name = "NetNotice"
	notice.visible = false
	c.add_child(notice)
	var grid: GridContainer = GridContainer.new()
	grid.name = "Modes"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 24)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(UiKit.scroll(grid))
	var campaign: VBoxContainer = _group(grid, "Campaign", "The story, Night by Night, saved as you go.")
	campaign.add_child(_option("Campaign", "Pick a save slot, then a Night on the city map.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.CAMPAIGN
		app.push(&"campaign_slots")))
	campaign.add_child(_option("Standard fight", "One fight against the standard encounter, then back to the menu.", func() -> void:
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.session.hosting = true
		app.session.quick_fight = true
		app.push(&"class_select")))
	var endless: VBoxContainer = _group(grid, "Endless", "How long can the party hold the quay?")
	endless.add_child(_option("Endless", "The Long Night: generated waves until the party falls.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.ENDLESS
		app.push(&"endless")))
	var roads: VBoxContainer = _group(grid, "Roads", "Every hero's walk across town at dusk.")
	roads.add_child(_option("Roads", "Replay any beat of an unlocked hero's road and light its Gold lamp.", func() -> void:
		app.push(&"roads")))
	var multi: VBoxContainer = _group(grid, "Multiplayer", "Play with friends on your network or online.")
	multi.add_child(_option("Host", "Choose Campaign or Endless, then open a lobby others can join.", func() -> void:
		app.push(&"host")))
	multi.add_child(_option("Join by IP", "Join a friend's lobby with their IP address and port.", func() -> void:
		app.push(&"join")))


func on_shown() -> void:
	if notice != null:
		notice.text = app.net_notice
		notice.visible = app.net_notice != ""
		app.net_notice = ""
	super.on_shown()


## A titled panel for one mode group. Returns the column its options go in.
func _group(grid: GridContainer, title: String, blurb: String) -> VBoxContainer:
	var p: PanelContainer = UiKit.panel()
	p.name = title.replace(" ", "") + "Group"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(p)
	var v: VBoxContainer = UiKit.vbox(10)
	p.add_child(v)
	v.add_child(UiKit.header(title))
	v.add_child(UiKit.para(blurb, &"DimLabel"))
	return v


func _option(text: String, hint: String, action: Callable) -> Control:
	var row: VBoxContainer = UiKit.vbox(2)
	var b: Button = UiKit.button(text, action)
	b.name = text.replace(" ", "")
	b.custom_minimum_size = Vector2(240, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(b)
	row.add_child(UiKit.para(hint, &"DimLabel"))
	return row
