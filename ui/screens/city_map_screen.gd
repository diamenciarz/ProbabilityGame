extends MenuScreen
## Campaign city map: pick a night (menus.md, Play). Placeholder list until
## the map art exists; nights after the one reached are locked.

const NIGHTS_SHOWN: int = 5


func build() -> void:
	var c: VBoxContainer = layout("Lockhaven: choose a night")
	c.add_child(UiKit.dim("Placeholder city map. Each night opens with a short story intro."))
	var slot: int = int(args.get("slot", 0))
	var reached: int = maxi(preload("res://ui/screens/campaign_slots_screen.gd").slot_night(slot), 1)
	for n: int in range(1, NIGHTS_SHOWN + 1):
		var b: Button = UiKit.button("Night %d" % n, _pick.bind(n))
		b.name = "Night%d" % n
		b.disabled = n > reached
		if b.disabled:
			b.tooltip_text = "Win night %d first" % (n - 1)
		c.add_child(b)


func _pick(night: int) -> void:
	app.session.night = night
	# Night 1 is the Tallow Reach. The host owns the run (solo is a host).
	# Lobby and class select come first; the intro plays after the class is locked.
	if night == 1 and app.session.hosting:
		app.session.mode = MenuSession.Mode.CAMPAIGN
		app.session.campaign = CampaignRun.start(NightContent.load_night(), app.session.rng)
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.session.campaign.party_size = maxi(app.session.players.size(), 1)
		app.push(&"lobby")
		return
	app.push(&"story_intro", {"night": night})
