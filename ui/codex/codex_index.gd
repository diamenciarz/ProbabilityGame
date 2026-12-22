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
	&"elements": "Elements and statuses",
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
	SocketData.Kind.FORCE: "[F] Force", SocketData.Kind.MOTION: "[M] Motion",
	SocketData.Kind.WARD: "[W] Ward", SocketData.Kind.SPRING: "[S] Spring",
	SocketData.Kind.ANY: "[Any] Any face", SocketData.Kind.RARE: "Rare slot",
}

var entries: Dictionary = {}          # key -> CodexEntry
var order: Array[CodexEntry] = []     # in scan order
var warnings: PackedStringArray = PackedStringArray()
var unlocks: UnlockState
## Campaigns whose progress opens classes and Seen entries (the campaign save
## holds them, docs/ui/codex.md). The menus set this: the campaign being
## played, or every saved slot outside a campaign.
var campaigns: Array[CampaignSave] = []

var rules: RulesData
## Starter classes and base dice, from data/progression/starter_unlocks.tres.
var starters: StarterUnlocks = StarterUnlocks.new()
var classes: Array[ClassData] = []
var cards: Array[CardData] = []
var dice: Array[DiceData] = []
var dice_groups: Array[DiceGroupData] = []
var elements: Array[ElementData] = []
var statuses: Array[StatusData] = []
var enemies: Array[EnemyData] = []
var encounters: Array[EncounterData] = []
var modifiers: Array[ModifierData] = []
var lore: Array[LoreData] = []
var campaign_nights: Array[NightData] = []
var districts: Array[DistrictMapData] = []
var arenas: Array[ArenaData] = []
var tide_lists: Array[TideListData] = []
var rhythm_goals: Array[RhythmGoalData] = []

var _nights: NightList
var _icons: Dictionary = {}           # category -> placeholder Texture2D
var _card_owners: Dictionary = {}     # card id -> Array[ClassData]
var _class_elements: Dictionary = {}  # class id -> PackedStringArray
var _card_elements: Dictionary = {}   # card id -> PackedStringArray
var _night_of_district: Dictionary = {}  # district id -> int
var _night_of_arena: Dictionary = {}     # arena id -> int
var _node_of_arena: Dictionary = {}      # arena id -> MapNodeData
var _district_of_arena: Dictionary = {}  # arena id -> DistrictMapData
var _nights_of_enemy: Dictionary = {}    # enemy id -> PackedInt32Array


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
	elif res is EnemyData:
		enemies.append(res as EnemyData)
	elif res is EncounterData:
		encounters.append(res as EncounterData)
	elif res is ModifierData:
		modifiers.append(res as ModifierData)
	elif res is LoreData:
		lore.append(res as LoreData)
	elif res is NightData:
		campaign_nights.append(res as NightData)
	elif res is DistrictMapData:
		districts.append(res as DistrictMapData)
	elif res is ArenaData:
		arenas.append(res as ArenaData)
	elif res is TideListData:
		tide_lists.append(res as TideListData)
	elif res is RhythmGoalData:
		rhythm_goals.append(res as RhythmGoalData)
	elif res == null:
		warnings.append("content warning: could not load %s" % path)
	# Summons are not Codex entries of their own. District maps and arenas are.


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
	if e.unlock_rule == &"always" or unlocks.campaign_unlocks.has(key):
		return UnlockState.State.KNOWN
	if e.unlocked_with_class != &"" and class_open(e.unlocked_with_class):
		return UnlockState.State.KNOWN
	if e.unlock_night > 0 and night_open(e.unlock_night):
		return UnlockState.State.KNOWN
	for save: CampaignSave in campaigns:
		if save != null and save.codex_seen.has(key):
			return UnlockState.State.SEEN
	if e.unlock_rule == &"sightings":
		var n: int = unlocks.sightings_of(key)
		if n >= UnlockState.KNOWN_AFTER_SIGHTINGS:
			return UnlockState.State.KNOWN
		if n >= 1:
			return UnlockState.State.SEEN
	return UnlockState.State.LOCKED


## True when the class can be picked: open from the start (`StarterUnlocks`),
## or opened by a Night won in one of `campaigns`.
func class_open(class_id: StringName) -> bool:
	if starters.starter_classes.has(class_id):
		return true
	for save: CampaignSave in campaigns:
		if save != null and save.is_class_unlocked(class_id):
			return true
	return false


## Night 1 is always open. Night N opens when Night N-1 is cleared on this
## profile or in any campaign the Codex is reading.
func night_open(night: int) -> bool:
	if night <= 1:
		return true
	if unlocks != null and unlocks.has_cleared(night - 1):
		return true
	for save: CampaignSave in campaigns:
		if save != null and save.is_cleared(night - 1):
			return true
	return false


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
			for e: EffectData in s.effects:
				_add_el(els, e.element)
		_card_elements[card.id] = els
	for c: ClassData in classes:
		var els: PackedStringArray = PackedStringArray()
		for card: CardData in c.keepsakes + c.deck:
			if card != null:
				for el: String in elements_of_card(card.id):
					_add_el(els, StringName(el))
		_class_elements[c.id] = els
	_derive_campaign()


func _derive_campaign() -> void:
	_night_of_district.clear()
	_night_of_arena.clear()
	_node_of_arena.clear()
	_district_of_arena.clear()
	_nights_of_enemy.clear()
	for night: NightData in campaign_nights:
		var n: int = _night_number(night)
		if night.map != null:
			_night_of_district[night.map.id] = n
			for node: MapNodeData in night.map.nodes:
				if node == null or node.arena == null:
					continue
				_night_of_arena[node.arena.id] = n
				_node_of_arena[node.arena.id] = node
				_district_of_arena[node.arena.id] = night.map
		if night.tides != null:
			for tide: TideData in night.tides.tides:
				if tide == null:
					continue
				for enemy_id: String in tide.enemy_ids:
					_add_enemy_night(StringName(enemy_id), n)
				for enemy_id: String in tide.standard_enemy_ids:
					_add_enemy_night(StringName(enemy_id), n)
	for enc: EncounterData in encounters:
		var n: int = 0
		for arena: ArenaData in enc.arenas:
			if arena != null and _night_of_arena.has(arena.id):
				n = int(_night_of_arena[arena.id])
				break
		if n == 0:
			continue
		if enc.boss != null:
			_add_enemy_night(enc.boss.id, n)
		if enc.off_board != null:
			_add_enemy_night(enc.off_board.id, n)
		for en: EnemyData in enc.enemies:
			if en != null:
				_add_enemy_night(en.id, n)
	for en: EnemyData in enemies:
		if en.split_into != null:
			for n: int in _nights_of(en.id):
				_add_enemy_night(en.split_into.id, n)


