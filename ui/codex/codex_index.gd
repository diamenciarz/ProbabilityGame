class_name CodexIndex
extends RefCounted
## Builds the Codex at runtime by scanning every content Resource under
## data/ (codex.md, Generated from content data). There is no hand-written
## entry list: a new .tres in any data folder shows up with no code change.
## The index is also the content catalogue the menus read (classes, cards,
## modifiers, rules).

const DATA_ROOT: String = "res://data"

## Codex tabs in order: id -> label.
const CATEGORIES: Dictionary = {
	&"classes": "Classes",
	&"cards": "Cards",
	&"dice": "Dice",
	&"elements": "Elements and combos",
	&"enemies": "Enemies",
	&"modifiers": "Omens and Easings",
	&"lore": "Lore",
}

const CATEGORY_TINTS: Dictionary = {
	&"classes": Color(0.78, 0.62, 0.36),
	&"cards": Color(0.55, 0.66, 0.8),
	&"dice": Color(0.82, 0.8, 0.72),
	&"elements": Color(0.45, 0.72, 0.68),
	&"enemies": Color(0.7, 0.42, 0.45),
	&"modifiers": Color(0.62, 0.52, 0.75),
	&"lore": Color(0.66, 0.6, 0.5),
}

const GROUP_NAMES: PackedStringArray = ["Arts", "Rites", "Calls"]
const FACE_LETTERS: Dictionary = {
	SocketData.Kind.PIPS: "[P] Pips", SocketData.Kind.ESSENCE: "[E] Essence",
	SocketData.Kind.MOTION: "[M] Motion", SocketData.Kind.WARD: "[W] Ward",
	SocketData.Kind.ANY: "[?] Any face", SocketData.Kind.STAR: "[S] Star",
	SocketData.Kind.CRACK: "[C] Crack",
}

var entries: Dictionary = {}          # key -> CodexEntry
var order: Array[CodexEntry] = []     # in scan order
var warnings: PackedStringArray = PackedStringArray()
var unlocks: UnlockState

var rules: RulesData
## Starter classes and base dice, from data/progression/starter_unlocks.tres.
var starters: StarterUnlocks = StarterUnlocks.new()
var classes: Array[ClassData] = []
var cards: Array[CardData] = []
var dice: Array[DiceData] = []
var dice_groups: Array[DiceGroupData] = []
var elements: Array[ElementData] = []
var statuses: Array[StatusData] = []
var combos: Array[ComboData] = []
var enemies: Array[EnemyData] = []
var encounters: Array[EncounterData] = []
var modifiers: Array[ModifierData] = []
var lore: Array[LoreData] = []

var _icons: Dictionary = {}           # category -> placeholder Texture2D
var _card_owners: Dictionary = {}     # card id -> Array[ClassData]
var _class_elements: Dictionary = {}  # class id -> PackedStringArray
var _card_elements: Dictionary = {}   # card id -> PackedStringArray


static func build(p_unlocks: UnlockState, root: String = DATA_ROOT) -> CodexIndex:
	var index: CodexIndex = CodexIndex.new()
	index.unlocks = p_unlocks if p_unlocks != null else UnlockState.new()
	var paths: PackedStringArray = PackedStringArray()
	_collect(root, paths)
	paths.sort()
	for path: String in paths:
		index._sort_resource(ResourceLoader.load(path), path)
	index._derive()
	index._build_entries()
	return index


