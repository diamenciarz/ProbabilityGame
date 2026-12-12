extends MenuScreen
## The Codex (docs/ui/codex.md): category tabs on the left, a searchable,
## filterable list in the middle, the open entry on the right. Every entry
## comes from CodexIndex, which is built from data/ at start-up. Back walks
## the trail of links followed.

const SORTS: PackedStringArray = ["Name", "Cooldown", "Class", "Newest unlock"]
const KNOWN_ONLY: String = "Known only"

var category: StringName = &"classes"
var current_key: String = ""
var trail: PackedStringArray = PackedStringArray()

var list: ItemList
var search_field: LineEdit
var entry_icon: TextureRect
var entry_title: Label
var entry_box: VBoxContainer
var _tab_buttons: Dictionary = {}
var _filters_box: HFlowContainer
var _filters: Dictionary = {}       # facet -> selected value ("" = any)
var _known_only: bool = false
var _sort: int = 0


func build() -> void:
	layout("Codex")
	var cols: HBoxContainer = UiKit.hbox(24)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(cols)

	var tabs: VBoxContainer = UiKit.vbox(6)
	tabs.custom_minimum_size.x = 300
	for cat: StringName in CodexIndex.CATEGORIES:
		var b: Button = UiKit.button("", select_category.bind(cat))
		b.name = "Tab_" + String(cat)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tab_buttons[cat] = b
		tabs.add_child(b)
	cols.add_child(tabs)

	var middle: VBoxContainer = UiKit.vbox(8)
	middle.custom_minimum_size.x = 560
	middle.size_flags_horizontal = Control.SIZE_FILL
	search_field = LineEdit.new()
	search_field.name = "Search"
	search_field.placeholder_text = "Search names, rules text and keywords"
	search_field.clear_button_enabled = true
	search_field.text_changed.connect(func(_t: String) -> void: refresh_list())
	middle.add_child(search_field)
	_filters_box = HFlowContainer.new()
	middle.add_child(_filters_box)
	list = ItemList.new()
	list.name = "Entries"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.fixed_icon_size = Vector2i(40, 40)
	list.item_selected.connect(func(i: int) -> void: open_key(str(list.get_item_metadata(i)), false))
	list.item_activated.connect(func(i: int) -> void: open_key(str(list.get_item_metadata(i)), false))
	list.gui_input.connect(_on_list_input)
	middle.add_child(list)
	cols.add_child(middle)

	var right: VBoxContainer = UiKit.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.6
	var head: HBoxContainer = UiKit.hbox()
	entry_icon = TextureRect.new()
	entry_icon.custom_minimum_size = Vector2(96, 96)
	entry_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	entry_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(entry_icon)
	entry_title = UiKit.label("", &"HeaderLabel")
	entry_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(entry_title)
	right.add_child(head)
	entry_box = UiKit.vbox(8)
	right.add_child(UiKit.scroll(entry_box))
	cols.add_child(right)

	var start: String = str(args.get("key", ""))
	var start_entry: CodexEntry = app.codex.get_entry(start)
	select_category(start_entry.category if start_entry != null else category)
	if start_entry != null:
		open_key(start)


func on_shown() -> void:
	list.grab_focus()


func on_tab(direction: int) -> bool:
	var cats: Array = CodexIndex.CATEGORIES.keys()
	var i: int = cats.find(category)
	select_category(cats[posmod(i + direction, cats.size())])
	return true


func handle_back() -> bool:
	if trail.size() > 1:
		trail.remove_at(trail.size() - 1)
		_show(trail[trail.size() - 1])
		return true
	return false


func select_category(cat: StringName) -> void:
	category = cat
	_filters.clear()
	_known_only = false
	if search_field != null:
		search_field.text = ""
	_update_tabs()
	_build_filters()
	refresh_list()
	if list.item_count > 0:
		list.select(0)
		_show(str(list.get_item_metadata(0)))
	else:
		_show("")


func _update_tabs() -> void:
	for cat: StringName in _tab_buttons:
		var b: Button = _tab_buttons[cat]
		var n: Vector2i = app.codex.counts(cat)
		b.text = "%s  %d / %d" % [CodexIndex.CATEGORIES[cat], n.x, n.y]
		b.set_pressed_no_signal(cat == category)


