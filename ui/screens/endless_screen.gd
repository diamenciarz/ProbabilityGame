extends MenuScreen
## Endless: The Long Night. Generated waves until the party falls. Shows the
## best wave reached.


func build() -> void:
	var c: VBoxContainer = layout("The Long Night")
	c.add_child(UiKit.label("Generated waves until the party falls. A Workshop opens every few waves."))
	var best: Label = UiKit.header("Best wave reached: %d" % app.unlocks.best_wave)
	best.name = "BestWave"
	c.add_child(best)
	var start: Button = UiKit.button("Open lobby", func() -> void:
		app.session.mode = MenuSession.Mode.ENDLESS
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.push(&"lobby"))
	start.name = "OpenLobby"
	c.add_child(start)
