extends MenuScreen
## Night summary (menus.md, docs/campaign/first-night.md 3.7): fights won,
## buildings saved, citizens brought home, the best moment of each won fight,
## the bags a cleared Night put into the pool, unlocks gained with Codex links
## (a class the Night opens, a Codex entry it makes Seen), and party stats.
## Each awarded bag arrives closed and is revealed one after another (`BagReveal`);
## any key or click skips to the end. Continue returns to the lobby. A win is
## recorded in the campaign save here: the clear, the awarded bags, and every
## bag back in the pool.

## The reveals of the awarded bags, in the order they play.
var reveals: Array[BagReveal] = []
var _next_reveal: int = 0


func build() -> void:
	var won: bool = bool(args.get("won", false))
	var s: MenuSession = app.session
	# Cache Long Night labels before _save_progress nulls the run.
	var reached: int = s.long_night.waves_cleared if s.long_night != null else s.fights_won
	var long_night_score: int = s.long_night.score if s.long_night != null else 0
	var long_night_fathom: int = s.long_night.fathom if s.long_night != null else s.fathom
	var long_night_party: int = s.long_night.party_size if s.long_night != null else maxi(s.players.size(), 1)
	var show_long_night: bool = s.mode == MenuSession.Mode.ENDLESS and s.long_night != null
	_save_progress(won)
	var title: String = "The Long Night: wave %d" % reached if s.mode == MenuSession.Mode.ENDLESS else "Night %s" % ("won" if won else "lost")
	layout(title, false)
	dress_screen_art(AssetLookup.outcome_backdrop(won), AssetLookup.outcome_banner(won))
	var c: VBoxContainer = scroll_body()
	c.add_child(UiKit.label("Fights won: %d" % s.fights_won))
	if show_long_night:
		var score_line: Label = UiKit.label("Score: %d" % long_night_score)
		score_line.name = "LongNightScore"
		c.add_child(score_line)
		var party_line: Label = UiKit.label("Fathom %d · party %d" % [long_night_fathom, long_night_party])
		party_line.name = "LongNightParty"
		c.add_child(party_line)
	c.add_child(UiKit.label("Buildings saved: %d" % s.buildings_saved))
	if s.mode == MenuSession.Mode.CAMPAIGN:
		var home: Label = UiKit.label("Citizens brought home: %d" % s.citizens_home)
		home.name = "CitizensHome"
		c.add_child(home)
		if not s.fight_moments.is_empty():
			c.add_child(UiKit.header("Best moments"))
			var moments: VBoxContainer = UiKit.vbox(4)
			moments.name = "Moments"
			c.add_child(moments)
			for row: Dictionary in s.fight_moments:
				moments.add_child(UiKit.para("%s: %s" % [row.get("fight", ""), row.get("moment", "")]))
	if (won or s.mode == MenuSession.Mode.ENDLESS) and s.save != null:
		c.add_child(UiKit.header("Bags for the pool"))
		if s.bags_awarded.is_empty():
			c.add_child(UiKit.dim("None this time."))
		else:
			c.add_child(_reveal_grid(s))
		var next: NightList.Entry = s.save.nights.entry(s.night + 1) if s.mode == MenuSession.Mode.CAMPAIGN else null
		if next != null:
			c.add_child(UiKit.dim("Night %d, %s, is open." % [next.number, next.display_name]))
	c.add_child(UiKit.header("Unlocks gained"))
	if s.unlocks_gained.is_empty():
		c.add_child(UiKit.dim("None this night."))
	for k: String in s.unlocks_gained:
		c.add_child(UiKit.codex_link(unlock_text(k), k, app))
	c.add_child(UiKit.header("Party"))
	for stat: String in s.stats:
		c.add_child(UiKit.label("%s: %d" % [stat, int(s.stats[stat])]))
	var cont: Button = UiKit.button("Continue", _continue.bind(won))
	cont.name = "Continue"
	if app.net_flow.follows_host():
		cont.disabled = true
		cont.tooltip_text = "The host continues"
	footer.add_child(cont)


## The awarded bags as cards in two columns, each with its reveal. The first
## starts at once; each next one starts when the one before it finishes.
func _reveal_grid(s: MenuSession) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.name = "Awards"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 32)
	grid.add_theme_constant_override(&"v_separation", 12)
	var cfg: BagGenData = BagGenData.load_default()
	var reduced: bool = app.settings.get_bool("accessibility", "reduced_motion")
	for id: StringName in s.bags_awarded:
		var bag: BagData = s.save.bag(id)
		if bag == null:
			continue
		var r: BagReveal = BagReveal.create(bag, cfg.rarity(bag.rarity) if cfg != null else null, reduced)
		reveals.append(r)
		grid.add_child(r)
	for i: int in reveals.size():
		reveals[i].finished.connect(_play_next)
	_play_next.call_deferred()
	return grid