func _build_filters() -> void:
	UiKit.clear(_filters_box)
	var facets: Dictionary = {}
	for e: CodexEntry in app.codex.entries_in(category):
		if app.codex.is_locked(e.key):
			continue
		for f: String in e.facets:
			var values: PackedStringArray = facets.get(f, PackedStringArray())
			for v: String in e.facets[f]:
				if not values.has(v):
					values.append(v)
			facets[f] = values
	for f: String in facets:
		var values: PackedStringArray = facets[f]
		values.sort()
		var ob: OptionButton = OptionButton.new()
		ob.add_item("%s: any" % f)
		for v: String in values:
			ob.add_item(v)
		ob.item_selected.connect(func(i: int) -> void:
			_filters[f] = "" if i == 0 else values[i - 1]
			refresh_list())
		_filters_box.add_child(ob)
	var known: CheckButton = CheckButton.new()
	known.text = KNOWN_ONLY
	known.toggled.connect(func(on: bool) -> void:
		_known_only = on
		refresh_list())
	_filters_box.add_child(known)
	var sort: OptionButton = OptionButton.new()
	for s: String in SORTS:
		sort.add_item("Sort: " + s)
	sort.selected = _sort
	sort.item_selected.connect(func(i: int) -> void:
		_sort = i
		refresh_list())
	_filters_box.add_child(sort)


## Rebuilds the middle list from the category (or search) and filters.
func refresh_list() -> void:
	var q: String = search_field.text if search_field != null else ""
	var searching: bool = q.strip_edges() != ""
	var shown: Array[CodexEntry] = app.codex.search(q) if searching else app.codex.entries_in(category)
	var filtered: Array[CodexEntry] = []
	for e: CodexEntry in shown:
		if _known_only and app.codex.state_of(e.key) != UnlockState.State.KNOWN:
			continue
		var ok: bool = true
		for f: String in _filters:
			var want: String = _filters[f]
			if want != "" and not (e.facets.get(f, PackedStringArray()) as PackedStringArray).has(want):
				ok = false
		if ok:
			filtered.append(e)
	filtered.sort_custom(_less)
	list.clear()
	for e: CodexEntry in filtered:
		var locked: bool = app.codex.is_locked(e.key)
		var text: String = app.codex.title_of(e.key)
		if searching:
			text = "[%s] %s" % [CodexIndex.CATEGORIES[e.category], text]
		if app.unlocks.is_new(e.key):
			text += "  New"
		var i: int = list.add_item(text, e.icon)
		list.set_item_metadata(i, e.key)
		if locked:
			list.set_item_icon_modulate(i, UiKit.SILHOUETTE)
		list.set_item_tooltip(i, e.unlock_hint if locked else e.summary)


func _less(a: CodexEntry, b: CodexEntry) -> bool:
	if (a.page != &"") != (b.page != &""):
		return a.page != &""
	var la: bool = app.codex.is_locked(a.key)
	var lb: bool = app.codex.is_locked(b.key)
	if la != lb:
		return lb
	match _sort:
		1:
			if not is_equal_approx(a.sort_cooldown, b.sort_cooldown):
				return a.sort_cooldown < b.sort_cooldown
		2:
			if a.sort_class != b.sort_class:
				return a.sort_class < b.sort_class
		3:
			var oa: int = int(app.unlocks.unlock_order.get(a.key, 0))
			var ob: int = int(app.unlocks.unlock_order.get(b.key, 0))
			if oa != ob:
				return oa > ob
	return a.title.naturalnocasecmp_to(b.title) < 0


## Opens an entry by key and adds it to the trail.
func open_key(key: String, switch_category: bool = true) -> void:
	var e: CodexEntry = app.codex.get_entry(key)
	if e == null:
		return
	if switch_category and e.category != category and search_field.text.strip_edges() == "":
		category = e.category
		_filters.clear()
		_update_tabs()
		_build_filters()
		refresh_list()
	if trail.is_empty() or trail[trail.size() - 1] != key:
		trail.append(key)
	_show(key)
	for i: int in list.item_count:
		if str(list.get_item_metadata(i)) == key:
			list.select(i)
			list.ensure_current_is_visible()


