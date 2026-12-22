extends MenuScreen
## Bag pool (menus.md, art guide section 29; dice 4.2 and 8.7): the campaign's
## shared bags in tabs by rarity class, and each hero's loadout of up to 4
## bags on Q, W, E and R. A bag one hero has taken is greyed with their name.
## The host's campaign is the truth: a client asks the host (`LobbyRoom`) and
## shows the copy it gets back.
##
## Args: next ("intro" opens the Night's story, "deck_view" the deck view,
## "view" just goes back).

## Tab order: the starter bag, then the rarity classes, lowest first.
const STARTER_TAB: StringName = &"starter"
## Bag cards per row (the mockup, docs/art/mockups/bag_pool.png).
const CARD_COLUMNS: int = 2

var tabs: TabContainer
var hero_id: StringName = &""
var _heroes: VBoxContainer
var _status: Label
var _next: String = "view"


func build() -> void:
	_next = str(args.get("next", "view"))
	var c: VBoxContainer = layout("Bag pool")
	if _campaign() == null:
		c.add_child(UiKit.label("No campaign is loaded."))
		return
	hero_id = _local_hero()
	if hero_id != &"":
		_campaign().drop_in(hero_id)
	var before: String = "Before the Long Night" if app.session.mode == MenuSession.Mode.ENDLESS else "Before Night %d" % app.session.night
	c.add_child(UiKit.dim("%s · the campaign's shared bags · each hero takes up to %d" % [before, CampaignSave.LOADOUT_MAX]))
	var cols: HBoxContainer = UiKit.hbox(32)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(cols)
	tabs = TabContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(tabs)
	_heroes = UiKit.vbox(10)
	_heroes.name = "Loadouts"
	_heroes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(UiKit.scroll(_heroes))
	_status = UiKit.dim("")
	_status.name = "Status"
	c.add_child(_status)
	var done: Button = UiKit.button("Ready" if _next != "view" else "Back", _done)
	done.name = "Done"
	footer.add_child(done)
	footer.add_child(UiKit.button("Codex", func() -> void: app.open_codex()))
	if not app.lobby.campaign_changed.is_connected(_refresh):
		app.lobby.campaign_changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	if app != null and is_instance_valid(app) and app.lobby != null and is_instance_valid(app.lobby):
		if app.lobby.campaign_changed.is_connected(_refresh):
			app.lobby.campaign_changed.disconnect(_refresh)


func on_tab(direction: int) -> bool:
	if tabs == null or tabs.get_tab_count() == 0:
		return false
	tabs.current_tab = posmod(tabs.current_tab + direction, tabs.get_tab_count())
	return true


## The campaign every peer reads: the lobby's copy when a network lobby plays
## one, else the session's own save (solo play is a host with no clients).
func _campaign() -> CampaignSave:
	if app.lobby.campaign != null and app.net.role != NetSession.Role.OFFLINE:
		return app.lobby.campaign
	return app.session.save


func _networked() -> bool:
	return app.lobby.campaign != null and app.net.role != NetSession.Role.OFFLINE


func _local_hero() -> StringName:
	if _networked():
		var row: LobbyState.Player = app.lobby.local_player()
		return row.class_id if row != null else &""
	return app.session.chosen_class.id if app.session.chosen_class != null else &""


## Every hero with a class: the lobby roster, or the local player.
func _hero_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if _networked():
		for row: LobbyState.Player in app.lobby.state.players:
			if row.class_id != &"":
				out.append(row.class_id)
	elif hero_id != &"":
		out.append(hero_id)
	return out


func _refresh() -> void:
	var save: CampaignSave = _campaign()
	if save == null or tabs == null:
		return
	var current: int = tabs.current_tab
	for child: Node in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	_add_tab(STARTER_TAB, "Starter ∞", [_starter_card(save)])
	for rarity: StringName in BagData.RARITIES:
		var bags: Array[BagData] = []
		var count: int = 0
		for b: BagData in save.pool_bags_of(rarity):
			bags.append(b)
			count += save.owned(b.id)
		_add_tab(rarity, "%s %d" % [String(rarity).capitalize(), count], bags)
	tabs.current_tab = clampi(current, 0, tabs.get_tab_count() - 1)
	_fill_heroes(save)


## The starter bag shown in symbol form (the same bag as the pip Cog one the
## engine rolls), so its dice read as 2 x 3 grids like every other bag.
func _starter_card(save: CampaignSave) -> BagData:
	var cfg: BagGenData = BagGenData.load_default()
	if cfg != null and cfg.starter_bag != null and cfg.starter_bag.id == BagData.STARTER_ID:
		return cfg.starter_bag
	return save.catalog.starter()