func _play_next() -> void:
	if _next_reveal < reveals.size():
		var r: BagReveal = reveals[_next_reveal]
		_next_reveal += 1
		if is_instance_valid(r) and r.is_inside_tree():
			r.play()


## Any key or click: every reveal jumps to its end.
func skip_reveals() -> void:
	_next_reveal = reveals.size()
	for r: BagReveal in reveals:
		if is_instance_valid(r):
			r.skip()


func _unhandled_input(event: InputEvent) -> void:
	if reveals.is_empty():
		return
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		var playing: bool = false
		for r: BagReveal in reveals:
			playing = playing or (is_instance_valid(r) and not r.done)
		if playing:
			skip_reveals()
			get_viewport().set_input_as_handled()


## Endless keeps its best wave. A campaign Night, won or lost, sends every bag
## back to the pool; a win also records the clear and awards one bag per hero.
func _save_progress(won: bool) -> void:
	var s: MenuSession = app.session
	if s.mode == MenuSession.Mode.ENDLESS:
		var reached: int = s.long_night.waves_cleared if s.long_night != null else s.fights_won
		app.unlocks.best_wave = maxi(app.unlocks.best_wave, reached)
		if s.save != null and s.campaign_slot >= 0:
			# The Long Night draws on the campaign's pool: every Bell wave
			# cleared awards one bag per hero, and every bag goes back.
			var party: int = maxi(s.players.size(), 1)
			if s.long_night != null:
				s.bags_awarded = s.long_night.bags_won.duplicate()
				if s.bags_awarded.is_empty():
					s.bags_awarded = s.long_night.bags_awarded.duplicate()
				s.save.bank_long_night(party, s.long_night.score, reached)
			else:
				s.bags_awarded = LongNightBags.award_run(BagGenData.load_default(), s.save, s.fights_won, party, s.fathom, s.rng)
			LongNightBags.finish_run(s.save)
			s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
			if app.lobby.campaign != null:
				app.lobby.publish_campaign()
		s.long_night = null
	elif s.save != null and s.campaign_slot >= 0:
		s.bags_awarded.clear()
		var classes_before: PackedStringArray = s.save.classes_unlocked.duplicate()
		var seen_before: PackedStringArray = s.save.codex_seen.duplicate()
		if won and s.save.record_clear(s.night, s.fathom):
			for id: String in s.save.classes_unlocked:
				if not classes_before.has(id):
					_gain("class/" + id)
			for key: String in s.save.codex_seen:
				if not seen_before.has(key):
					_gain(key)
			var party: int = maxi(s.players.size(), 1)
			s.bags_awarded = BagAwards.put_in_pool(s.save, BagAwards.for_night(BagGenData.load_default(), s.night, party, s.fathom, s.rng))
		s.save.return_bags()
		s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
		if app.lobby.campaign != null:
			app.lobby.publish_campaign()
	if won and s.mode == MenuSession.Mode.CAMPAIGN:
		# The profile's own record, for every player (a client too): Skip
		# lessons asks whether each player has cleared Night 1.
		app.unlocks.mark_cleared(s.night)
	app.save_unlocks()
	app.refresh_codex_campaigns()


## "Scrap Shepherd joins the defence" for a class the campaign opened, "Seen in
## the Codex: The Half-Drowned" for an entry the story showed, else the title.
func unlock_text(key: String) -> String:
	var title: String = app.codex.title_of(key)
	var s: CampaignSave = app.session.save
	if key.begins_with("class/") and s != null and s.is_class_unlocked(StringName(key.trim_prefix("class/"))):
		return "%s joins the defence" % title
	if s != null and s.codex_seen.has(key) and app.codex.state_of(key) == UnlockState.State.SEEN:
		return "Seen in the Codex: %s" % title
	return title


func _gain(key: String) -> void:
	if not app.session.unlocks_gained.has(key):
		app.session.unlocks_gained.append(key)


func _continue(_won: bool) -> void:
	var s: MenuSession = app.session
	# A network game: the host takes everyone back to the net lobby.
	if app.net_flow.follows_host():
		return
	s.campaign = null
	if app.net_flow.in_game():
		app.return_to(&"net_lobby")
		return
	app.return_to(&"lobby")
	s.start_lobby(app.settings.get_string("network", "player_name"))


func handle_back() -> bool:
	_continue(false)
	return true