static func _collect(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_collect(dir_path.path_join(sub), out)
	for file: String in dir.get_files():
		var f: String = file.trim_suffix(".remap")
		if f.ends_with(".tres") or f.ends_with(".res"):
			out.append(dir_path.path_join(f))


func _sort_resource(res: Resource, path: String) -> void:
	if res is RulesData:
		rules = res as RulesData
	elif res is StarterUnlocks:
		starters = res as StarterUnlocks
	elif res is ClassData:
		classes.append(res as ClassData)
	elif res is CardData:
		cards.append(res as CardData)
	elif res is DiceData:
		dice.append(res as DiceData)
	elif res is DiceGroupData:
		dice_groups.append(res as DiceGroupData)
	elif res is ElementData:
		elements.append(res as ElementData)
	elif res is StatusData:
		statuses.append(res as StatusData)
	elif res is ComboData:
		combos.append(res as ComboData)
	elif res is EnemyData:
		enemies.append(res as EnemyData)
	elif res is EncounterData:
		encounters.append(res as EncounterData)
	elif res is ModifierData:
		modifiers.append(res as ModifierData)
	elif res is LoreData:
		lore.append(res as LoreData)
	elif res == null:
		warnings.append("content warning: could not load %s" % path)
	# Arenas and summons are not Codex entries of their own.


# --- Lookups -----------------------------------------------------------------

func get_entry(key: String) -> CodexEntry:
	return entries.get(key)


func entries_in(category: StringName) -> Array[CodexEntry]:
	var out: Array[CodexEntry] = []
	for e: CodexEntry in order:
		if e.category == category:
			out.append(e)
	return out


func state_of(key: String) -> UnlockState.State:
	var e: CodexEntry = entries.get(key)
	if e == null:
		return UnlockState.State.LOCKED
	if e.unlock_rule == &"always" or unlocks.renown_unlocks.has(key):
		return UnlockState.State.KNOWN
	if e.unlock_rule == &"sightings":
		var n: int = unlocks.sightings_of(key)
		if n >= UnlockState.KNOWN_AFTER_SIGHTINGS:
			return UnlockState.State.KNOWN
		if n >= 1:
			return UnlockState.State.SEEN
	return UnlockState.State.LOCKED


func is_locked(key: String) -> bool:
	return state_of(key) == UnlockState.State.LOCKED


## Known entries in a category, and the total (the tab counter).
func counts(category: StringName) -> Vector2i:
	var known: int = 0
	var total: int = 0
	for e: CodexEntry in order:
		if e.category == category and e.page == &"":
			total += 1
			if state_of(e.key) == UnlockState.State.KNOWN:
				known += 1
	return Vector2i(known, total)


## Search across every category: names, rules text and keywords. Locked
## entries only match on their unlock hint, so names stay hidden.
func search(text: String) -> Array[CodexEntry]:
	var q: String = text.strip_edges().to_lower()
	var out: Array[CodexEntry] = []
	if q == "":
		return out
	for e: CodexEntry in order:
		var hay: String = e.unlock_hint.to_lower() if is_locked(e.key) else e.search_text
		if hay.contains(q):
			out.append(e)
	return out


## Display name for a key, "???" while Locked.
func title_of(key: String) -> String:
	var e: CodexEntry = entries.get(key)
	if e == null:
		return key.get_file()
	return "???" if is_locked(key) else e.title


func element_name(id: StringName) -> String:
	for el: ElementData in elements:
		if el.id == id:
			return el.display_name
	return String(id).capitalize()


func status_name(id: StringName) -> String:
	for s: StatusData in statuses:
		if s.id == id:
			return s.display_name
	return String(id).capitalize()


func find_status(id: StringName) -> StatusData:
	for s: StatusData in statuses:
		if s.id == id:
			return s
	return null


func find_class(id: StringName) -> ClassData:
	for c: ClassData in classes:
		if c.id == id:
			return c
	return null


## The class a card belongs to. A card shared by several classes reports a
## starter class first, so starter decks stay Known.
func owner_of(card_id: StringName) -> ClassData:
	var list: Array[ClassData] = owners_of(card_id)
	for c: ClassData in list:
		if _is_starter_class(c):
			return c
	return list[0] if not list.is_empty() else null


## Every class whose deck or keepsakes hold the card.
func owners_of(card_id: StringName) -> Array[ClassData]:
	var out: Array[ClassData] = []
	var list: Array = _card_owners.get(card_id, [])
	for c: Variant in list:
		if c is ClassData:
			out.append(c)
	return out


func elements_of_class(class_id: StringName) -> PackedStringArray:
	return _class_elements.get(class_id, PackedStringArray())


func elements_of_card(card_id: StringName) -> PackedStringArray:
	return _card_elements.get(card_id, PackedStringArray())


## Combos a set of elements can start or finish.
func combos_for_elements(els: PackedStringArray) -> Array[ComboData]:
	var out: Array[ComboData] = []
	for c: ComboData in combos:
		if els.has(String(c.primer)) or els.has(String(c.detonator)):
			out.append(c)
	return out


# --- Derived relations ---------------------------------------------------------

func _derive() -> void:
	for c: ClassData in classes:
		for card: CardData in c.keepsakes + c.deck:
			if card == null:
				continue
			var list: Array = _card_owners.get(card.id, [])
			if not list.has(c):
				list.append(c)
			_card_owners[card.id] = list
	for card: CardData in cards:
		var els: PackedStringArray = PackedStringArray()
		for e: EffectData in card.effects:
			_add_el(els, e.element)
		for s: SocketData in card.sockets:
			_add_el(els, s.element)
			for e: EffectData in s.effects:
				_add_el(els, e.element)
		_card_elements[card.id] = els
	for c: ClassData in classes:
		var els: PackedStringArray = PackedStringArray()
		for g: DiceGroupData in [c.class_dice, c.satchel_dice]:
			if g != null:
				for a: StringName in g.attunements:
					_add_el(els, a)
		for card: CardData in c.keepsakes + c.deck:
			if card != null:
				for el: String in elements_of_card(card.id):
					_add_el(els, StringName(el))
		_class_elements[c.id] = els
	# A plain [E] socket hits with whatever Essence the class rolls.
	for card: CardData in cards:
		for owner: ClassData in owners_of(card.id):
			for s: SocketData in card.sockets:
				if s.kind == SocketData.Kind.ESSENCE and s.element == &"" and s.apply_face_element:
					var els: PackedStringArray = _card_elements[card.id]
					for el: String in elements_of_class(owner.id):
						_add_el(els, StringName(el))
					_card_elements[card.id] = els


static func _add_el(els: PackedStringArray, el: StringName) -> void:
	if el != &"" and not els.has(String(el)):
		els.append(String(el))


# --- Entries -------------------------------------------------------------------

func _build_entries() -> void:
	for c: ClassData in classes:
		_add(_class_entry(c))
	for card: CardData in cards:
		_add(_card_entry(card))
	for d: DiceData in dice:
		_add(_die_entry(d))
	for g: DiceGroupData in dice_groups:
		_add(_group_entry(g))
	_add(_combo_grid_page())
	for el: ElementData in elements:
		_add(_element_entry(el))
	for co: ComboData in combos:
		_add(_combo_entry(co))
	for s: StatusData in statuses:
		_add(_status_entry(s))
	_add(_telegraph_page())
	for en: EnemyData in enemies:
		_add(_enemy_entry(en))
	for enc: EncounterData in encounters:
		_add(_encounter_entry(enc))
	for m: ModifierData in modifiers:
		_add(_modifier_entry(m))
	for l: LoreData in lore:
		_add(_lore_entry(l))
	_link_backwards()


func _add(e: CodexEntry) -> void:
	if e == null:
		return
	if e.page == &"" and e.title.strip_edges() == "":
		warnings.append("content warning: %s has no display name and is left out of the Codex" % e.key)
		push_warning("Codex: %s has no display name and is left out" % e.key)
		return
	if entries.has(e.key):
		warnings.append("content warning: duplicate id %s" % e.key)
		return
	if e.icon == null:
		e.icon = _placeholder(e.category)
		if e.page == &"":
			warnings.append("content warning: %s has no icon, using a placeholder" % e.key)
	if e.resource != null:
		var extra: Variant = e.resource.get(&"codex_text")
		if extra is String and e.lore == "":
			e.lore = extra
		var hint: Variant = e.resource.get(&"unlock_hint")
		if hint is String and hint != "":
			e.unlock_hint = hint
	var keywords: Variant = e.resource.get(&"keywords") if e.resource != null else null
	var words: PackedStringArray = PackedStringArray([e.title, e.summary])
	words.append_array(e.rules)
	for f: String in e.facets:
		var vals: PackedStringArray = e.facets[f]
		words.append_array(vals)
	if keywords is PackedStringArray:
		var kw: PackedStringArray = keywords
		words.append_array(kw)
	e.search_text = " ".join(words).to_lower()
	entries[e.key] = e
	order.append(e)


func _placeholder(category: StringName) -> Texture2D:
	if not _icons.has(category):
		_icons[category] = UiKit.placeholder_icon(CATEGORY_TINTS.get(category, Color.GRAY))
	return _icons[category]


func _new_entry(kind: StringName, category: StringName, id: StringName, title: String, res: Resource) -> CodexEntry:
	var e: CodexEntry = CodexEntry.new()
	e.kind = kind
	e.category = category
	e.id = id
	e.key = "%s/%s" % [kind, id]
	e.title = title
	e.resource = res
	return e


func _is_starter_class(c: ClassData) -> bool:
	return c != null and starters.starter_classes.has(c.id)


func _class_entry(c: ClassData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"class", &"classes", c.id, c.display_name, c)
	e.unlock_rule = &"always" if _is_starter_class(c) else &"renown"
	e.unlock_hint = "Unlocked with Renown"
	var role: Variant = c.get(&"role")
	e.summary = "Class" + (" · %s" % role if role is String and role != "" else "")
	e.sort_class = c.display_name
	var els: PackedStringArray = elements_of_class(c.id)
	var el_names: PackedStringArray = PackedStringArray()
	for el: String in els:
		el_names.append(element_name(StringName(el)))
		e.add_link("Elements", "element/" + el)
	var fantasy: Variant = c.get(&"fantasy")
	if fantasy is String and fantasy != "":
		e.rules.append(fantasy)
	e.rules.append("HP %d · hand of %d slots · elements: %s" % [c.max_hp, c.hand_size, ", ".join(el_names) if not el_names.is_empty() else "none"])
	if c.class_dice != null:
		e.rules.append("Class dice: " + group_text(c.class_dice))
		e.add_link("Dice groups", "dice_group/" + c.class_dice.id)
	if c.satchel_dice != null:
		e.rules.append("Satchel: " + group_text(c.satchel_dice))
		e.add_link("Dice groups", "dice_group/" + c.satchel_dice.id)
	if c.gauge != null:
		var trait_lines: PackedStringArray = field_lines(c.gauge)
		e.rules.append("Trait: %s. %s" % [c.gauge.display_name, "; ".join(trait_lines)])
	if c.push_immune:
		e.rules.append("Cannot be pushed.")
	if c.canal_walker:
		e.rules.append("Walks through canals.")
	if c.fine_print_range > 0:
		e.rules.append("Sees planned intents within %d hexes." % c.fine_print_range)
	if c.resonance_seconds > 0.0:
		e.rules.append("Resonance: Satchel cooldown drops %s s at every Bell." % _num(c.resonance_seconds))
	var how: Variant = c.get(&"how_it_plays")
	if how is String and how != "":
		e.rules.append("How it plays: " + how)
	for card: CardData in c.keepsakes:
		e.add_link("Keepsakes", "card/" + card.id)
	for card: CardData in c.deck:
		if card != null:
			e.add_link("Starter deck", "card/" + card.id)
	var shown: int = 0
	for co: ComboData in combos_for_elements(els):
		if shown < 2:
			e.add_link("Combos it sets up", "combo/" + co.id)
			shown += 1
	return e


func _card_entry(card: CardData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"card", &"cards", card.id, card.display_name, card)
	e.icon = card.icon
	var owner: ClassData = owner_of(card.id)
	var group_name: String = GROUP_NAMES[card.group] if card.group < GROUP_NAMES.size() else "?"
	e.summary = "%s · %s s cooldown" % [group_name, _num(card.cooldown_seconds)]
	e.sort_cooldown = card.cooldown_seconds
	e.unlock_rule = &"always" if _is_starter_class(owner) else &"renown"
	e.unlock_hint = "Unlocked with %s Renown" % owner.display_name if owner != null else "Unlocked with Renown"
	if card.description != "":
		e.rules.append(card.description)
	var target_name: String = String(CardData.Target.keys()[card.target]).capitalize()
	var line: String = "%s · cooldown %s s · target %s" % [group_name, _num(card.cooldown_seconds), target_name]
	if card.range_hexes > 0:
		line += " · range %d" % card.range_hexes
	if card.area > 0:
		line += " · area %d" % card.area
	e.rules.append(line)
	for fx: EffectData in card.effects:
		e.rules.append("• " + effect_text(fx))
	if card.rite_status != null:
		e.rules.append("• Rite: %s for %d Bells" % [card.rite_status.display_name, card.duration_bells])
		e.add_link("Statuses", "status/" + card.rite_status.id)
	if card.summon != null:
		e.rules.append("• Summons %s" % card.summon.display_name)
	for s: SocketData in card.sockets:
		e.rules.append("Socket " + socket_text(s))
		e.add_facet("Socket", String(FACE_LETTERS.get(s.kind, "?")))
	for d: DrawbackData in card.drawbacks:
		e.rules.append("Drawback: " + drawback_text(d))
	var answers: PackedStringArray = answer_verbs(card)
	if answers.is_empty():
		e.rules.append("Answers: none.")
	else:
		var pct: int = rules.answer_cooldown_percent if rules != null else 50
		e.rules.append("Answers: can %s an intent. When it takes a live intent off a hero, its slot locks for %d%% of the cooldown." % [", ".join(answers), pct])
	if card.group == CardData.Group.ARTS or card.group == CardData.Group.CALLS:
		var window: float = rules.volley_window_seconds if rules != null else 1.5
		e.rules.append("Volley: can join a Volley (your Arts and Calls hitting a shared unit within %s s)." % _num(window))
	if owner != null:
		e.sort_class = owner.display_name
	for c: ClassData in owners_of(card.id):
		e.add_link("Class" if owners_of(card.id).size() == 1 else "Classes", "class/" + c.id)
		e.add_facet("Class", c.display_name)
		e.add_facet("Keepsake", "Keepsake" if c.keepsakes.has(card) else "Deck card")
	e.add_facet("Category", group_name)
	var els: PackedStringArray = elements_of_card(card.id)
	for el: String in els:
		e.add_link("Elements", "element/" + el)
		e.add_facet("Element", element_name(StringName(el)))
	for sid: StringName in _card_statuses(card):
		e.add_link("Statuses", "status/" + sid)
	for co: ComboData in combos_for_elements(els):
		e.add_link("Related combos", "combo/" + co.id)
	if card.upgrade != null:
		e.add_link("Upgrade", "card/" + card.upgrade.id)
		e.rules.append("Workshop upgrade: %s." % card.upgrade.display_name)
	return e


func _card_statuses(card: CardData) -> Array[StringName]:
	var out: Array[StringName] = []
	var all: Array[EffectData] = card.effects.duplicate()
	for s: SocketData in card.sockets:
		all.append_array(s.effects)
		if s.rite_status_override != null and not out.has(s.rite_status_override.id):
			out.append(s.rite_status_override.id)
	for fx: EffectData in all:
		if fx.status != &"" and not out.has(fx.status) and find_status(fx.status) != null:
			out.append(fx.status)
	return out


func _die_entry(d: DiceData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"die", &"dice", d.id, d.display_name, d)
	e.icon = d.icon
	e.summary = "Die · d%d" % d.face_count()
	e.unlock_rule = &"always" if starters.base_dice.has(d.id) else &"renown"
	e.unlock_hint = "Unlocked with Renown as a Satchel die"
	e.rules.append("Faces: " + " ".join(d.faces))
	var odds: Dictionary = die_odds(d)
	e.rules.append("Average pips %s · Essence %d%% · Star %d%% · Crack %d%%" % [_num(odds["pips"]), roundi(odds["essence"] * 100.0), roundi(odds["star"] * 100.0), roundi(odds["crack"] * 100.0)])
	e.add_facet("Die type", "d%d" % d.face_count())
	for f: String in d.faces:
		e.add_facet("Face type", _face_kind(f))
	return e


func _group_entry(g: DiceGroupData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"dice_group", &"dice", g.id, g.display_name, g)
	e.summary = "Dice group · %s s cooldown" % _num(g.cooldown_seconds)
	e.sort_cooldown = g.cooldown_seconds
	e.unlock_rule = &"renown"
	e.unlock_hint = "Unlocked with its class"
	for c: ClassData in classes:
		if c.class_dice == g or c.satchel_dice == g:
			e.add_link("Classes", "class/" + c.id)
			e.sort_class = c.display_name
			if _is_starter_class(c):
				e.unlock_rule = &"always"
	e.rules.append(group_text(g))
	var odds: Dictionary = group_odds(g)
	e.rules.append("Expected pips %s per roll · at least one Essence %d%% · Doubles %s%% · Jackpot %s%%" % [_num(odds["pips"]), roundi(odds["essence"] * 100.0), _num(snappedf(odds["doubles"] * 100.0, 0.1)), _num(snappedf(odds["jackpot"] * 100.0, 0.01))])
	var els: PackedStringArray = PackedStringArray()
	for i: int in g.dice.size():
		var d: DiceData = g.dice[i]
		if d != null:
			e.add_link("Dice", "die/" + d.id)
			e.add_facet("Die type", "d%d" % d.face_count())
		_add_el(els, g.attunement(i))
	for el: String in els:
		e.add_link("Elements", "element/" + el)
	for co: ComboData in combos_for_elements(els):
		e.add_link("Related combos", "combo/" + co.id)
	e.add_facet("Group", g.display_name)
	return e


func _combo_grid_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"elements", &"combo_grid", "Combo grid", null)
	e.page = &"combo_grid"
	e.unlock_rule = &"always"
	e.summary = "Every pair of elements and the combo it makes"
	e.rules.append("Rows are the primer, columns the detonator: hit a target that carries the primer's status with the detonator element to set off the combo. The other order fizzles. Select a cell to open it.")
	return e


