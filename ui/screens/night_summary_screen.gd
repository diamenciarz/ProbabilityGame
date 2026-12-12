extends MenuScreen
## Night summary (menus.md): fights won, buildings saved, Renown earned,
## unlocks gained with Codex links, and party stats. Continue returns to the
## lobby. Renown is saved to the local UnlockState here.


func build() -> void:
	var won: bool = bool(args.get("won", false))
	var s: MenuSession = app.session
	var c: VBoxContainer = layout("Night %s" % ("won" if won else "lost"), false)
	c.add_child(UiKit.label("Fights won: %d" % s.fights_won))
	c.add_child(UiKit.label("Buildings saved: %d" % s.buildings_saved))
	c.add_child(UiKit.label("Renown earned: %d" % s.renown_earned))
	c.add_child(UiKit.header("Unlocks gained"))
	if s.unlocks_gained.is_empty():
		c.add_child(UiKit.dim("None this night."))
	for k: String in s.unlocks_gained:
		c.add_child(UiKit.codex_link(app.codex.title_of(k), k, app))
	c.add_child(UiKit.header("Party"))
	for stat: String in s.stats:
		c.add_child(UiKit.label("%s: %d" % [stat, int(s.stats[stat])]))
	if s.campaign != null and not s.campaign.relics.is_empty():
		c.add_child(UiKit.header("Relics"))
		for relic: RelicData in s.campaign.relics:
			c.add_child(UiKit.label("%s — %s" % [relic.display_name, relic.flavour]))
	var cont: Button = UiKit.button("Continue", _continue.bind(won))
	cont.name = "Continue"
	footer.add_child(cont)
	_save_progress(won)


func _save_progress(won: bool) -> void:
	var s: MenuSession = app.session
	if s.chosen_class != null:
		app.unlocks.renown[s.chosen_class.id] = int(app.unlocks.renown.get(s.chosen_class.id, 0)) + s.renown_earned
	if s.mode == MenuSession.Mode.ENDLESS:
		app.unlocks.best_wave = maxi(app.unlocks.best_wave, s.fights_won)
	elif won and s.campaign_slot >= 0:
		var cfg: ConfigFile = ConfigFile.new()
		var path: String = "user://campaign_slot_%d.cfg" % (s.campaign_slot + 1)
		cfg.load(path)
		cfg.set_value("campaign", "night", maxi(int(cfg.get_value("campaign", "night", 1)), s.night + 1))
		cfg.save(path)
	app.save_unlocks()


func _continue(_won: bool) -> void:
	var s: MenuSession = app.session
	s.campaign = null
	app.return_to(&"lobby")
	s.start_lobby(app.settings.get_string("network", "player_name"))


func handle_back() -> bool:
	_continue(false)
	return true