func _add_enemy_night(enemy_id: StringName, night: int) -> void:
	if enemy_id == &"" or night <= 0:
		return
	var list: PackedInt32Array = _nights_of_enemy.get(enemy_id, PackedInt32Array())
	if not list.has(night):
		list.append(night)
	_nights_of_enemy[enemy_id] = list


func _nights_of(enemy_id: StringName) -> PackedInt32Array:
	return _nights_of_enemy.get(enemy_id, PackedInt32Array())


static func _night_number(night: NightData) -> int:
	if night == null:
		return 0
	var id: String = String(night.id)
	if id.begins_with("night"):
		return int(id.trim_prefix("night"))
	return 0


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
	for el: ElementData in elements:
		_add(_element_entry(el))
	for s: StatusData in statuses:
		_add(_status_entry(s))
	_add(_telegraph_page())
	_add(_lessons_page())
	for en: EnemyData in enemies:
		_add(_enemy_entry(en))
	for enc: EncounterData in encounters:
		_add(_encounter_entry(enc))
	for m: ModifierData in modifiers:
		_add(_modifier_entry(m))
	for l: LoreData in lore:
		_add(_lore_entry(l))
	for d: DistrictMapData in districts:
		_add(_district_entry(d))
		for node: MapNodeData in d.nodes:
			_add(_arena_entry(d, node))
	_add_mechanic_pages()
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


## "Joins when Night 1, The Tallow Reach, is won" for a class a Night opens.
func _class_unlock_hint(class_id: StringName) -> String:
	if _nights == null:
		_nights = NightList.load_default()
	for n: NightList.Entry in _nights.nights:
		if n.unlock_classes.has(String(class_id)):
			return "Joins when Night %d, %s, is won" % [n.number, n.display_name]
	return "Unlocked by clearing Nights"


func _class_entry(c: ClassData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"class", &"classes", c.id, c.display_name, c)
	e.unlock_rule = &"always" if _is_starter_class(c) else &"campaign"
	e.unlocked_with_class = c.id
	e.unlock_hint = _class_unlock_hint(c.id)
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
	return e


func _card_entry(card: CardData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"card", &"cards", card.id, card.display_name, card)
	e.icon = card.icon
	var owner: ClassData = owner_of(card.id)
	var group_name: String = GROUP_NAMES[card.group] if card.group < GROUP_NAMES.size() else "?"
	e.summary = "%s · %s s cooldown" % [group_name, _num(card.cooldown_seconds)]
	e.sort_cooldown = card.cooldown_seconds
	e.unlock_rule = &"always" if _is_starter_class(owner) else &"campaign"
	e.unlocked_with_class = owner.id if owner != null else &""
	e.unlock_hint = "Unlocked with %s" % owner.display_name if owner != null else "Unlocked by campaign progress"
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
	e.summary = "Die · d6"
	e.unlock_rule = &"always" if starters.base_dice.has(d.id) else &"campaign"
	e.unlock_hint = "Unlocked by campaign progress"
	e.rules.append("Faces: " + faces_text(d))
	var odds: Dictionary = die_odds(d)
	e.rules.append("Average Force %s per landed face · Blank %d%% · bright %d%%" % [_num(snappedf(odds["force"], 0.01)), roundi(odds["blank"] * 100.0), roundi(odds["bright"] * 100.0)])
	for spec: Dictionary in d.faces:
		for k: StringName in Face.from_spec(spec).symbols:
			e.add_facet("Symbol", String(k).capitalize())
		if Face.from_spec(spec).is_blank():
			e.add_facet("Symbol", "Blank")
	return e


func _group_entry(g: DiceGroupData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"dice_group", &"dice", g.id, g.display_name, g)
	e.summary = "Dice group · %s s cooldown" % _num(g.cooldown_seconds)
	e.sort_cooldown = g.cooldown_seconds
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Unlocked with its class"
	for c: ClassData in classes:
		if c.class_dice == g or c.satchel_dice == g:
			e.add_link("Classes", "class/" + c.id)
			e.sort_class = c.display_name
			e.unlocked_with_class = c.id
			if _is_starter_class(c):
				e.unlock_rule = &"always"
	e.rules.append(group_text(g))
	var odds: Dictionary = group_odds(g)
	e.rules.append("Expected Force %s per roll · a Blank waits %d%% · Doubles %s%% · Jackpot %s%%" % [_num(snappedf(odds["force"], 0.01)), roundi(odds["blank"] * 100.0), _num(snappedf(odds["doubles"] * 100.0, 0.1)), _num(snappedf(odds["jackpot"] * 100.0, 0.01))])
	for i: int in g.dice.size():
		var d: DiceData = g.dice[i]
		if d != null:
			e.add_link("Dice", "die/" + d.id)
	e.add_facet("Group", g.display_name)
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
	e.add_facet("Element", el.display_name)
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


## Every edge hint (data/hints) with its full sentence: where F1 on a hint
## goes when no closer entry explains it (first-night.md 2.3).
func _lessons_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"enemies", &"lessons", "Fight lessons", null)
	e.page = &"lessons"
	e.unlock_rule = &"always"
	e.summary = "The short hints shown at the edge of a fight"
	e.rules.append("Answer: a card that hits, moves or shields a hex inside an enemy telegraph is an Answer, and its slot comes back at half time.")
	e.rules.append("Keep a card ready when a telegraph is on you: a full cooldown bar on every slot leaves no way to answer it.")
	e.rules.append("Your Move has a cost shown on its button. Spend it to leave a telegraph when no card can answer it.")
	e.rules.append("Monster attacks hit monsters too. A monster standing in another's telegraph is a Turnabout waiting to happen, and pays Force faces.")
	e.rules.append("A red outline on an ally means your card would hurt them; red on your own hero means the play or its drawback hurts you.")
	e.rules.append("Crossed blades (Riposte) bounce a hit back at you: push or move the monster instead. A Barnacle shell absorbs small hits; hit it for 4 or more at once, or push it, to crack it.")
	e.rules.append("Faces in the Tray fade after a while. Click a face to use it on its own (its basic use) before it goes.")
	e.rules.append("Recoil costs nothing while Ward covers it.")
	e.add_link("Related", "page/telegraphs")
	return e


