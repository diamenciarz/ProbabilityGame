extends MenuScreen
## Play (menus.md, Play): Campaign, Endless, Host, Join by IP. Solo play is a
## host with no clients.


func build() -> void:
	var c: VBoxContainer = layout("Play")
	c.add_child(_option("Campaign", "Pick a save slot, then a night on the city map.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.CAMPAIGN
		app.push(&"campaign_slots")))
	c.add_child(_option("Endless", "The Long Night: generated waves until the party falls.", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.ENDLESS
		app.push(&"endless")))
	c.add_child(_option("Host", "Choose Campaign or Endless, then open a lobby others can join.", func() -> void:
		app.push(&"host")))
	c.add_child(_option("Join by IP", "Join a friend's lobby with their IP address and port.", func() -> void:
		app.push(&"join")))


func _option(text: String, hint: String, action: Callable) -> Control:
	var row: HBoxContainer = UiKit.hbox()
	var b: Button = UiKit.button(text, action)
	b.name = text.replace(" ", "")
	b.custom_minimum_size.x = 280
	row.add_child(b)
	row.add_child(UiKit.dim(hint))
	return row
