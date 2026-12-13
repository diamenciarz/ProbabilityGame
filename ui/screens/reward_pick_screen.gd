extends MenuScreen
## Reward pick after each fight (menus.md, Reward pick): one of two Satchel
## dice, or Patch Up (a heal), or Skip. Then back to the deck view.

var dice_offers: Array[DiceData] = []
var _replace: OptionButton


func build() -> void:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		_build_campaign(run)
		return
	var c: VBoxContainer = layout("Choose a reward", false)
	var s: MenuSession = app.session
	var d: RunDeck = s.run_deck
	c.add_child(UiKit.header("A Satchel die"))
	var known: Array[DiceData] = []
	for die: DiceData in app.codex.dice:
		if not app.codex.is_locked("die/" + die.id):
			known.append(die)
	for i: int in mini(app.rules.reward_dice_choices, known.size()):
		dice_offers.append(known.pop_at(s.rng.pick_index(known.size())))
	var current: PackedStringArray = PackedStringArray()
	if d.satchel != null:
		for die: DiceData in d.satchel.dice:
			current.append(die.display_name if die != null else "?")
	_replace = UiKit.option_row(c, "Replace in Satchel", current, 0, func(_i: int) -> void: pass)
	var dice_row: HBoxContainer = UiKit.hbox(24)
	if d.satchel != null:
		for i: int in d.satchel.dice.size():
			if d.satchel.dice[i] != null:
				dice_row.add_child(_die_box(d.satchel.dice[i], "Current", Callable()))
	for die: DiceData in dice_offers:
		dice_row.add_child(_die_box(die, "Offer", _take_die.bind(die)))
	c.add_child(dice_row)

	c.add_child(UiKit.dim("Finished: none yet (you are choosing)."))
	footer.add_child(_patch_up_button())
	var skip: Button = UiKit.button("Skip", _done)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


func _build_campaign(run: CampaignRun) -> void:
	var c: VBoxContainer = layout("Choose a reward", false)
	var d: RunDeck = app.session.run_deck
	run.party_size = maxi(app.session.players.size(), 1)
	run.prepare_offers(d, _known_dice())
	if not run.pending_dice.is_empty() or not run.pending_etchings.is_empty():
		c.add_child(UiKit.header("A Satchel die"))
		var current: PackedStringArray = PackedStringArray()
		if d.satchel != null:
			for die: DiceData in d.satchel.dice:
				current.append(die.display_name if die != null else "?")
		_replace = UiKit.option_row(c, "Satchel die", current, 0, func(_i: int) -> void: pass)
		var dice_row: HBoxContainer = UiKit.hbox(24)
		for die: DiceData in run.pending_dice:
			dice_row.add_child(_die_box(die, "Offer", _take_die.bind(die)))
		for etching: EtchingData in run.pending_etchings:
			dice_row.add_child(_etching_box(etching))
		c.add_child(dice_row)
	if not run.pending_relics.is_empty():
		c.add_child(UiKit.header("Or a relic"))
		var relic_row: HBoxContainer = UiKit.hbox(24)
		for relic: RelicData in run.pending_relics:
			relic_row.add_child(_relic_box(relic))
		c.add_child(relic_row)
	footer.add_child(_patch_up_button())
	var skip: Button = UiKit.button("Skip", _done)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


func _known_dice() -> Array[DiceData]:
	var known: Array[DiceData] = []
	for die: DiceData in app.codex.dice:
		if not app.codex.is_locked("die/" + die.id):
			known.append(die)
	return known


func _etching_box(etching: EtchingData) -> Control:
	var box: VBoxContainer = UiKit.vbox(4)
	box.custom_minimum_size.x = 280
	box.add_child(UiKit.label(etching.display_name))
	box.add_child(UiKit.dim("Replace %s with %s" % [", ".join(etching.remove_faces), etching.add_face]))
	var take: Button = UiKit.button("Take etching", _take_etching.bind(etching))
	take.name = "TakeEtching_" + String(etching.id)
	box.add_child(take)
	return box


func _relic_box(relic: RelicData) -> Control:
	var box: VBoxContainer = UiKit.vbox(4)
	box.custom_minimum_size.x = 280
	box.add_child(UiKit.header(relic.display_name))
	box.add_child(UiKit.dim(relic.flavour))
	var take: Button = UiKit.button("Take relic", _take_relic.bind(relic))
	take.name = "TakeRelic_" + String(relic.id)
	box.add_child(take)
	return box


func _take_etching(etching: EtchingData) -> void:
	var index: int = _replace.selected if _replace != null else 0
	if app.session.campaign.apply_etching(etching, index, app.session.run_deck):
		_done()


func _take_relic(relic: RelicData) -> void:
	if app.session.campaign.apply_relic(relic):
		_done()


func _die_box(die: DiceData, heading: String, on_take: Callable) -> Control:
	var box: VBoxContainer = UiKit.vbox(4)
	var odds: Dictionary = CodexIndex.die_odds(die)
	box.add_child(UiKit.label("%s: %s" % [heading, die.display_name]))
	box.add_child(UiKit.dim("[%s]\navg pips %s\nEssence %d%% · Star %d%% · Crack %d%%" % [" ".join(die.faces), str(snappedf(odds["pips"], 0.01)), roundi(odds["essence"] * 100.0), roundi(odds["star"] * 100.0), roundi(odds["crack"] * 100.0)]))
	if on_take.is_valid():
		box.add_child(UiKit.button("Take die", on_take))
	return box


func _take_die(die: DiceData) -> void:
	var index: int = maxi(_replace.selected, 0) if _replace != null else 0
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		if run.apply_die(die, index, app.session.run_deck):
			_done()
		return
	app.session.run_deck.swap_satchel_die(index, die)
	_done()


func _patch_up_button() -> Button:
	var heal: Button = UiKit.button("Patch Up (heal %d%%)" % app.rules.patch_up_heal_percent, _patch_up)
	heal.name = "PatchUp"
	return heal


## Heals instead of taking a die or relic.
func _patch_up() -> void:
	app.session.run_hp.patch_up(app.rules)
	_done()


func _done() -> void:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		if not run.reward_resolved:
			run.skip_reward()
		run.finish_reward()
		app.return_to(&"tallow_map")
		return
	app.return_to(&"deck_view")


## Leaving without a choice is a Skip, so ask first.
func has_unsaved_choice() -> bool:
	return true


func handle_back() -> bool:
	app.ask_confirm("Skip this reward?", _done)
	return true