func _enemy_entry(en: EnemyData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"enemy", &"enemies", en.id, en.display_name, en)
	e.icon = enemy_portrait(en.id)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "Meet it in a fight"
	var tier: String = enemy_tier(en)
	var role: String = enemy_role(en)
	e.summary = "%s%s%s" % [tier, " · %s" % role if role != "" else "", " · Canal-born" if en.canal_born else ""]
	if en.boss:
		e.rules.append("HP %d at 1 player, scaled like an elite. Moves %d hex%s per Bell%s." % [en.max_hp, en.move, "" if en.move == 1 else "es", ", on canal hexes only" if en.canal_bound else ""])
	elif en.off_board:
		e.rules.append("Off the board: it cannot be targeted, damaged or killed. Moves %d." % en.move)
	else:
		e.rules.append("HP %d · threat %d · moves %d hex%s per Bell%s" % [en.max_hp, en.threat, en.move, "" if en.move == 1 else "es", ", on canal hexes only" if en.canal_bound else ""])
	if role != "":
		e.rules.append("Role: %s." % role)
	if en.canal_bound:
		e.rules.append("A push or pull stops at the canal edge and deals no Bump.")
	if en.immovable:
		e.rules.append("Immovable: it cannot be pushed or pulled.")
	if en.pairs:
		e.rules.append("Pairs with another of the same kind. The tape hits the hexes between them.")
	if en.prefers_buildings:
		e.rules.append("Walks to the fight's building and attacks it.")
	if en.indemnity:
		e.rules.append("Indemnity: co-signs with its nearest adds. While the tapes stand, hits on this boss are paid by the bound adds.")
		e.add_link("Mechanics", "page/indemnity")
	if en.split_into != null and en.split_on_hit > 0:
		e.rules.append("Splits: one hit that takes %d HP or more places %d × %s on the nearest free street hexes." % [en.split_on_hit, en.split_count, en.split_into.display_name])
		e.add_link("Splits into", "enemy/" + en.split_into.id)
	for i: int in en.start_statuses.size():
		var stacks: int = en.start_status_stacks[i] if i < en.start_status_stacks.size() else 1
		var st: StatusData = en.start_statuses[i]
		e.rules.append("Spawns with %s %d." % [st.display_name if st != null else "status", stacks])
	for g: GuardData in en.guards:
		e.rules.append("Guard: %s." % guard_text(g))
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
			e.rules.append("Guard: %s." % guard_text(g))
			if g.kind == GuardData.Kind.MOULD:
				e.add_link("Mechanics", "page/mould")
		if phase.hold_until_mould_break:
			e.rules.append("This phase holds until the Mould breaks, even if HP has already dropped.")
		if phase.seal_wellsprings:
			e.rules.append("Seals the wellsprings.")
		if phase.adds != null:
			var add_names: PackedStringArray = PackedStringArray()
			for add: EnemyData in phase.adds.enemies:
				if add != null:
					add_names.append(add.display_name)
					e.add_link("Adds", "enemy/" + add.id)
			if not add_names.is_empty():
				e.rules.append("Adds in %s: %s (%d%% of the add budget)." % [phase.display_name, ", ".join(add_names), phase.adds.threat_percent])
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
			e.rules.append("Intent: " + intent_text(intent))
			e.add_facet("Speed", String(IntentData.Speed.keys()[intent.speed]).capitalize())
			e.add_facet("Anchor", String(IntentData.Anchor.keys()[intent.anchor]).capitalize())
	_link_intent_mechanics(e, en)
	e.rules.append("How to answer it: " + answer_text(en))
	e.add_facet("Tier", tier)
	e.add_facet("Canal-born", "Canal-born" if en.canal_born else "Land")
	if role != "":
		e.add_facet("Role", role)
	for n: int in _nights_of(en.id):
		e.add_facet("Night", "Night %d" % n)
		e.add_link("Nights", _district_key_for_night(n))
	e.add_link("Related", "page/telegraphs")
	return e


func _encounter_entry(enc: EncounterData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"encounter", &"enemies", enc.id, enc.display_name, enc)
	e.unlock_rule = &"sightings"
	e.unlock_hint = "Fight it in a night"
	e.summary = "Encounter · %s" % objective_name(enc.objective)
	e.rules.append("Objective: %s." % objective_name(enc.objective))
	for i: int in enc.enemies.size():
		var en: EnemyData = enc.enemies[i]
		var n: int = enc.counts[i] if i < enc.counts.size() else 1
		e.rules.append("%d × %s" % [n, title_of("enemy/" + en.id)])
		e.add_link("Enemies", "enemy/" + en.id)
	if enc.boss != null:
		e.rules.append("Boss: %s. Adds are the 1-player list (%d%% of 1-player threat) once per player." % [title_of("enemy/" + enc.boss.id), enc.add_threat_percent])
		e.add_link("Enemies", "enemy/" + enc.boss.id)
		e.icon = enemy_portrait(enc.boss.id)
	if enc.elite != null:
		var counts: PackedStringArray = PackedStringArray()
		for n: int in enc.elites_by_players:
			counts.append(str(n))
		e.rules.append("Elite: %s; elites for 1 to %d players: %s" % [title_of("enemy/" + enc.elite.id), enc.elites_by_players.size(), ", ".join(counts)])
		e.add_link("Enemies", "enemy/" + enc.elite.id)
	if enc.off_board != null:
		e.rules.append("Off-board: %s." % enc.off_board.display_name)
		e.add_link("Enemies", "enemy/" + enc.off_board.id)
	if enc.rhythm:
		e.rules.append("The Bell uses per-Bell offsets, Tuning Weights and Detune.")
		e.add_link("Mechanics", "page/detune")
		e.add_link("Mechanics", "page/tuning_weights")
	if enc.leviathan_surge:
		e.rules.append("Leviathan Surge runs in this fight.")
	if enc.rhythm_goal != null:
		e.rules.append("Win: the boss is beaten and the Slumber meter is full.")
		e.add_link("Mechanics", "page/leviathan_slumber")
	if enc.objective == EncounterData.Objective.HOLD:
		e.add_link("Mechanics", "page/hold")
	if enc.citizen_count > 0:
		e.rules.append("Protect citizens: %d choristers, %d HP each at Fathom 0." % [enc.citizen_count, enc.citizen_hp])
	if enc.destroy_hp > 0:
		e.rules.append("Destroy: %d HP%s, within %d Bells." % [enc.destroy_hp, ", scaled like an elite" if enc.destroy_elite else "", enc.destroy_bells])
	for arena: ArenaData in enc.arenas:
		if arena != null:
			e.add_link("Arenas", "arena/" + arena.id)
			if e.icon == null:
				e.icon = district_portrait(arena.district)
	return e