func _element_entry(el: ElementData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"element", &"elements", el.id, el.display_name, el)
	e.unlock_rule = &"always"
	e.summary = "Element"
	if el.status != null:
		var dur: String = "%d Bells" % el.status.duration_bells if el.status.duration_bells > 0 else "until removed"
		e.rules.append("Status: %s, %s." % [el.status.display_name, dur])
		e.add_link("Status", "status/" + el.status.id)
	if el.ally_heal > 0:
		e.rules.append("On an ally: heals %d." % el.ally_heal)
	if el.ally_rind > 0:
		e.rules.append("On an ally: %d Rind." % el.ally_rind)
	for c: ClassData in classes:
		if elements_of_class(c.id).has(String(el.id)):
			e.add_link("Classes", "class/" + c.id)
	for co: ComboData in combos_for_elements(PackedStringArray([String(el.id)])):
		e.add_link("Combos", "combo/" + co.id)
	e.add_facet("Element", el.display_name)
	return e


func _combo_entry(co: ComboData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"combo", &"elements", co.id, co.display_name, co)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "Trigger %s in a fight" % co.display_name
	var a: String = element_name(co.primer)
	var b: String = element_name(co.detonator)
	e.summary = "Combo · %s → %s" % [a, b]
	e.rules.append("Primer %s, detonator %s: fires when a %s hit lands on a target that already has %s's status. The other order fizzles." % [a, b, b, a])
	for fx: EffectData in co.effects:
		e.rules.append("• " + effect_text(fx))
	if not co.keeps.is_empty():
		var kept: PackedStringArray = PackedStringArray()
		for k: StringName in co.keeps:
			kept.append(status_name(k))
		e.rules.append("Keeps: %s." % ", ".join(kept))
	e.add_link("Primer", "element/" + co.primer)
	e.add_link("Detonator", "element/" + co.detonator)
	e.add_facet("Element", a)
	e.add_facet("Element", b)
	return e