func _add_tab(id: StringName, title: String, bags: Array) -> void:
	var box: VBoxContainer = UiKit.vbox(8)
	box.name = "Tab_" + String(id)
	# Bag cards sit in two columns; each card shows its dice as 2 x 3 grids.
	var cards: GridContainer = GridContainer.new()
	cards.name = "Cards"
	cards.columns = CARD_COLUMNS
	cards.add_theme_constant_override(&"h_separation", 16)
	cards.add_theme_constant_override(&"v_separation", 12)
	for item: Variant in bags:
		var bag: BagData = item as BagData
		if bag != null:
			cards.add_child(_bag_row(bag))
	if cards.get_child_count() == 0:
		cards.free()
		box.add_child(UiKit.dim("None yet. Clearing a Night puts one bag per hero in here."))
	else:
		box.add_child(cards)
	var scroller: ScrollContainer = UiKit.scroll(box)
	scroller.name = "Tab_" + String(id)
	tabs.add_child(scroller)
	tabs.set_tab_title(tabs.get_tab_count() - 1, title)


func _bag_row(bag: BagData) -> Control:
	var save: CampaignSave = _campaign()
	var row: VBoxContainer = UiKit.vbox(2)
	row.name = "Bag_" + String(bag.id)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: HBoxContainer = UiKit.hbox()
	var copies: String = "" if bag.is_starter() else " ×%d" % save.owned(bag.id)
	head.add_child(UiKit.label("%s%s" % [bag.name, copies]))
	head.add_child(UiKit.dim("%s · %s s" % [_class_text(bag), str(bag.cooldown_seconds)]))
	var taken_by: StringName = save.taken_by(bag.id)
	var free: int = save.free_copies(bag.id)
	var take: Button = UiKit.button("Take", _take.bind(bag.id))
	take.name = "Take_" + String(bag.id)
	take.disabled = hero_id == &"" or save.equip_problem(hero_id, bag.id) != ""
	if free < 1 and taken_by != &"":
		take.text = "Taken by %s" % _hero_name(taken_by)
	head.add_child(take)
	row.add_child(head)
	row.add_child(BagDiceGrid.for_bag(bag))
	return row


## The class in small caps with a dot per rivet (art guide 24.7).
func _class_text(bag: BagData) -> String:
	var cfg: BagGenData = BagGenData.load_default()
	var r: BagRarityData = cfg.rarity(bag.rarity) if cfg != null else null
	var dots: String = "●".repeat(r.rivets) + " " if r != null else ""
	return "%s%s" % [dots, String(bag.rarity).capitalize()]


func _fill_heroes(save: CampaignSave) -> void:
	UiKit.clear(_heroes)
	_heroes.add_child(UiKit.header("Loadouts"))
	_heroes.add_child(UiKit.dim("Bags 1 to 4 roll in belt order and take their faces on Q, W, E and R. Each bag after the first makes that hero's cards %d%% slower." % app.rules.extra_bag_cooldown_percent))
	for id: StringName in _hero_ids():
		var bags: Array[StringName] = save.loadout(id)
		var slow: int = maxi(bags.size() - 1, 0) * app.rules.extra_bag_cooldown_percent
		var head: Label = UiKit.header("%s · %d / %d bags · +%d%% card cooldowns" % [_hero_name(id), bags.size(), CampaignSave.LOADOUT_MAX, slow])
		head.name = "Hero_" + String(id)
		_heroes.add_child(head)
		var slots: HBoxContainer = UiKit.hbox(8)
		for i: int in CampaignSave.LOADOUT_MAX:
			var text: String = "[%s] empty" % CampaignSave.BAG_KEYS[i]
			if i < bags.size():
				text = "[%s] %s" % [CampaignSave.BAG_KEYS[i], save.bag(bags[i]).name]
			var b: Button = UiKit.button(text, _put_back.bind(i))
			b.name = "Slot_%s_%d" % [String(id), i]
			b.disabled = i >= bags.size() or id != hero_id
			if not b.disabled:
				b.tooltip_text = "Put it back in the pool"
			slots.add_child(b)
		_heroes.add_child(slots)


func _hero_name(class_id: StringName) -> String:
	var cls: ClassData = app.codex.find_class(class_id)
	return cls.display_name if cls != null else String(class_id)


func _take(bag_id: StringName) -> void:
	_say(_request(func() -> String:
		if _networked():
			return app.lobby.request_bag(bag_id)
		var save: CampaignSave = _campaign()
		var why: String = save.equip_problem(hero_id, bag_id)
		if why == "":
			save.equip(hero_id, bag_id)
		return why))


func _put_back(slot: int) -> void:
	_say(_request(func() -> String:
		if _networked():
			return app.lobby.request_unbag(slot)
		return "" if _campaign().unequip(hero_id, slot) else "Nothing in that slot."))


func _request(call: Callable) -> String:
	var why: String = str(call.call())
	_refresh()
	return why


func _say(text: String) -> void:
	_status.text = text


## Ready: the hero's bags go into the deck for the Night, the campaign is
## saved and the next screen opens.
func _done() -> void:
	var save: CampaignSave = _campaign()
	if _next == "view" or save == null:
		app.back()
		return
	if app.session.run_deck != null and hero_id != &"":
		app.session.run_deck.apply_loadout(save.bags_for(hero_id))
	if app.session.campaign_slot >= 0 and not _networked():
		save.save_to(CampaignSave.slot_path(app.session.campaign_slot))
	if _next == "intro":
		app.push(&"story_intro", {"sequence": "intro"})
	elif _next == "long_night":
		app.push(&"story_intro", {"sequence": "long_night"})
	else:
		app.push(&"deck_view", {"before_fight": true})
