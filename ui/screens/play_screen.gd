extends MenuScreen
## Play (menus.md, Play): Standard fight, Campaign, Endless, Roads, Host,
## Join by IP. Solo play is a
## host with no clients.


var notice: Label


func build() -> void:
	var c: VBoxContainer = layout("Play")
	notice = UiKit.label("")
	notice.name = "NetNotice"
	notice.visible = false
	c.add_child(notice)
	c.add_child(_option("Standard fight", "One fight against the standard encounter, then back to the menu.", func() -> void:
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.session.hosting = true
		app.session.quick_fight = true
		app.push(&"class_select")))
	c.add_child(_option("Campaign", "Pick a save slot, then a night on the city map.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.CAMPAIGN
		app.push(&"campaign_slots")))
	c.add_child(_option("Endless", "The Long Night: generated waves until the party falls.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.ENDLESS
		app.push(&"endless")))
	c.add_child(_option("Roads", "The Road at Dusk for every unlocked hero: replay any beat and light its Gold lamp.", func() -> void:
		app.push(&"roads")))
	c.add_child(_option("Host", "Choose Campaign or Endless, then open a lobby others can join.", func() -> void:
		app.push(&"host")))
	c.add_child(_option("Join by IP", "Join a friend's lobby with their IP address and port.", func() -> void:
		app.push(&"join")))


func on_shown() -> void:
	if notice != null:
		notice.text = app.net_notice
		notice.visible = app.net_notice != ""
		app.net_notice = ""
	super.on_shown()


func _option(text: String, hint: String, action: Callable) -> Control:
	var row: HBoxContainer = UiKit.hbox()
	var b: Button = UiKit.button(text, action)
	b.name = text.replace(" ", "")
	b.custom_minimum_size.x = 280
	row.add_child(b)
	row.add_child(UiKit.dim(hint))
	return row