func _status_entry(s: StatusData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"status", &"elements", s.id, s.display_name, s)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "See it in a fight"
	e.summary = "Status" + (" · %s" % element_name(s.element) if s.element != &"" else "")
	for el: ElementData in elements:
		if el.status == s:
			e.unlock_rule = &"always"
	e.rules.append_array(field_lines(s))
	if s.element != &"":
		e.add_link("Element", "element/" + s.element)
		e.add_facet("Element", element_name(s.element))
	return e


func _telegraph_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"enemies", &"telegraphs", "Telegraphs", null)
	e.page = &"telegraphs"
	e.unlock_rule = &"always"
	e.summary = "How to read an enemy's intent"
	e.rules.append("Aimed intents are orange, joined to their monster by a tether, with a hatch fill. They turn with the monster and can be pushed or rotated.")
	e.rules.append("Marked intents are violet rune sigils fixed on the ground. Moving the monster does not move them.")
	e.rules.append("Speed: Standard resolves on the next Bell, Slow on the Bell after, Snap on the next half-Bell. The order number shows which resolves first; a warning ring appears just before.")
	e.rules.append("Colours follow your colour-blind preset in Settings > Accessibility. Patterns are always on.")
	e.add_link("Related", "modifier/steady_clock")
	return e


func _enemy_entry(en: EnemyData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"enemy", &"enemies", en.id, en.display_name, en)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "Meet it in a fight"
	var tier: String = enemy_tier(en)
	e.summary = "%s%s" % [tier, " · Canal-born" if en.canal_born else ""]
	if en.boss:
		e.rules.append("HP %d at 1 player, scaled like an elite. Moves %d hex%s per Bell%s." % [en.max_hp, en.move, "" if en.move == 1 else "es", ", on canal hexes only" if en.canal_bound else ""])
	else:
		e.rules.append("HP %d · threat %d · moves %d hex%s per Bell%s" % [en.max_hp, en.threat, en.move, "" if en.move == 1 else "es", ", on canal hexes only" if en.canal_bound else ""])
	if en.canal_bound:
		e.rules.append("A push or pull stops at the canal edge and deals no Bump.")
	for i: int in en.start_statuses.size():
		var stacks: int = en.start_status_stacks[i] if i < en.start_status_stacks.size() else 1
		var st: StatusData = en.start_statuses[i]
		e.rules.append("Spawns with %s %d." % [st.display_name if st != null else "status", stacks])
	for phase: BossPhaseData in en.phases:
		var bits: PackedStringArray = PackedStringArray()
		if phase.intent != null:
			bits.append(intent_text(phase.intent))
		if phase.alternate_intent != null:
			bits.append(intent_text(phase.alternate_intent))
		if phase.snap_intent != null:
			bits.append("Snap: " + intent_text(phase.snap_intent))
		e.rules.append("Phase %s, below %d%% HP: %s." % [phase.display_name, phase.hp_below_percent, "; ".join(bits)])
		if phase.opening_intent != null:
			e.rules.append("Opens with %s." % phase.opening_intent.id)
		for g: GuardData in phase.guards:
			e.rules.append("Guard: %s." % g.display_name)
		if phase.seal_wellsprings:
			e.rules.append("Seals the wellsprings.")
	for routine: RoutineData in en.routines:
		e.rules.append("Routine %s, weight %d: %s" % [routine.display_name, routine.weight, routine.tell_caption])
	for phase: BossPhaseData in en.phases:
		for routine: RoutineData in phase.routines:
			e.rules.append("Phase %s routine %s: %s" % [phase.display_name, routine.display_name, routine.tell_caption])
	if en.phases.is_empty():
		for intent: IntentData in en.listed_intents():
			e.rules.append("Intent: " + intent_text(intent))
			e.add_facet("Speed", String(IntentData.Speed.keys()[intent.speed]).capitalize())
			e.add_facet("Anchor", String(IntentData.Anchor.keys()[intent.anchor]).capitalize())
	else:
		for intent: IntentData in en.listed_intents():
			e.add_facet("Speed", String(IntentData.Speed.keys()[intent.speed]).capitalize())
			e.add_facet("Anchor", String(IntentData.Anchor.keys()[intent.anchor]).capitalize())
	e.rules.append("How to answer it: " + answer_text(en))
	e.add_facet("Tier", tier)
	e.add_facet("Canal-born", "Canal-born" if en.canal_born else "Land")
	e.add_link("Related", "page/telegraphs")
	return e


