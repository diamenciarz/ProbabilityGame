extends MenuScreen
## Rest after a Long Night Bell wave: full heal, bag trades, next Watch's
## district, home roster and Deepening count.

func build() -> void:
	var run: LongNightRun = app.session.long_night
	var c: VBoxContainer = layout("Rest")
	dress_screen_art(AssetLookup.long_night_rest_backdrop(), AssetLookup.long_night_rest_banner())
	c.add_child(UiKit.para("The party rests at a lamplit stop. Every hero heals to full HP."))
	if run != null:
		var next_watch: int = run.watch + 1
		var district: DistrictData = run.generator.district_for(next_watch, run.unlocked)
		c.add_child(UiKit.header("Next Watch: %s" % district.display_name))
		var names: PackedStringArray = PackedStringArray()
		for id: String in district.home_roster:
			names.append(id.replace("_", " "))
		c.add_child(UiKit.para("Home roster: %s" % ", ".join(names)))
		var deepen: int = run.cfg.deepening_at(run.wave + 1)
		c.add_child(UiKit.label("Deepening: %d" % deepen))
		c.add_child(UiKit.dim("Score %d · waves cleared %d" % [run.score, run.waves_cleared]))
		if not run.bags_awarded.is_empty():
			c.add_child(UiKit.header("Bags awarded"))
			for id: StringName in run.bags_awarded:
				var bag: BagData = app.session.save.bag(id) if app.session.save != null else null
				c.add_child(UiKit.label(bag.display_name if bag != null else String(id)))
	if app.session.save != null:
		var bags: Button = UiKit.button("Bag pool", func() -> void: app.push(&"bag_pool", {"next": "view"}))
		bags.name = "BagPool"
		c.add_child(bags)
	if app.net_flow.follows_host():
		var wait: Label = UiKit.dim("Waiting for the host to continue")
		wait.name = "WaitingForHost"
		footer.add_child(wait)
		return
	var cont: Button = UiKit.button("Continue", _continue)
	cont.name = "Continue"
	footer.add_child(cont)


func on_shown() -> void:
	app.session.run_hp.reset()
	super.on_shown()


func _continue() -> void:
	var run: LongNightRun = app.session.long_night
	if run == null:
		return
	run.bags_awarded.clear()
	run.finish_rest()
	app.session.run_hp.reset()
	if app.session.save != null and app.session.hosting:
		app.session.save.long_night = run.to_dict()
		if app.session.campaign_slot >= 0:
			app.session.save.save_to(CampaignSave.slot_path(app.session.campaign_slot))
	app.pop()
	app.push(&"wave_preview")