func _district_entry(d: DistrictMapData) -> CodexEntry:
	var e: CodexEntry = _new_entry(&"district", &"lore", d.id, d.display_name, d)
	var night: int = int(_night_of_district.get(d.id, 0))
	e.icon = district_portrait(d.id)
	e.unlock_night = night
	e.unlock_rule = &"always" if night <= 1 else &"campaign"
	e.unlock_hint = "Always known" if night <= 1 else "Clear Night %d" % (night - 1)
	e.summary = "District" + (" · Night %d" % night if night > 0 else "")
	if d.summary != "":
		e.rules.append(d.summary)
		e.lore = d.summary
	e.rules.append("The route is fixed.")
	for campaign_night: NightData in campaign_nights:
		if campaign_night.map == null or campaign_night.map.id != d.id:
			continue
		if campaign_night.rhythm:
			e.rules.append("This Night uses the Bell's rhythm: Detune, Tuning Weights and the Slumber meter.")
			e.add_link("Mechanics", "page/detune")
			e.add_link("Mechanics", "page/tuning_weights")
			e.add_link("Mechanics", "page/leviathan_slumber")
		if campaign_night.leviathan_surge:
			e.rules.append("The Leviathan Surge runs in this Night's fights before the finale.")
			e.add_link("Mechanics", "page/leviathan_surge")
	for node: MapNodeData in d.nodes:
		if node == null:
			continue
		var line: String = "%s · %s" % [node.display_name, objective_name(_node_objective(node))]
		if node.building != "":
			line += " · %s" % node.building
		e.rules.append(line)
		if node.blurb != "":
			e.rules.append(node.blurb)
		if node.arena != null:
			e.add_link("Arenas", "arena/" + node.arena.id)
	e.add_facet("Place", d.display_name)
	if night > 0:
		e.add_facet("Night", "Night %d" % night)
	return e


func _arena_entry(d: DistrictMapData, node: MapNodeData) -> CodexEntry:
	if node == null or node.arena == null:
		return null
	var arena: ArenaData = node.arena
	var title: String = node.display_name if node.display_name != "" else String(arena.id).capitalize()
	var e: CodexEntry = _new_entry(&"arena", &"lore", arena.id, title, arena)
	var night: int = int(_night_of_arena.get(arena.id, _night_of_district.get(d.id, 0)))
	e.icon = district_portrait(arena.district if arena.district != &"" else d.id)
	e.unlock_night = night
	e.unlock_rule = &"always" if night <= 1 else &"campaign"
	e.unlock_hint = "Always known" if night <= 1 else "Clear Night %d" % (night - 1)
	var objective: EncounterData.Objective = _node_objective(node)
	e.summary = "Arena · %s" % objective_name(objective)
	e.rules.append("District: %s. Radius %d." % [d.display_name, arena.radius])
	e.rules.append("Objective: %s." % objective_name(objective))
	if node.building != "":
		var hp: int = rules.building_hp if rules != null else 12
		e.rules.append("Building: %s, %d hexes, %d HP each." % [node.building, arena.buildings.size(), hp])
	if node.blurb != "":
		e.rules.append(node.blurb)
		e.lore = node.blurb
	if not arena.canal.is_empty():
		e.rules.append("Canal hexes: %d. Wellsprings: %d." % [arena.canal.size(), arena.wellsprings.size()])
	if not arena.walls.is_empty():
		e.rules.append("Walls: %d hexes." % arena.walls.size())
	if not arena.tuning_objects.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for w: TuningObjectData in arena.tuning_objects:
			if w != null:
				names.append(w.display_name)
		e.rules.append("Tuning Weights: %s." % ", ".join(names))
		e.add_link("Mechanics", "page/tuning_weights")
	if node.citizen_count > 0:
		e.rules.append("Protect citizens: %d start here." % node.citizen_count)
	if node.destroy_hp > 0:
		e.rules.append("Destroy: %d HP%s, within %d Bells." % [node.destroy_hp, ", scaled like an elite" if node.destroy_elite else "", node.destroy_bells])
	if objective == EncounterData.Objective.HOLD:
		e.add_link("Mechanics", "page/hold")
	e.add_link("District", "district/" + d.id)
	e.add_facet("Place", d.display_name)
	if night > 0:
		e.add_facet("Night", "Night %d" % night)
	e.add_facet("Objective", objective_name(objective))
	return e


func _add_mechanic_pages() -> void:
	if _has_hold():
		_add(_hold_page())
	if _indemnity_boss() != null:
		_add(_indemnity_page())
	if _has_mould():
		_add(_mould_page())
	if _detune_intent() != null:
		_add(_detune_page())
	if _rhythm_goal() != null:
		_add(_slumber_page())
	if _first_weight() != null:
		_add(_weights_page())
	if _has_surge():
		_add(_surge_page())


func _hold_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"elements", &"hold", "Hold", null)
	e.page = &"hold"
	e.unlock_night = _first_hold_night()
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night %d" % maxi(e.unlock_night - 1, 1)
	e.summary = "Mechanic · fight objective"
	var hp: int = rules.building_hp if rules != null else 12
	e.rules.append("A Hold fight is a Defend fight that names one building. The fight is lost as soon as fewer than half of its hexes still stand.")
	e.rules.append("Each building hex has %d HP. Monsters that hunt the building walk to it and attack it." % hp)
	for d: DistrictMapData in districts:
		for node: MapNodeData in d.nodes:
			if node != null and _node_objective(node) == EncounterData.Objective.HOLD and node.arena != null:
				e.add_link("Arenas", "arena/" + node.arena.id)
	e.add_facet("Kind", "Mechanic")
	return e


func _indemnity_page() -> CodexEntry:
	var boss: EnemyData = _indemnity_boss()
	var e: CodexEntry = _new_entry(&"page", &"elements", &"indemnity", "Indemnity", null)
	e.page = &"indemnity"
	e.icon = AssetLookup.night3_art(&"indemnity_padlock")
	var night: int = _first_night_of(boss.id) if boss != null else 3
	e.unlock_night = night
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night %d" % maxi(night - 1, 1)
	e.summary = "Mechanic · boss"
	e.rules.append("The boss co-signs with its nearest clerks: tapes run from it to bound adds, and a padlock appears on its health bar.")
	e.rules.append("While the tapes stand, every hit on the boss is paid by the bound adds instead, split across them.")
	e.rules.append("A tape breaks when a bound add dies or is pushed away from the boss. An area card that hits a bound add and the boss hits that add twice: once for its own hex, once for the boss's share.")
	if boss != null:
		e.add_link("Boss", "enemy/" + boss.id)
		if boss.codex_text != "":
			e.lore = boss.codex_text
	e.add_facet("Kind", "Mechanic")
	return e