func _encounter_entry(enc: EncounterData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"encounter", &"enemies", enc.id, enc.display_name, enc)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "Fight it in a night"
	e.summary = "Encounter"
	for i: int in enc.enemies.size():
		var en: EnemyData = enc.enemies[i]
		var n: int = enc.counts[i] if i < enc.counts.size() else 1
		e.rules.append("%d × %s" % [n, title_of("enemy/" + en.id)])
		e.add_link("Enemies", "enemy/" + en.id)
	if enc.boss != null:
		e.rules.append("Boss: %s. Adds are the 1-player list (%d%% of 1-player threat) once per player." % [title_of("enemy/" + enc.boss.id), enc.add_threat_percent])
		e.add_link("Enemies", "enemy/" + enc.boss.id)
	if enc.elite != null:
		var counts: PackedStringArray = PackedStringArray()
		for n: int in enc.elites_by_players:
			counts.append(str(n))
		e.rules.append("Elite: %s; elites for 1 to %d players: %s" % [title_of("enemy/" + enc.elite.id), enc.elites_by_players.size(), ", ".join(counts)])
		e.add_link("Enemies", "enemy/" + enc.elite.id)
	return e


func _modifier_entry(m: ModifierData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"modifier", &"modifiers", m.id, m.display_name, m)
	e.unlock_rule = &"always"
	var kind: String = String(ModifierData.Kind.keys()[m.kind]).capitalize()
	e.summary = "%s · reward %+d%%" % [kind, m.reward_percent]
	e.rules.append_array(field_lines(m, [&"kind", &"reward_percent"]))
	e.add_facet("Kind", kind)
	return e


