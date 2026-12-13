extends MenuScreen
## Reward pick after each fight (menus.md, Reward pick): three card offers,
## or one of two Satchel dice, or Patch Up, or Skip. Then a Workshop if one
## is due, else back to the deck view.

var offers: Array[CardData] = []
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
	var pool: Array[CardData] = []
	for card: CardData in app.codex.cards:
		var owners: Array[ClassData] = app.codex.owners_of(card.id)
		var mine: bool = owners.is_empty()
		for o: ClassData in owners:
			if o.id == d.class_data.id:
				mine = true
		if not app.codex.is_locked("card/" + card.id) and mine:
			pool.append(card)
	offers = d.draft_offer(pool, s.rng)
	c.add_child(UiKit.header("Cards"))
	var row: HBoxContainer = UiKit.hbox(24)
	for card: CardData in offers:
		row.add_child(_card_offer(card))
	c.add_child(row)

	c.add_child(UiKit.header("Or a Satchel die"))
	var known: Array[DiceData] = []
	for die: DiceData in app.codex.dice:
		if not app.codex.is_locked("die/" + die.id):
			known.append(die)
	for i: int in mini(app.rules.draft_dice_choices, known.size()):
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
	_add_patch_up(c)
	var skip: Button = UiKit.button("Skip", _done)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


func _build_campaign(run: CampaignRun) -> void:
	var c: VBoxContainer = layout("Choose a reward", false)
	var d: RunDeck = app.session.run_deck
	run.party_size = maxi(app.session.players.size(), 1)
	run.prepare_offers(d, _class_cards(), _known_dice())
	if not run.pending_cards.is_empty():
		c.add_child(UiKit.header("Cards"))
		var row: HBoxContainer = UiKit.hbox(24)
		for card: CardData in run.pending_cards:
			row.add_child(_card_offer(card))
		c.add_child(row)
	if not run.pending_dice.is_empty() or not run.pending_etchings.is_empty():
		c.add_child(UiKit.header("Or a Satchel die"))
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
	_add_patch_up(c)
	var skip: Button = UiKit.button("Skip", _done)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


func _class_cards() -> Array[CardData]:
	var pool: Array[CardData] = []
	var class_id: StringName = app.session.run_deck.class_data.id
	for card: CardData in app.codex.cards:
		var owners: Array[ClassData] = app.codex.owners_of(card.id)
		var mine: bool = owners.is_empty()
		for o: ClassData in owners:
			if o.id == class_id:
				mine = true
		if not app.codex.is_locked("card/" + card.id) and mine:
			pool.append(card)
	return pool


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


func _card_offer(card: CardData) -> Control:
	var box: VBoxContainer = UiKit.vbox(6)
	box.custom_minimum_size.x = 360
	var d: RunDeck = app.session.run_deck
	box.add_child(UiKit.header(card.display_name))
	box.add_child(UiKit.label("%s · cooldown %s s" % [CodexIndex.GROUP_NAMES[card.group], str(card.cooldown_seconds)]))
	var before: float = average_cooldown(d.deck)
	var after_deck: Array[CardData] = d.deck.duplicate()
	after_deck.append(card)
	var delta: float = average_cooldown(after_deck) - before
	box.add_child(UiKit.dim("Deck average cooldown %s s → %s s (%+.2f)" % [str(snappedf(before, 0.01)), str(snappedf(average_cooldown(after_deck), 0.01)), delta]))
	for tag: String in party_combo_tags(card):
		box.add_child(UiKit.label("Party combo: " + tag))
	var take: Button = UiKit.button("Take", _take_card.bind(card))
	take.name = "Take_" + String(card.id)
	box.add_child(take)
	box.add_child(UiKit.codex_link("Codex", "card/" + card.id, app))
	return box


func _die_box(die: DiceData, heading: String, on_take: Callable) -> Control:
	var box: VBoxContainer = UiKit.vbox(4)
	var odds: Dictionary = CodexIndex.die_odds(die)
	box.add_child(UiKit.label("%s: %s" % [heading, die.display_name]))
	box.add_child(UiKit.dim("[%s]\navg pips %s\nEssence %d%% · Star %d%% · Crack %d%%" % [" ".join(die.faces), str(snappedf(odds["pips"], 0.01)), roundi(odds["essence"] * 100.0), roundi(odds["star"] * 100.0), roundi(odds["crack"] * 100.0)]))
	if on_take.is_valid():
		box.add_child(UiKit.button("Take die", on_take))
	return box


static func average_cooldown(cards: Array[CardData]) -> float:
	if cards.is_empty():
		return 0.0
	var total: float = 0.0
	for c: CardData in cards:
		total += c.cooldown_seconds
	return total / cards.size()


## "Combo name (with Teammate)" for each combo this card can start or finish
## with an element a teammate's class brings.
func party_combo_tags(card: CardData) -> PackedStringArray:
	var tags: PackedStringArray = PackedStringArray()
	var mine: PackedStringArray = app.codex.elements_of_card(card.id)
	for p: Dictionary in app.session.players:
		if bool(p.get("local", false)):
			continue
		var cls: ClassData = app.codex.find_class(p.get("class_id", &""))
		if cls == null:
			continue
		var theirs: PackedStringArray = app.codex.elements_of_class(cls.id)
		for co: ComboData in app.codex.combos:
			if (mine.has(String(co.primer)) and theirs.has(String(co.detonator))) or (mine.has(String(co.detonator)) and theirs.has(String(co.primer))):
				tags.append("%s (with %s)" % [co.display_name, p.get("name", "?")])
	return tags


func _take_card(card: CardData) -> void:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		if run.apply_card(card, app.session.run_deck):
			_done()
		return
	app.session.run_deck.add_card(card)
	_done()


func _take_die(die: DiceData) -> void:
	var index: int = maxi(_replace.selected, 0) if _replace != null else 0
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		if run.apply_die(die, index, app.session.run_deck):
			_done()
		return
	app.session.run_deck.swap_satchel_die(index, die)
	_done()


func _add_patch_up(parent: VBoxContainer) -> void:
	parent.add_child(UiKit.header("Or Patch Up"))
	var percent: int = app.rules.patch_up_heal_percent
	parent.add_child(UiKit.dim("Skip the card. Heal another %d%% of max HP." % percent))
	var b: Button = UiKit.button("Patch Up", _patch_up)
	b.name = "PatchUp"
	parent.add_child(b)


## No card. Heals patch_up_heal_percent of max HP, capped.
func _patch_up() -> void:
	var carry: NightRun = app.session.hp_carry
	var max_hp: int = carry.max_for(0)
	if max_hp > 0:
		carry.patch_up(0, max_hp, app.rules)
		app.session.persist_carried_hp()
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		run.take_patch_up()
	_done()


func _done() -> void:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.REWARD:
		if not run.reward_resolved:
			run.skip_reward()
		run.finish_reward()
		app.return_to(&"tallow_map")
		return
	var s: MenuSession = app.session
	app.return_to(&"deck_view")
	if s.run_deck.workshop_after(s.fight_number, s.mode == MenuSession.Mode.ENDLESS):
		app.push(&"workshop")


## Leaving without a choice is a Skip, so ask first.
func has_unsaved_choice() -> bool:
	return true


func handle_back() -> bool:
	app.ask_confirm("Skip this reward?", _done)
	return true
