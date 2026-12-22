extends MenuScreen
## Between Long Night waves: the next wave's district, arena, objective and
## threat. The host's Continue starts the fight for everyone.

func build() -> void:
	var run: LongNightRun = app.session.long_night
	if run != null:
		var party: int = maxi(app.session.players.size(), 1)
		if party != run.party_size:
			run.set_party_size(party)
	var w: LongNightWave = run.current if run != null else null
	var title: String = "Wave %d" % (run.wave if run != null else 1)
	var c: VBoxContainer = layout(title)
	if w == null:
		c.add_child(UiKit.label("No wave is ready."))
		return
	c.add_child(UiKit.header(w.district_name))
	c.add_child(UiKit.label("Arena: %s" % w.arena_name))
	c.add_child(UiKit.label("Objective: %s" % _objective(w.objective)))
	if w.bell:
		var deeper: String = "" if w.deeper_loop <= 0 else " · Deeper ×%d" % w.deeper_loop
		c.add_child(UiKit.label("Bell wave: %s%s" % [w.boss_name, deeper]))
	else:
		c.add_child(UiKit.label("Threat: %d" % w.threat))
		if w.elite_count > 0:
			c.add_child(UiKit.label("Elites: %s" % ", ".join(w.elite_labels)))
		if w.guest_id != &"":
			c.add_child(UiKit.dim("Guest: %s" % String(w.guest_id).replace("_", " ")))
	if w.deepening > 0:
		c.add_child(UiKit.label("Deepening: +%d intent damage" % w.deepening))
	c.add_child(UiKit.dim("Watch %d · score %d" % [w.watch, run.score]))
	if app.net_flow.follows_host():
		var wait: Label = UiKit.dim("Waiting for the host to continue")
		wait.name = "WaitingForHost"
		footer.add_child(wait)
		return
	var cont: Button = UiKit.button("Continue", _continue)
	cont.name = "Continue"
	footer.add_child(cont)
	var end_night: Button = UiKit.button("End the night", _end_night)
	end_night.name = "EndNight"
	footer.add_child(end_night)


func _objective(o: EncounterData.Objective) -> String:
	match o:
		EncounterData.Objective.CLEAR:
			return "Clear"
		EncounterData.Objective.DEFEND:
			return "Defend"
		EncounterData.Objective.HOLD:
			return "Hold"
		EncounterData.Objective.PROTECT_CITIZENS:
			return "Protect citizens"
		EncounterData.Objective.DESTROY:
			return "Destroy"
	return "Clear"


func _continue() -> void:
	var run: LongNightRun = app.session.long_night
	if run == null:
		return
	run.begin_fight()
	if run.current != null and run.current.encounter != null:
		app.session.long_night_encounter = LongNightEncounter.pack(run.current.encounter)
	app.session.fight_seed = run.fight_seed()
	app.session.quick_fight = false
	_persist()
	app.pop()
	app.push(&"fight")


func _end_night() -> void:
	var run: LongNightRun = app.session.long_night
	if run != null:
		run.abandon()
	app.push(&"story_intro", {"sequence": "long_night_end"})


func _persist() -> void:
	var s: MenuSession = app.session
	if s.save != null and s.long_night != null and s.hosting:
		s.save.long_night = s.long_night.to_dict()
		if s.campaign_slot >= 0:
			s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
