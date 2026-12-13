extends MenuScreen
## Night summary (menus.md): fights won, buildings saved, the bags a cleared
## Night put into the pool, unlocks gained with Codex links, and party stats.
## Continue returns to the lobby. A win is recorded in the campaign save here:
## the clear, the awarded bags, and every bag back in the pool.


func build() -> void:
	var won: bool = bool(args.get("won", false))
	var s: MenuSession = app.session
	_save_progress(won)
	var c: VBoxContainer = layout("Night %s" % ("won" if won else "lost"), false)
	c.add_child(UiKit.label("Fights won: %d" % s.fights_won))
	c.add_child(UiKit.label("Buildings saved: %d" % s.buildings_saved))
	if won and s.save != null:
		c.add_child(UiKit.header("Bags for the pool"))
		for id: StringName in s.bags_awarded:
			var bag: BagData = s.save.catalog.bag(id)
			if bag != null:
				c.add_child(UiKit.label("%s · %s · %s s" % [bag.name, String(bag.rarity).capitalize(), str(bag.cooldown_seconds)]))
		if s.bags_awarded.is_empty():
			c.add_child(UiKit.dim("None this time."))
		var next: NightList.Entry = s.save.nights.entry(s.night + 1)
		if next != null:
			c.add_child(UiKit.dim("Night %d, %s, is open." % [next.number, next.display_name]))
	c.add_child(UiKit.header("Unlocks gained"))
	if s.unlocks_gained.is_empty():
		c.add_child(UiKit.dim("None this night."))
	for k: String in s.unlocks_gained:
		c.add_child(UiKit.codex_link(app.codex.title_of(k), k, app))
	c.add_child(UiKit.header("Party"))
	for stat: String in s.stats:
		c.add_child(UiKit.label("%s: %d" % [stat, int(s.stats[stat])]))
	var cont: Button = UiKit.button("Continue", _continue.bind(won))
	cont.name = "Continue"
	footer.add_child(cont)


## Endless keeps its best wave. A campaign Night, won or lost, sends every bag
## back to the pool; a win also records the clear and awards one bag per hero.
func _save_progress(won: bool) -> void:
	var s: MenuSession = app.session
	if s.mode == MenuSession.Mode.ENDLESS:
		app.unlocks.best_wave = maxi(app.unlocks.best_wave, s.fights_won)
	elif s.save != null and s.campaign_slot >= 0:
		s.bags_awarded.clear()
		if won and s.save.record_clear(s.night, s.fathom):
			var party: int = maxi(s.players.size(), 1)
			var entry: NightList.Entry = s.save.nights.entry(s.night)
			s.bags_awarded = BagAwards.draw(s.save.catalog, entry, party, s.fathom, s.rng)
			for id: StringName in s.bags_awarded:
				s.save.award(id)
		s.save.return_bags()
		s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
		if app.lobby.campaign != null:
			app.lobby.publish_campaign()
	app.save_unlocks()


func _continue(_won: bool) -> void:
	var s: MenuSession = app.session
	s.campaign = null
	app.return_to(&"lobby")
	s.start_lobby(app.settings.get_string("network", "player_name"))


func handle_back() -> bool:
	_continue(false)
	return true