func _lore_entry(l: LoreData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"lore", &"lore", l.id, l.display_name, l)
	e.icon = l.icon
	e.unlock_rule = &"always" if l.always_known else &"renown"
	e.unlock_hint = l.unlock_hint if l.unlock_hint != "" else "Unlocked in the campaign"
	e.summary = "Lore" + (" · %s" % l.place if l.place != "" else "")
	e.lore = l.codex_text
	e.add_facet("Place", l.place)
	if l.night > 0:
		e.add_facet("Night", "Night %d" % l.night)
	return e


## Links that point back: a die links to the groups that use it, an element
## to the cards that apply it, a combo to the cards and groups that set it up.
func _link_backwards() -> void:
	for e: CodexEntry in order.duplicate():
		for target: String in e.linked_keys():
			var t: CodexEntry = entries.get(target)
			if t == null:
				continue
			match [e.kind, t.kind]:
				[&"dice_group", &"die"]:
					t.add_link("Used in groups", e.key)
				[&"dice_group", &"combo"]:
					var cls: String = e.sort_class if e.sort_class != "" else "Any class"
					t.add_link("Set up by %s" % cls, e.key)
				[&"card", &"combo"]:
					var cls: String = e.sort_class if e.sort_class != "" else "Any class"
					t.add_link("Set up by %s" % cls, e.key)
				[&"card", &"status"]:
					t.add_link("Applied by", e.key)
	for e: CodexEntry in order:
		if e.kind != &"die":
			continue
		var els: PackedStringArray = PackedStringArray()
		for k: String in e.links.get("Used in groups", PackedStringArray()):
			var g: DiceGroupData = (entries[k] as CodexEntry).resource as DiceGroupData
			e.add_facet("Group", g.display_name)
			for i: int in g.dice.size():
				if g.dice[i] != null and g.dice[i].id == e.id and g.dice[i].faces.has("X"):
					_add_el(els, g.attunement(i))
		for co: ComboData in combos_for_elements(els):
			e.add_link("Related combos", "combo/" + co.id)


# --- Text --------------------------------------------------------------------

static func _num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return str(snappedf(v, 0.01))


static func _steps(n: int) -> String:
	return "%d step%s (%d degrees)" % [n, "" if n == 1 else "s", n * 60]


static func _face_kind(face: String) -> String:
	if face.is_valid_int():
		return "Pips"
	if face == "X":
		return "Essence"
	return face.capitalize()