func _mould_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"elements", &"mould", "Mould", null)
	e.page = &"mould"
	e.icon = AssetLookup.night4_art(&"mould_crack")
	var night: int = _first_night_of(&"the_unrung")
	if night <= 0:
		night = 4
	e.unlock_night = night
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night %d" % maxi(night - 1, 1)
	e.summary = "Mechanic · guard"
	var g: GuardData = _mould_guard()
	if g != null:
		e.rules.append("%s: ordinary cards cannot crack it, and every hit it absorbs reflects %d." % [g.display_name, g.reflect_damage])
	e.rules.append("A monster charged, pushed, skidded or Bumped into the Mould shatters it, cancels the boss's live attack and leaves it Exposed. A hero Bump does not. A Skeleton Key's Pick opens it as it opens any shell.")
	e.rules.append("The Moulded phase holds until the Mould breaks, even if HP has already dropped.")
	e.add_link("Boss", "enemy/the_unrung")
	e.add_facet("Kind", "Mechanic")
	return e


func _detune_page() -> CodexEntry:
	var intent: IntentData = _detune_intent()
	var e: CodexEntry = _new_entry(&"page", &"elements", &"detune", "Detune", null)
	e.page = &"detune"
	e.icon = AssetLookup.night5_art(&"detune_fork_icon")
	e.unlock_night = 5
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night 4"
	e.summary = "Mechanic · Bell rhythm"
	e.rules.append("Detune is a support intent with no hexes: a tuning-fork icon over the singer and over the note it targets. The icon shows which note will move, never which way.")
	if intent != null:
		e.rules.append("At the next Bell it adds %s s to note %d's offset, %s." % [_num(intent.shift_bell), intent.target_note, "in the direction the note already leans (either way if it is in tune)" if intent.shift_away else "by that signed amount"])
		if intent.interruptible:
			e.rules.append("It is interrupted, and does nothing, if before then its singer takes damage from a hero, is pushed, pulled or knocked down, is Lulled, or dies. Interrupting a Detune counts as an Answer.")
	e.add_link("Enemies", "enemy/hush_acolyte")
	e.add_link("Enemies", "enemy/precentor")
	e.add_facet("Kind", "Mechanic")
	return e


func _slumber_page() -> CodexEntry:
	var goal: RhythmGoalData = _rhythm_goal()
	var e: CodexEntry = _new_entry(&"page", &"elements", &"leviathan_slumber", "Leviathan Slumber", null)
	e.page = &"leviathan_slumber"
	e.icon = AssetLookup.night5_art(&"leviathan_eye_half")
	e.unlock_night = 5
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night 4"
	e.summary = "Mechanic · finale"
	if goal != null:
		e.rules.append("An eye above the stave with %d lids; it starts with %d closed." % [goal.meter_size, goal.meter_start])
		e.rules.append("At each Bell: an in-tune Bell (offset %s s or less) closes one lid, a badly-out Bell (%s s or more) opens one, anything between changes nothing." % [_num(goal.in_tune_seconds), _num(goal.badly_out_seconds)])
		e.rules.append("All %d closed means the Leviathan is asleep. The party wins when both are true at a Bell: the boss is beaten, and the Slumber meter is full." % goal.meter_size)
		e.rules.append("The fight's first %d Bells are clean. The stave shows the next %d notes. The meter only tracks progress; the stave alone says early or late." % [goal.clean_bells, goal.stave_notes])
		if goal.song_offsets.size() == goal.song_weights.size() and not goal.song_offsets.is_empty():
			var bits: PackedStringArray = PackedStringArray()
			for i: int in goal.song_offsets.size():
				bits.append("%s s (%d%%)" % [_num(goal.song_offsets[i]), goal.song_weights[i]])
			e.rules.append("The Choir's song: while the boss stands, each new note arrives with its own offset: %s." % ", ".join(bits))
			e.rules.append("When the boss falls, new notes arrive on time. Remaining singers can still Detune.")
	e.add_link("Boss", "enemy/precentor")
	e.add_link("Enemies", "enemy/leviathan")
	e.add_facet("Kind", "Mechanic")
	return e


func _weights_page() -> CodexEntry:
	var w: TuningObjectData = _first_weight()
	var e: CodexEntry = _new_entry(&"page", &"elements", &"tuning_weights", "Tuning Weights", null)
	e.page = &"tuning_weights"
	e.icon = AssetLookup.night5_art(&"brass_weight")
	e.unlock_night = 5
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night 4"
	e.summary = "Mechanic · Bell rhythm"
	e.rules.append("Two bronze weights hang on chains from the tower's mechanism: the Brass Weight and the Iron Weight. A hit on one moves the next Bell. One makes it earlier, the other later. Which does which is chosen at random when the night starts and holds for the whole night.")
	e.rules.append("Nothing on the Weights says which is which. The player finds out by hitting one and watching the next note slide on the stave.")
	if w != null:
		e.rules.append("A hit moves the next Bell by %s s. After a hit a Weight cannot move the Bell again for %s s." % [_num(absf(w.amount)), _num(w.settle_seconds)])
	e.rules.append("A hit is any hero card that damages or pushes the Weight, a Move that strikes it, a Bump into it, a hero's shot reaching it, or any monster's or the Leviathan's attack that covers it.")
	e.rules.append("The Weights are objects: they block movement and lines, cannot be killed or moved, and have no HP.")
	for arena: ArenaData in arenas:
		if not arena.tuning_objects.is_empty():
			e.add_link("Arenas", "arena/" + arena.id)
	e.add_facet("Kind", "Mechanic")
	return e


