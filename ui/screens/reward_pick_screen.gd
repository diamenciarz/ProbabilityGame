extends MenuScreen
## Reward pick after each fight (menus.md, Reward pick): three card offers,
## or one of two Satchel dice, or Skip. Then a Workshop if one is due, else
## back to the deck view.

var offers: Array[CardData] = []
var dice_offers: Array[DiceData] = []
var _replace: OptionButton


func build() -> void:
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
	var skip: Button = UiKit.button("Skip", _done)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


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
			if (mine.has(String(co.element_a)) and theirs.has(String(co.element_b))) or (mine.has(String(co.element_b)) and theirs.has(String(co.element_a))):
				tags.append("%s (with %s)" % [co.display_name, p.get("name", "?")])
	return tags


func _take_card(card: CardData) -> void:
	app.session.run_deck.add_card(card)
	_done()


func _take_die(die: DiceData) -> void:
	app.session.run_deck.swap_satchel_die(maxi(_replace.selected, 0), die)
	_done()


func _done() -> void:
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
