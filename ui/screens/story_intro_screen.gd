extends MenuScreen
## Short story intro at the start of each campaign night. Skippable.


func build() -> void:
	var night: int = int(args.get("night", 1))
	var c: VBoxContainer = layout("Night %d" % night)
	c.add_child(UiKit.para("The Bell tolls over Lockhaven and the canals stir. Placeholder intro for night %d; story text arrives with the campaign." % night))
	var skip: Button = UiKit.button("Skip", _continue)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Continue", _continue))


func _continue() -> void:
	app.session.start_lobby(app.settings.get_string("network", "player_name"))
	app.push(&"lobby")