func _surge_page() -> CodexEntry:
	var e: CodexEntry = _new_entry(&"page", &"elements", &"leviathan_surge", "Leviathan Surge", null)
	e.page = &"leviathan_surge"
	e.icon = AssetLookup.night5_art(&"leviathan_eye_half")
	e.unlock_night = 5
	e.unlock_rule = &"campaign"
	e.unlock_hint = "Clear Night 4"
	e.summary = "Mechanic · Night 5"
	if rules != null:
		e.rules.append("Every %d Bells the Leviathan declares this intent on each hero." % rules.surge_every_bells)
		if rules.surge_intent != null:
			e.rules.append(intent_text(rules.surge_intent) + ", centred on a hero.")
		if rules.surge_from_fathom > 0:
			e.rules.append("The Surge runs from Fathom %d." % rules.surge_from_fathom)
	e.rules.append("The Surge runs in Night 5 fights before the finale, and stops in the finale itself.")
	e.add_link("District", "district/the_constant")
	e.add_link("Enemies", "enemy/leviathan")
	e.add_facet("Kind", "Mechanic")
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
	e.unlock_rule = &"always" if l.always_known else &"campaign"
	e.unlock_hint = l.unlock_hint if l.unlock_hint != "" else "Unlocked in the campaign"
	e.summary = "Lore" + (" · %s" % l.place if l.place != "" else "")
	e.lore = l.codex_text
	e.add_facet("Place", l.place)
	if l.night > 0:
		e.add_facet("Night", "Night %d" % l.night)
	return e


## Links that point back: a die links to the groups that use it, an element
## to the cards that apply it.
func _link_backwards() -> void:
	for e: CodexEntry in order.duplicate():
		for target: String in e.linked_keys():
			var t: CodexEntry = entries.get(target)
			if t == null:
				continue
			match [e.kind, t.kind]:
				[&"dice_group", &"die"]:
					t.add_link("Used in groups", e.key)
				[&"card", &"status"]:
					t.add_link("Applied by", e.key)
				[&"district", &"arena"]:
					t.add_link("District", e.key)
				[&"enemy", &"district"]:
					t.add_link("Enemies", e.key)
				[&"arena", &"page"]:
					t.add_link("Arenas", e.key)
	for e: CodexEntry in order:
		if e.kind != &"die":
			continue
		for k: String in e.links.get("Used in groups", PackedStringArray()):
			var g: DiceGroupData = (entries[k] as CodexEntry).resource as DiceGroupData
			e.add_facet("Group", g.display_name)


func enemy_portrait(enemy_id: StringName) -> Texture2D:
	var frames: SpriteFrames = AssetLookup.enemy_frames(enemy_id)
	if frames != null:
		var anim: StringName = &"idle" if frames.has_animation(&"idle") else &""
		if anim == &"":
			var names: PackedStringArray = frames.get_animation_names()
			if not names.is_empty():
				anim = StringName(names[0])
		if anim != &"" and frames.get_frame_count(anim) > 0:
			var tex: Texture2D = frames.get_frame_texture(anim, 0)
			if tex != null:
				return tex
	if enemy_id == &"leviathan":
		return AssetLookup.night5_art(&"leviathan_eye_half")
	return null


func district_portrait(district: StringName) -> Texture2D:
	var backdrop: Texture2D = AssetLookup.district_backdrop(district)
	if backdrop != null:
		return backdrop
	return AssetLookup.district_tile(district, "tile_floor_cobble")


static func enemy_role(en: EnemyData) -> String:
	if en.off_board:
		return "Off-board"
	if en.boss:
		return "Boss"
	if en.keywords.has("object"):
		return "Object"
	if en.keywords.has("citizen"):
		return "Corrupted citizen"
	if en.canal_born or en.keywords.has("canal") or en.keywords.has("canal-born"):
		return "Canal-born"
	if en.elite:
		return "Elite"
	return ""


static func guard_text(g: GuardData) -> String:
	if g == null:
		return ""
	if g.kind == GuardData.Kind.MOULD:
		return "%s: ordinary cards cannot crack it; every hit it absorbs reflects %d" % [g.display_name, g.reflect_damage]
	if g.kind == GuardData.Kind.BARNACLE:
		return "%s: shell %d, breaks on a hit of %d or more, or on a push" % [g.display_name, g.shell, g.break_damage]
	return "%s: Riposte, parry %d" % [g.display_name, g.parry_damage]


static func objective_name(objective: EncounterData.Objective) -> String:
	match objective:
		EncounterData.Objective.DEFEND:
			return "Defend"
		EncounterData.Objective.HOLD:
			return "Hold"
		EncounterData.Objective.PROTECT_CITIZENS:
			return "Protect citizens"
		EncounterData.Objective.DESTROY:
			return "Destroy"
		_:
			return "Clear"


static func _node_objective(node: MapNodeData) -> EncounterData.Objective:
	if node.objective == EncounterData.Objective.DEFEND and node.building == "":
		return EncounterData.Objective.CLEAR
	return node.objective


func _district_key_for_night(night: int) -> String:
	for d: DistrictMapData in districts:
		if int(_night_of_district.get(d.id, 0)) == night:
			return "district/" + d.id
	return ""


func _first_night_of(enemy_id: StringName) -> int:
	var nights: PackedInt32Array = _nights_of(enemy_id)
	var best: int = 0
	for n: int in nights:
		if best == 0 or n < best:
			best = n
	return best


func _has_hold() -> bool:
	for d: DistrictMapData in districts:
		for node: MapNodeData in d.nodes:
			if node != null and _node_objective(node) == EncounterData.Objective.HOLD:
				return true
	for enc: EncounterData in encounters:
		if enc.objective == EncounterData.Objective.HOLD:
			return true
	return false


func _first_hold_night() -> int:
	var best: int = 0
	for d: DistrictMapData in districts:
		var night: int = int(_night_of_district.get(d.id, 0))
		for node: MapNodeData in d.nodes:
			if node != null and _node_objective(node) == EncounterData.Objective.HOLD:
				if best == 0 or (night > 0 and night < best):
					best = night
	return best if best > 0 else 3


func _indemnity_boss() -> EnemyData:
	for en: EnemyData in enemies:
		if en.indemnity:
			return en
	return null


func _has_mould() -> bool:
	return _mould_guard() != null


func _mould_guard() -> GuardData:
	for en: EnemyData in enemies:
		for g: GuardData in en.guards:
			if g != null and g.kind == GuardData.Kind.MOULD:
				return g
		for phase: BossPhaseData in en.phases:
			for g: GuardData in phase.guards:
				if g != null and g.kind == GuardData.Kind.MOULD:
					return g
	return null


func _detune_intent() -> IntentData:
	for en: EnemyData in enemies:
		for intent: IntentData in en.listed_intents():
			if intent != null and (intent.shift_bell != 0.0 or (intent.support and intent.interruptible)):
				return intent
	return null