func _show(key: String) -> void:
	current_key = key
	UiKit.clear(entry_box)
	var e: CodexEntry = app.codex.get_entry(key)
	if e == null:
		entry_title.text = ""
		entry_icon.texture = null
		entry_box.add_child(UiKit.dim("Nothing to show."))
		return
	var state: UnlockState.State = app.codex.state_of(key)
	entry_icon.texture = e.icon
	entry_icon.modulate = UiKit.SILHOUETTE if state == UnlockState.State.LOCKED else Color.WHITE
	entry_title.text = app.codex.title_of(key)
	if state == UnlockState.State.LOCKED:
		var hint: Label = UiKit.para(e.unlock_hint)
		hint.name = "UnlockHint"
		entry_box.add_child(hint)
		return
	if not app.unlocks.opened.has(key):
		app.unlocks.mark_opened(key)
		app.save_unlocks()
	entry_box.add_child(UiKit.dim(e.summary + ("  · Seen" if state == UnlockState.State.SEEN else "")))
	for line: String in e.rules:
		entry_box.add_child(UiKit.para(line))
	if e.page == &"combo_grid":
		entry_box.add_child(_combo_grid())
	if e.resource is EnemyData:
		var en: EnemyData = e.resource as EnemyData
		var diagrams: HBoxContainer = UiKit.hbox()
		for intent: IntentData in [en.intent, en.snap_intent]:
			if intent != null:
				var d: IntentDiagram = IntentDiagram.new()
				d.setup(intent, app.settings)
				diagrams.add_child(d)
		entry_box.add_child(diagrams)
	if e.page == &"telegraphs":
		entry_box.add_child(UiKit.button("Colour-blind presets in Settings", func() -> void: app.push(&"settings")))
	if e.lore != "":
		if state == UnlockState.State.KNOWN:
			entry_box.add_child(UiKit.para(e.lore))
		else:
			entry_box.add_child(UiKit.dim("Lore unlocks once this entry is Known."))
	for heading: String in e.links:
		entry_box.add_child(UiKit.header(heading))
		var flow: HFlowContainer = HFlowContainer.new()
		var keys: PackedStringArray = e.links[heading]
		for k: String in keys:
			var b: Button = UiKit.button(app.codex.title_of(k), open_key.bind(k))
			b.set_meta(UiKit.CODEX_META, k)
			flow.add_child(b)
		entry_box.add_child(flow)
	_refresh_new_badges()


func _refresh_new_badges() -> void:
	for i: int in list.item_count:
		var t: String = list.get_item_text(i)
		if t.ends_with("  New") and not app.unlocks.is_new(str(list.get_item_metadata(i))):
			list.set_item_text(i, t.trim_suffix("  New"))


## The 8 × 8 element grid; each cell opens its combo (silhouette if Locked).
func _combo_grid() -> Control:
	var els: Array[ElementData] = app.codex.elements
	var grid: GridContainer = GridContainer.new()
	grid.name = "ComboGrid"
	grid.columns = els.size() + 1
	grid.add_child(_grid_label("Primer \\ Detonator"))
	for el: ElementData in els:
		grid.add_child(_grid_label(el.display_name))
	for a: ElementData in els:
		grid.add_child(_grid_label(a.display_name))
		for b: ElementData in els:
			var combo: ComboData = null
			for co: ComboData in app.codex.combos:
				if co.matches(a.id, b.id):
					combo = co
			if combo == null:
				grid.add_child(UiKit.dim("·"))
				continue
			var key: String = "combo/" + combo.id
			var cell: Button = UiKit.button(app.codex.title_of(key), open_key.bind(key))
			cell.custom_minimum_size = Vector2(72, 40)
			cell.clip_text = true
			var entry: CodexEntry = app.codex.get_entry(key)
			if entry != null:
				cell.icon = entry.icon
				if app.codex.is_locked(key):
					cell.add_theme_color_override(&"icon_normal_color", UiKit.SILHOUETTE)
					cell.add_theme_color_override(&"icon_focus_color", UiKit.SILHOUETTE)
					cell.add_theme_color_override(&"icon_hover_color", UiKit.SILHOUETTE)
			grid.add_child(cell)
	return grid


func _grid_label(text: String) -> Label:
	var l: Label = UiKit.label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## Right from the list moves focus into the open entry.
func _on_list_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_right"):
		var c: Control = _first_focusable(entry_box)
		if c != null:
			c.grab_focus()
			list.accept_event()
