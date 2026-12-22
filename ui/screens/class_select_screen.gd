extends MenuScreen
## Class select (menus.md, Class select): one tile per ClassData in data/
## (classes the campaign has not opened as silhouettes with their unlock hint;
## a class the story has shown keeps its name), the selected class's panel,
## and Confirm, which locks the class for this night. Six classes are open
## from the start; the rest open as the campaign wins Nights
## (`CodexIndex.class_open`).

var selected: ClassData
var confirm_button: Button
var _tiles: HFlowContainer
var _panel: VBoxContainer


func build() -> void:
	app.refresh_codex_campaigns()
	layout("Choose your class")
	var cols: HBoxContainer = UiKit.hbox(32)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(cols)
	# The tiles wrap to the width left beside the detail panel.
	_tiles = HFlowContainer.new()
	_tiles.name = "Tiles"
	_tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tiles_scroll: ScrollContainer = UiKit.scroll(_tiles)
	tiles_scroll.size_flags_stretch_ratio = 1.3
	cols.add_child(tiles_scroll)
	_panel = UiKit.vbox(8)
	var sc: ScrollContainer = UiKit.scroll(_panel)
	sc.custom_minimum_size.x = 380
	cols.add_child(sc)
	confirm_button = UiKit.button("Confirm", confirm)
	confirm_button.name = "Confirm"
	confirm_button.disabled = true
	footer.add_child(confirm_button)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	for c: ClassData in app.codex.classes:
		_tiles.add_child(_tile(c))
	_show(null)


func _tile(c: ClassData) -> Button:
	var key: String = "class/" + c.id
	var locked: bool = not app.codex.class_open(c.id)
	var e: CodexEntry = app.codex.get_entry(key)
	var b: Button = Button.new()
	b.name = String(c.id)
	b.custom_minimum_size = Vector2(150, 170)
	b.icon = e.icon if e != null else null
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var picks: int = app.session.class_pick_count(c.id)
	if locked:
		b.text = "???" if app.codex.is_locked(key) else c.display_name
	else:
		b.text = c.display_name + (" ×%d" % picks if picks > 0 else "")
	if locked:
		b.add_theme_color_override(&"icon_normal_color", UiKit.SILHOUETTE)
		b.add_theme_color_override(&"icon_focus_color", UiKit.SILHOUETTE)
		b.add_theme_color_override(&"icon_hover_color", UiKit.SILHOUETTE)
		b.tooltip_text = e.unlock_hint if e != null else ""
	b.pressed.connect(_show.bind(c))
	UiKit.tag_codex(b, key, app)
	return b


func _show(c: ClassData) -> void:
	selected = c
	UiKit.clear(_panel)
	if c == null:
		_panel.add_child(UiKit.dim("Pick a class to see its details. Two players may pick the same class."))
		confirm_button.disabled = true
		return
	var key: String = "class/" + c.id
	var e: CodexEntry = app.codex.get_entry(key)
	if not app.codex.class_open(c.id):
		_panel.add_child(UiKit.header("???" if app.codex.is_locked(key) else c.display_name))
		_panel.add_child(UiKit.label(e.unlock_hint))
		confirm_button.disabled = true
		return
	_panel.add_child(UiKit.header(c.display_name))
	_panel.add_child(UiKit.dim(e.summary))
	for line: String in e.rules:
		_panel.add_child(UiKit.para(line))
	_panel.add_child(UiKit.header("Signature cards (keepsakes)"))
	for card: CardData in c.keepsakes:
		_panel.add_child(UiKit.codex_link(card.display_name, "card/" + card.id, app))
	_panel.add_child(UiKit.codex_link("Open in Codex", key, app))
	confirm_button.disabled = false


func confirm() -> void:
	if selected == null or not app.codex.class_open(selected.id):
		return
	var s: MenuSession = app.session
	# Outside a campaign, a hero whose road is not walked offers it once
	# (onboarding.md 2). In a campaign the road plays in the story intro.
	var book: RoadBook = RoadBook.load_default()
	if s.campaign == null and book.offers(app.unlocks, selected.id):
		var legs: Array[RoadBook.Leg] = book.plan(app.unlocks, selected.id)
		var hero: ClassData = selected
		app.unlocks.road_offered.append(String(hero.id))
		if app.unlocks_path != "":
			app.save_unlocks()
		app.ask_choice(RoadBook.OFFER_TEXT % [hero.display_name, RoadBook.plan_minutes(legs)], "Walk", "Not now", func() -> void:
			app.push(&"road", {"class_data": hero, "legs": legs, "on_done": _confirmed.bind(hero), "autoplay": s.autoplay}),
			_confirmed.bind(hero))
		return
	_confirmed(selected)


func _confirmed(hero: ClassData) -> void:
	selected = hero
	var s: MenuSession = app.session
	s.chosen_class = selected
	s.local_player()["class_id"] = selected.id
	s.run_deck = RunDeck.from_class(selected, app.rules)
	var in_intro: bool = s.campaign != null and s.campaign.phase == CampaignRun.Phase.INTRO
	if in_intro:
		s.campaign.party_size = maxi(s.players.size(), 1)
	if s.save != null and not s.quick_fight:
		# Before each Night, and before a Long Night run, the hero takes bags
		# from the campaign's pool.
		var nxt: String = "intro" if in_intro else "deck_view"
		if s.mode == MenuSession.Mode.ENDLESS:
			nxt = "long_night"
		app.push(&"bag_pool", {"next": nxt})
	elif in_intro:
		app.push(&"story_intro", {"sequence": "intro"})
	elif s.quick_fight:
		app.push(&"fight")
	else:
		app.push(&"deck_view", {"before_fight": true})


func has_unsaved_choice() -> bool:
	return selected != null