func _rhythm_goal() -> RhythmGoalData:
	if not rhythm_goals.is_empty():
		return rhythm_goals[0]
	for enc: EncounterData in encounters:
		if enc.rhythm_goal != null:
			return enc.rhythm_goal
	return null


func _has_surge() -> bool:
	for night: NightData in campaign_nights:
		if night.leviathan_surge:
			return true
	for enc: EncounterData in encounters:
		if enc.leviathan_surge:
			return true
	return rules != null and rules.surge_intent != null and _night_has_rhythm()


func _night_has_rhythm() -> bool:
	for night: NightData in campaign_nights:
		if night.rhythm:
			return true
	return false


func _first_weight() -> TuningObjectData:
	for arena: ArenaData in arenas:
		for w: TuningObjectData in arena.tuning_objects:
			if w != null:
				return w
	return null


func _link_intent_mechanics(e: CodexEntry, en: EnemyData) -> void:
	for intent: IntentData in en.listed_intents():
		if intent == null:
			continue
		if intent.shift_bell != 0.0 or (intent.support and intent.interruptible):
			e.add_link("Mechanics", "page/detune")
		if intent.lay_terrain != &"":
			e.add_link("Statuses", "status/" + intent.lay_terrain)
		if intent.status != &"":
			e.add_link("Statuses", "status/" + intent.status)
		if intent.spawn_enemy != null:
			e.add_link("Summons", "enemy/" + intent.spawn_enemy.id)


# --- Text --------------------------------------------------------------------

static func _num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))
	return str(snappedf(v, 0.01))


static func _steps(n: int) -> String:
	return "%d step%s (%d degrees)" % [n, "" if n == 1 else "s", n * 60]