func group_text(g: DiceGroupData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in g.dice.size():
		var d: DiceData = g.dice[i]
		if d == null:
			continue
		var att: StringName = g.attunement(i)
		parts.append("%s%s [%s]" % [d.display_name, " (%s)" % element_name(att) if att != &"" else "", " ".join(d.faces)])
	return "%s, %s s: %s" % [g.display_name, _num(g.cooldown_seconds), "; ".join(parts)]


## Average pips per roll and the chance of Essence, Star and Crack faces.
static func die_odds(d: DiceData) -> Dictionary:
	var n: float = maxf(d.face_count(), 1)
	var pips: float = 0.0
	var essence: int = 0
	var star: int = 0
	var crack: int = 0
	for f: String in d.faces:
		if f.is_valid_int():
			pips += f.to_int()
		elif f == "X":
			essence += 1
		elif f == "star":
			star += 1
		elif f == "crack":
			crack += 1
	return {"pips": pips / n, "essence": essence / n, "star": star / n, "crack": crack / n}


## Exact figures for one roll of a group, by enumerating every outcome:
## expected pips, chance of at least one Essence, Doubles and Jackpot
## (core rules 4: two or three identical Essences, or Pips of 3 or more).
func group_odds(g: DiceGroupData) -> Dictionary:
	var min_pips: int = rules.doubles_min_pips if rules != null else 3
	var dice_list: Array[DiceData] = []
	var atts: Array[StringName] = []
	for i: int in g.dice.size():
		if g.dice[i] != null and g.dice[i].face_count() > 0:
			dice_list.append(g.dice[i])
			atts.append(g.attunement(i))
	var result: Dictionary = {"pips": 0.0, "essence": 0.0, "doubles": 0.0, "jackpot": 0.0}
	if dice_list.is_empty():
		return result
	var total: int = 1
	for d: DiceData in dice_list:
		total *= d.face_count()
	if total > 200000:
		return result
	var idx: PackedInt32Array = PackedInt32Array()
	idx.resize(dice_list.size())
	for _n: int in total:
		var pips: int = 0
		var has_essence: bool = false
		var counts: Dictionary = {}
		for i: int in dice_list.size():
			var f: String = dice_list[i].faces[idx[i]]
			var token: String = ""
			if f.is_valid_int():
				pips += f.to_int()
				if f.to_int() >= min_pips:
					token = "p" + f
			elif f == "X":
				has_essence = true
				token = "e" + String(atts[i])
			if token != "":
				counts[token] = int(counts.get(token, 0)) + 1
		var best: int = 0
		for t: String in counts:
			best = maxi(best, int(counts[t]))
		result["pips"] = float(result["pips"]) + pips
		if has_essence:
			result["essence"] = float(result["essence"]) + 1.0
		if best == 2:
			result["doubles"] = float(result["doubles"]) + 1.0
		elif best >= 3:
			result["jackpot"] = float(result["jackpot"]) + 1.0
		# Next combination.
		for i: int in dice_list.size():
			idx[i] += 1
			if idx[i] < dice_list[i].face_count():
				break
			idx[i] = 0
	for k: String in result:
		result[k] = float(result[k]) / total
	return result


func effect_text(fx: EffectData) -> String:
	var t: String
	var st: String = status_name(fx.status) if fx.status != &"" else ""
	match fx.kind:
		EffectData.Kind.DAMAGE: t = "%d damage" % fx.amount
		EffectData.Kind.DAMAGE_FROM_GAUGE: t = "Damage equal to the gauge"
		EffectData.Kind.HEAL: t = "Heal %d" % fx.amount
		EffectData.Kind.WARD: t = "Gain %d Ward" % fx.amount
		EffectData.Kind.RIND: t = "Gain %d Rind" % fx.amount
		EffectData.Kind.PUSH:
			t = "Push %d" % fx.amount
			if fx.per_hex_damage > 0:
				t += ", %d damage per hex moved" % fx.per_hex_damage
			if fx.knockdown_min_hexes > 0:
				t += ", knocks down (cancels its intents) if moved %d+ hexes" % fx.knockdown_min_hexes
		EffectData.Kind.PULL: t = "Pull %d" % fx.amount
		EffectData.Kind.APPLY_ELEMENT: t = "Hit with %s%s" % [element_name(fx.element), " ×%d" % fx.amount if fx.amount > 1 else ""]
		EffectData.Kind.APPLY_STATUS: t = "Apply %s%s" % [st, " ×%d" % fx.amount if fx.amount > 1 else ""]
		EffectData.Kind.EXTEND_STATUS: t = "Extend %s by %d Bells" % [st, fx.amount]
		EffectData.Kind.REMOVE_STATUS: t = "Remove %s" % st if st != "" else "Remove every status"
		EffectData.Kind.GAUGE_SET: t = "Set the gauge to %d" % fx.amount
		EffectData.Kind.CANCEL_NEXT_INTENT: t = "Cancel the target's next intent"
		EffectData.Kind.VENT: t = "Vent now, pushing %d" % fx.amount
		EffectData.Kind.BURST_PROVING: t = "Burst Proving"
		EffectData.Kind.DAMAGE_PER_STACK: t = "Damage equal to %s stacks (at least %d)" % [st, fx.amount]
		EffectData.Kind.ROTATE_INTENTS:
			t = "Rotate aimed intents %s" % (_steps(fx.amount) if fx.amount > 0 else ("up to %s either way" % _steps(fx.max_rotation) if fx.max_rotation > 0 else "(you choose)"))
			if fx.bonus_vs_monsters > 0:
				t += ", +%d damage to monsters it hits" % fx.bonus_vs_monsters
			if fx.reward_stars > 0:
				t += ", gain %d Star%s if it hits a monster" % [fx.reward_stars, "" if fx.reward_stars == 1 else "s"]
		EffectData.Kind.ADJACENT_MONSTERS_STATUS: t = "Apply %s to monsters next to the target" % st
		EffectData.Kind.TERRAIN: t = "Lay %s for %d Bells, radius %d" % [st, fx.amount, fx.radius]
		EffectData.Kind.ADD_STARS: t = "Gain %d Star%s" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.HASTEN: t = "Cut the %s cooldown by %s s" % [fx.group, _num(fx.amount / 10.0)]
		EffectData.Kind.REROLL_FACE: t = "Reroll %d face%s" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.FLIP_FACE:
			t = "Flip %d face%s" % [fx.amount, "" if fx.amount == 1 else "s"]
			if fx.value > 0:
				t += "; each Crack flipped deals %d damage to a monster within %d" % [fx.value, fx.radius]
		EffectData.Kind.SET_FACE: t = "Set %d face%s to Pips %d" % [fx.amount, "" if fx.amount == 1 else "s", fx.value]
		EffectData.Kind.ATTUNE_FACE: t = "Attune %d Essence face%s to %s" % [fx.amount, "" if fx.amount == 1 else "s", element_name(fx.element)]
		EffectData.Kind.GIFT_FACE: t = "Give %d face%s to the target" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.ADD_DIE: t = "Add %s to the next %s roll" % [fx.die.display_name if fx.die != null else "a die", fx.group]
		EffectData.Kind.LOAD_DIE: t = "Load the next %s roll" % fx.group
		EffectData.Kind.STEP_TO_TARGET: t = "Step up to %d hexes next to the target" % fx.amount
		_: t = String(EffectData.Kind.keys()[fx.kind]).capitalize()
	if fx.on_self:
		t += " (on yourself)"
	if fx.monsters_only:
		t += " (monsters only)"
	return t


## A drawback keyword with its rule and when it costs nothing (core rules 5.8).
static func drawback_text(d: DrawbackData) -> String:
	match d.kind:
		DrawbackData.Kind.SPOIL:
			return "Spoil %d. After the sockets are filled, your %d oldest Tray faces are discarded. Free when the Tray is empty or they expire within 2 s." % [d.amount, d.amount]
		DrawbackData.Kind.JAM:
			return "Jam %d. The next slot to the right cannot be played for %d s. Free when it is already locked that long." % [d.amount, d.amount]
		DrawbackData.Kind.ENRAGE:
			return "Enrage. If the target is alive at the next Bell, its next intent deals +%d. Free when it dies or its intent is answered first." % d.amount
		DrawbackData.Kind.RECOIL:
			return "Recoil %d. After the card resolves you take %d damage; Ward and Rind absorb it. Free when Ward you would lose at the Bell covers it." % [d.amount, d.amount]
		DrawbackData.Kind.EXHAUST:
			return "Exhaust. Your %s die sits out the class group's next roll. Never free." % String(d.element).capitalize()
		DrawbackData.Kind.CORRUPTION:
			return "Corruption +%d. Your Corruption gauge rises by %d. Free when the gauge has room." % [d.amount, d.amount]
		DrawbackData.Kind.KICK:
			return "Kick %d. After the card resolves you are pushed %d hex%s directly away from the target. Free when the hexes behind you are clear of telegraphs, canal and walls." % [d.amount, d.amount, "" if d.amount == 1 else "es"]
		DrawbackData.Kind.BACKFIRE:
			var secs: float = d.fuse_seconds if d.fuse_seconds > 0.0 else 3.0
			return "Backfire %d. %.1f s after the play, you and every adjacent unit take %d damage, allies included." % [d.amount, secs, d.amount]
	return ""


func socket_text(s: SocketData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var head: String = String(FACE_LETTERS.get(s.kind, "?"))
	if s.element != &"":
		head += " (%s)" % element_name(s.element)
	if s.required:
		head += ", needed"
	if s.min_pips > 0:
		parts.append("needs %d+" % s.min_pips)
	if s.add_pips_to_damage:
		parts.append("adds its value to damage")
	if s.apply_face_element:
		parts.append("hits with the face's element")
	if s.bonus_push > 0:
		parts.append("+%d push" % s.bonus_push)
	if s.bonus_area > 0:
		parts.append("+%d area" % s.bonus_area)
	if s.bonus_bells > 0:
		parts.append("+%d Bells" % s.bonus_bells)
	if s.bonus_summon_hp > 0:
		parts.append("+%d summon HP" % s.bonus_summon_hp)
	if s.rite_status_override != null:
		parts.append("the Rite becomes %s" % s.rite_status_override.display_name)
	for fx: EffectData in s.effects:
		parts.append(effect_text(fx).to_lower())
	return head + (": " + "; ".join(parts) if not parts.is_empty() else "")


## Which Answer verbs a card has (core rules 5.3): kill, cancel, delay,
## rotate, move.
func answer_verbs(card: CardData) -> PackedStringArray:
	var verbs: PackedStringArray = PackedStringArray()
	var all: Array[EffectData] = card.effects.duplicate()
	var pushes: bool = false
	for s: SocketData in card.sockets:
		all.append_array(s.effects)
		if s.bonus_push > 0:
			pushes = true
		if s.add_pips_to_damage:
			_add_verb(verbs, "kill")
	for fx: EffectData in all:
		match fx.kind:
			EffectData.Kind.DAMAGE, EffectData.Kind.DAMAGE_FROM_GAUGE, EffectData.Kind.DAMAGE_PER_STACK:
				_add_verb(verbs, "kill")
			EffectData.Kind.CANCEL_NEXT_INTENT:
				_add_verb(verbs, "cancel")
			EffectData.Kind.ROTATE_INTENTS:
				_add_verb(verbs, "rotate")
			EffectData.Kind.PUSH, EffectData.Kind.PULL, EffectData.Kind.VENT:
				pushes = true
				if fx.knockdown_min_hexes > 0:
					_add_verb(verbs, "cancel")
		var st: StatusData = find_status(fx.status) if fx.status != &"" else null
		if fx.kind == EffectData.Kind.APPLY_ELEMENT:
			for el: ElementData in elements:
				if el.id == fx.element:
					st = el.status
		if st != null:
			if st.delays_intents_bells > 0:
				_add_verb(verbs, "delay")
			if st.rotates_aimed_steps != 0 or st.rotates_declared_steps != 0:
				_add_verb(verbs, "rotate")
	if pushes:
		_add_verb(verbs, "move")
	return verbs


static func _add_verb(verbs: PackedStringArray, v: String) -> void:
	if not verbs.has(v):
		verbs.append(v)


static func enemy_tier(en: EnemyData) -> String:
	if en.boss:
		return "Boss"
	if en.elite:
		return "Elite"
	return "Minion" if en.threat <= 1 else "Standard"


func intent_text(i: IntentData) -> String:
	var speed: String = String(IntentData.Speed.keys()[i.speed]).capitalize()
	var anchor: String = String(IntentData.Anchor.keys()[i.anchor]).capitalize()
	var t: String = "%s, %s, %d hex%s, %d damage" % [speed, anchor, i.offsets.size(), "" if i.offsets.size() == 1 else "es", i.damage]
	if i.push > 0:
		t += ", push %d" % i.push
	if i.anchor == IntentData.Anchor.MARKED and i.marked_range > 0:
		t += ", placed within %d" % i.marked_range
	if i.centre_on_hero:
		t += ", centred on a hero"
	if i.dread:
		t += ", Dread"
	if i.offsets.is_empty():
		t = "Quiet"
	if i.pull > 0:
		t += ", pull %d" % i.pull
	if i.exposes:
		t += ", Exposed"
	if i.leap:
		t += ", leap"
	if i.ward_allies > 0:
		t += ", Ward %d to allies within %d" % [i.ward_allies, i.ward_radius]
	if i.self_status != &"":
		t += ", gains %s" % i.self_status
	return t


func answer_text(en: EnemyData) -> String:
	var verbs: PackedStringArray = PackedStringArray()
	var aimed: bool = false
	for i: IntentData in en.listed_intents():
		if i.anchor == IntentData.Anchor.AIMED:
			aimed = true
	if aimed:
		verbs.append_array(["push it", "rotate its aim"])
	else:
		verbs.append("step out of the sigils")
	verbs.append_array(["Lull it", "kill it before the Bell"])
	return ", ".join(verbs) + "."


## Every stored field that differs from its default, as "Name: value".
## Statuses, modifiers and gauges are described this way, so new fields
## show up in the Codex with no code change.
static func field_lines(res: Resource, skip: Array[StringName] = []) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var script: Script = res.get_script() as Script
	if script == null:
		return out
	for p: Dictionary in res.get_property_list():
		var name: StringName = p["name"]
		var usage: int = p["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		if name in [&"id", &"display_name", &"codex_text", &"unlock_hint", &"keywords", &"icon"] or skip.has(name):
			continue
		var v: Variant = res.get(name)
		var def: Variant = script.get_property_default_value(name)
		if v == def:
			continue
		match typeof(v):
			TYPE_BOOL:
				out.append(String(name).capitalize())
			TYPE_INT, TYPE_FLOAT:
				out.append("%s: %s" % [String(name).capitalize(), _num(float(v))])
			TYPE_STRING, TYPE_STRING_NAME:
				out.append("%s: %s" % [String(name).capitalize(), str(v).capitalize()])
	return out
