extends MenuScreen
## Deck view (menus.md, Deck view). Opened before each fight, after rewards,
## and from the pause menu (read only there).

var start_button: Button
var _body: VBoxContainer


func build() -> void:
	var read_only: bool = bool(args.get("read_only", false))
	layout("Deck" + (" (read only)" if read_only else ""))
	_body = UiKit.vbox(8)
	content.add_child(UiKit.scroll(_body))
	if not read_only:
		start_button = UiKit.button("Start fight", func() -> void: app.push(&"fight"))
		start_button.name = "StartFight"
		footer.add_child(start_button)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))


func on_shown() -> void:
	_fill()
	if start_button != null:
		start_button.text = _start_label()
	focus_first()


func _start_label() -> String:
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.TIDE and run.current_node() != null:
		return "Start %s" % run.current_node().display_name
	return "Start fight %d" % (app.session.fight_number + 1)


## Damage per second of cooldown: base damage / cooldown.
static func dps_of_cooldown(card: CardData) -> float:
	if card.cooldown_seconds <= 0.0:
		return 0.0
	return card.base_damage() / card.cooldown_seconds


func _fill() -> void:
	UiKit.clear(_body)
	var d: RunDeck = app.session.run_deck
	if d == null:
		_body.add_child(UiKit.label("No class chosen yet."))
		return
	var r: RulesData = app.rules
	var run: CampaignRun = app.session.campaign
	if run != null and run.phase == CampaignRun.Phase.TIDE and run.current_node() != null:
		_body.add_child(UiKit.header(run.current_node().display_name))
		if app.settings.get_string("gameplay", "hints") != "Off":
			for tide: TideData in run.node_tides():
				if tide.lesson != "":
					_body.add_child(UiKit.dim(tide.lesson))
	_body.add_child(UiKit.header("%s · hand of %d slots" % [d.class_data.display_name, d.class_data.hand_size]))
	var keep_row: HBoxContainer = UiKit.hbox()
	keep_row.add_child(UiKit.label("Keepsakes:"))
	for k: CardData in d.keepsakes:
		keep_row.add_child(UiKit.codex_link(k.display_name, "card/" + k.id, app))
	_body.add_child(keep_row)
	var size_label: Label = UiKit.label("Deck size %d (allowed %d to %d)" % [d.deck.size(), r.deck_min, r.deck_max])
	size_label.name = "DeckSize"
	_body.add_child(size_label)
	for errors: String in d.validate():
		_body.add_child(UiKit.label("Problem: " + errors))
	for g: int in CodexIndex.GROUP_NAMES.size():
		var cards: Array[CardData] = []
		for c: CardData in d.deck:
			if c.group == g:
				cards.append(c)
		if cards.is_empty():
			continue
		_body.add_child(UiKit.header("%s (%d)" % [CodexIndex.GROUP_NAMES[g], cards.size()]))
		var seen: Array[StringName] = []
		for c: CardData in cards:
			if seen.has(c.id):
				continue
			seen.append(c.id)
			var count: int = 0
			for other: CardData in cards:
				if other.id == c.id:
					count += 1
			var row: HBoxContainer = UiKit.hbox()
			var link: Button = UiKit.codex_link("%d × %s" % [count, c.display_name], "card/" + c.id, app)
			link.custom_minimum_size.x = 300
			row.add_child(link)
			row.add_child(UiKit.label("cooldown %s s · %s damage per second of cooldown" % [str(c.cooldown_seconds), str(snappedf(dps_of_cooldown(c), 0.01))]))
			var combos: Array[ComboData] = app.codex.combos_for_elements(app.codex.elements_of_card(c.id))
			for co: ComboData in combos.slice(0, 3):
				row.add_child(UiKit.codex_link(app.codex.title_of("combo/" + co.id), "combo/" + co.id, app))
			_body.add_child(row)
	for bi: int in d.bag_list().size():
		var bag: DiceGroupData = d.bag_list()[bi]
		var reload: float = BagPrice.reload_seconds(r, bag.dice.size())
		var title: String = bag.display_name if not bag.display_name.is_empty() else ("Satchel" if bi == 0 else "Bag %d" % (bi + 1))
		_body.add_child(UiKit.header("%s: %s, %s s" % [title, str(bag.dice.size()) + " dice", str(reload)]))
		for i: int in bag.dice.size():
			var die: DiceData = bag.dice[i]
			if die == null:
				continue
			var odds: Dictionary = CodexIndex.die_odds(die)
			var row: HBoxContainer = UiKit.hbox()
			row.add_child(UiKit.codex_link(die.display_name, "die/" + die.id, app))
			row.add_child(UiKit.label("[%s] · avg pips %s · Essence %d%% · Star %d%% · Crack %d%%" % [" ".join(die.faces), str(snappedf(odds["pips"], 0.01)), roundi(odds["essence"] * 100.0), roundi(odds["star"] * 100.0), roundi(odds["crack"] * 100.0)]))
			_body.add_child(row)