## A die's six faces as written in the rules: "force x1; force x2; blank".
static func faces_text(d: DiceData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for spec: Dictionary in d.faces:
		parts.append(Face.from_spec(spec).text())
	return "; ".join(parts)


func group_text(g: DiceGroupData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for d: DiceData in g.dice:
		if d != null:
			parts.append("%s [%s]" % [d.display_name, faces_text(d)])
	return "%s, %s s: %s" % [g.display_name, _num(g.cooldown_seconds), "; ".join(parts)]


## Average Force per landed face (a Blank rerolls until it lands one), and the
## chance of a Blank and of a bright face.
static func die_odds(d: DiceData) -> Dictionary:
	var n: float = maxf(d.face_count(), 1)
	var force: int = 0
	var landed: int = 0
	var blank: int = 0
	var bright: int = 0
	for spec: Dictionary in d.faces:
		var f: Face = Face.from_spec(spec)
		if f.is_blank():
			blank += 1
			continue
		landed += 1
		force += f.force()
		if f.is_bright():
			bright += 1
	return {"force": float(force) / maxf(landed, 1), "blank": blank / n, "bright": bright / n}


## Exact figures for one roll of a group, by enumerating every outcome:
## expected Force landed, the chance a Blank waits, Doubles and Jackpot
## (dice rules 4.5: two or three identical bright faces).
func group_odds(g: DiceGroupData) -> Dictionary:
	var count_min: int = rules.bright_count_min if rules != null else Face.BRIGHT_COUNT_MIN
	var dice_list: Array[DiceData] = []
	for d: DiceData in g.dice:
		if d != null and d.face_count() > 0:
			dice_list.append(d)
	var result: Dictionary = {"force": 0.0, "blank": 0.0, "doubles": 0.0, "jackpot": 0.0}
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
		var force: int = 0
		var has_blank: bool = false
		var counts: Dictionary = {}
		for i: int in dice_list.size():
			var f: Face = Face.from_spec(dice_list[i].faces[idx[i]])
			if f.is_blank():
				has_blank = true
				continue
			force += f.force()
			var key: String = f.match_key(count_min)
			if key != "":
				counts[key] = int(counts.get(key, 0)) + 1
		var best: int = 0
		for t: String in counts:
			best = maxi(best, int(counts[t]))
		result["force"] = float(result["force"]) + force
		if has_blank:
			result["blank"] = float(result["blank"]) + 1.0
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
			if fx.reward_faces > 0:
				t += ", gain %d `force x2` face%s if it hits a monster" % [fx.reward_faces, "" if fx.reward_faces == 1 else "s"]
		EffectData.Kind.ADJACENT_MONSTERS_STATUS: t = "Apply %s to monsters next to the target" % st
		EffectData.Kind.TERRAIN: t = "Lay %s for %d Bells, radius %d" % [st, fx.amount, fx.radius]
		EffectData.Kind.HASTEN: t = "Cut the %s cooldown by %s s" % [fx.group, _num(fx.amount / 10.0)]
		EffectData.Kind.FLIP_FACE:
			t = "Flip %d face%s" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.SET_FACE: t = "Set %d face%s to another face of its die" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.GIFT_FACE: t = "Give %d face%s to the target" % [fx.amount, "" if fx.amount == 1 else "s"]
		EffectData.Kind.ADD_DIE: t = "Add %s to the next %s roll" % [fx.die.display_name if fx.die != null else "a die", fx.group]
		EffectData.Kind.LOAD_DIE: t = "Load the next %s roll" % fx.group
		EffectData.Kind.REROLL_BLANKS: t = "Reroll every Blank waiting on %s now" % fx.group
		EffectData.Kind.STEP_TO_TARGET: t = "Step up to %d hexes next to the target" % fx.amount
		EffectData.Kind.HERO_WARD_AREA: t = "Every hero within %d%s gains %d Ward" % [fx.radius, " standing in a monster telegraph" if fx.in_telegraph_only else "", fx.amount]
		EffectData.Kind.ROLL_WHEELS: t = "Roll %s %d hex%s; what it strikes takes %d%s" % ["every wheel within %d" % fx.radius if fx.radius > 0 else "the wheel", fx.amount, "" if fx.amount == 1 else "es", fx.value, " + %d per hex" % fx.per_hex_damage if fx.per_hex_damage > 0 else ""]
		EffectData.Kind.LAMBS_NIBBLE: t = "Your lambs beside the target nibble it now"
		EffectData.Kind.DESTROY_SUMMON: t = "Destroy the summon"
		EffectData.Kind.TEND_SUMMONS: t = "Your summons within %d heal %d and gain %d Bell%s" % [fx.radius, fx.amount, fx.value, "" if fx.value == 1 else "s"]
		EffectData.Kind.RECALL_SUMMONS: t = "Your summons within %d come back beside you" % fx.amount
		EffectData.Kind.GAIN_HP: t = "+%d max HP" % fx.amount
		EffectData.Kind.COLLECT: t = "The nearest monster within %d of the target takes %d damage" % [fx.radius, fx.amount]
		EffectData.Kind.ADD_FORCE_FACE: t = "Add %d `force x%d` face%s" % [fx.amount, fx.value, "" if fx.amount == 1 else "s"]
		EffectData.Kind.COLLATERAL: t = "Hold %d face%s until the next Bell; %s back 1 symbol bigger" % [fx.amount, "" if fx.amount == 1 else "s", "it comes" if fx.amount == 1 else "they come"]
		EffectData.Kind.WARD_TO_COVERED: t = "Every hero its aimed intent covers gains %d Ward" % fx.amount
		EffectData.Kind.GAUGE_SPEND_HEAL: t = "Lose up to %d gauge, heal %d per point" % [fx.amount, fx.value]
		_: t = String(EffectData.Kind.find_key(fx.kind)).capitalize()
	if fx.on_self:
		t += " (on yourself)"
	if fx.monsters_only:
		t += " (monsters only)"
	return t


## A drawback keyword with its rule and when it costs nothing (core rules 5.8).
static func drawback_text(d: DrawbackData) -> String:
	match d.kind:
		DrawbackData.Kind.ENRAGE:
			return "Enrage. If the target is alive at the next Bell, its next intent deals +%d. Free when it dies or its intent is answered first." % d.amount
		DrawbackData.Kind.RECOIL:
			return "Recoil %d. After the card resolves you take %d damage; Ward and Rind absorb it. Free when Ward you would lose at the Bell covers it." % [d.amount, d.amount]
		DrawbackData.Kind.CORRUPTION:
			return "Corruption +%d. Your Corruption gauge rises by %d. Free when the gauge has room." % [d.amount, d.amount]
		DrawbackData.Kind.BACKFIRE:
			var secs: float = d.fuse_seconds if d.fuse_seconds > 0.0 else 3.0
			return "Backfire %d. %.1f s after the play, you and every adjacent unit take %d damage, allies included." % [d.amount, secs, d.amount]
	return ""


func socket_text(s: SocketData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var head: String = String(FACE_LETTERS.get(s.kind, "?"))
	if s.required:
		head += ", needed"
	if s.min_force > 0:
		parts.append("needs %d+ Force" % s.min_force)
	if s.damage_per_force > 0:
		parts.append("+%d damage per Force" % s.damage_per_force)
	if s.bonus_range > 0:
		parts.append("+%d range" % s.bonus_range)
	if s.bonus_shared_damage > 0:
		parts.append("+%d damage to each shared hit" % s.bonus_shared_damage)
	if s.spare_allies:
		parts.append("spares allies")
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
		if s.damage_per_force > 0:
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
	var t: String
	if i.support:
		t = "%s, support, no hexes" % speed
		if i.interruptible:
			t += ", interruptible"
		if i.shift_bell != 0.0:
			t += ", shifts note %d by %s s%s" % [i.target_note, _num(i.shift_bell), " away from on time" if i.shift_away else ""]
		if i.empower_intent > 0:
			t += ", empowers a live intent ×%d" % i.empower_intent
		return t
	if i.pair_line:
		t = "%s, tape between the pair, %d damage" % [speed, i.damage]
	elif i.offsets.is_empty() and i.projectile_range <= 0 and i.charge_range <= 0:
		return "Quiet"
	else:
		t = "%s, %s, %d hex%s, %d damage" % [speed, anchor, i.offsets.size(), "" if i.offsets.size() == 1 else "es", i.damage]
	if i.push > 0:
		t += ", push %d" % i.push
	if i.push_turn != 0:
		t += ", push %d sideways" % absi(i.push if i.push > 0 else i.push_turn)
	if i.anchor == IntentData.Anchor.MARKED and i.marked_range > 0:
		t += ", placed within %d" % i.marked_range
	if i.centre_on_hero:
		t += ", centred on a hero"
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
	if i.projectile_range > 0:
		t += ", shot range %d" % i.projectile_range
		if i.reversible:
			t += ", a hero can turn it"
		if i.return_damage > 0:
			t += ", %d if returned" % i.return_damage
		if i.from_edge:
			t += ", from the arena edge"
	if i.charge_range > 0:
		t += ", charge %d" % i.charge_range
	if i.wall_to_wall:
		t += ", wall to wall"
	if i.grant_guard != null:
		t += ", plates a neighbour with %s" % i.grant_guard.display_name
	if i.lay_terrain != &"":
		t += ", lays %s for %d Bells" % [i.lay_terrain, i.lay_terrain_bells]
	if i.spawn_enemy != null:
		t += ", surfaces %s, %d if the hex is taken" % [i.spawn_enemy.display_name, i.spawn_damage]
	if i.status != &"":
		t += ", applies %s" % status_name(i.status)
	if i.hits_all_sides:
		t += ", hits every side"
	return t


func answer_text(en: EnemyData) -> String:
	var verbs: PackedStringArray = PackedStringArray()
	var aimed: bool = false
	for i: IntentData in en.listed_intents():
		if i == null:
			continue
		if i.anchor == IntentData.Anchor.AIMED and not i.support:
			aimed = true
		if i.reversible:
			_add_verb(verbs, "hit a rolling shot to turn it")
		if i.interruptible:
			_add_verb(verbs, "interrupt the song with a hit, a push or a Lull")
		if i.spawn_enemy != null:
			_add_verb(verbs, "stand on a mark to stop the spawn")
		if i.charge_range > 0:
			_add_verb(verbs, "turn the charge")
		if i.pair_line:
			_add_verb(verbs, "push one partner off the line")
	if en.indemnity:
		_add_verb(verbs, "break a tape by killing or pushing a bound add")
	if en.prefers_buildings:
		_add_verb(verbs, "stop it reaching the building")
	if en.split_on_hit > 0:
		_add_verb(verbs, "finish it with small hits")
	for phase: BossPhaseData in en.phases:
		for g: GuardData in phase.guards:
			if g != null and g.kind == GuardData.Kind.MOULD:
				_add_verb(verbs, "drive a monster into the Mould")
	if aimed:
		verbs.append_array(["push it", "rotate its aim"])
	elif verbs.is_empty():
		verbs.append("step out of the sigils")
	if not en.off_board:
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
