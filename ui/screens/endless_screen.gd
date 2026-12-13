extends MenuScreen
## Endless: The Long Night. Generated waves until the party falls. Shows the
## best wave reached. The run draws on the campaign's bag pool (docs/campaign/
## long-night.md 5.2), so the party first picks the campaign slot whose pool it
## plays from; the mode opens once that campaign has cleared Night 1.

var _slot_buttons: Array[Button] = []
var _chosen: Label
var _open: Button


func build() -> void:
	var c: VBoxContainer = layout("The Long Night")
	c.add_child(UiKit.label("Generated waves until the party falls."))
	var best: Label = UiKit.header("Best wave reached: %d" % app.unlocks.best_wave)
	best.name = "BestWave"
	c.add_child(best)
	c.add_child(UiKit.dim("The party takes its bags from a campaign's pool, and bags won here go back into it. The Long Night opens when the campaign has cleared Night 1."))
	var catalog: BagCatalog = BagCatalog.scan()
	var nights: NightList = NightList.load_default()
	for i: int in CampaignSave.SLOTS:
		var save: CampaignSave = CampaignSave.load_or_new(CampaignSave.slot_path(i), catalog, nights)
		var open: bool = LongNightBags.is_open(save)
		var text: String = "Slot %d: %d bags in the pool" % [i + 1, save.pool_size()] if open else "Slot %d: clear Night 1 to open the Long Night" % [i + 1]
		var b: Button = UiKit.button(text, _pick.bind(i, save))
		b.name = "LongSlot%d" % (i + 1)
		b.disabled = not open
		_slot_buttons.append(b)
		c.add_child(b)
	_chosen = UiKit.dim("Choose a campaign slot.")
	_chosen.name = "Chosen"
	c.add_child(_chosen)
	_open = UiKit.button("Open lobby", func() -> void:
		app.session.mode = MenuSession.Mode.ENDLESS
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.push(&"lobby"))
	_open.name = "OpenLobby"
	_open.disabled = true
	c.add_child(_open)


func _pick(slot: int, save: CampaignSave) -> void:
	app.session.mode = MenuSession.Mode.ENDLESS
	app.session.campaign_slot = slot
	app.session.save = save
	app.session.campaign = null
	_chosen.text = "Playing from slot %d." % (slot + 1)
	_open.disabled = false
