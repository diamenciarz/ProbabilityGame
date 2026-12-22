extends GutTest
## Night 2–5 Codex coverage: every new enemy, boss, district, arena and
## mechanic is indexed from data/, resolves art, and opens cleanly.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

const NIGHT2_ENEMIES: Array[String] = [
	"drayman", "hop_bine", "head_of_froth", "head_of_froth_split", "vat_mother",
]
const NIGHT3_ENEMIES: Array[String] = [
	"witness", "repossessor", "galley_press", "auditor", "dredger", "bell_jar_abbess",
]
const NIGHT4_ENEMIES: Array[String] = [
	"slag_hauler", "riveter", "kiln_toad", "the_unrung",
]
const NIGHT5_ENEMIES: Array[String] = [
	"hush_acolyte", "leviathan_tendril", "precentor", "leviathan",
]
const BOSSES: Array[String] = ["vat_mother", "auditor", "the_unrung", "precentor"]
const DISTRICTS: Array[String] = [
	"brewery_wharves", "chancery_cut", "foundry_locks", "the_constant",
]
const ARENAS: Array[String] = [
	"loading_bay", "hop_yard", "malthouse_wharf", "great_vat",
	"counting_row", "ledger_street", "exchange_steps", "trading_floor",
	"pouring_yard", "lock_gates", "kiln_floor", "casting_pit",
	"tower_steps", "choir_loft", "ringers_gallery", "keepers_walk", "tower_square",
]
const MECHANICS: Array[String] = [
	"hold", "indemnity", "detune", "leviathan_slumber", "tuning_weights",
]
const STATUSES: Array[String] = ["slag", "blotted"]


func after_all() -> void:
	Fixture.clean()


func _index() -> CodexIndex:
	return CodexIndex.build(UnlockState.new())


func _known_index() -> CodexIndex:
	var unlocks: UnlockState = UnlockState.new()
	for n: int in [1, 2, 3, 4, 5]:
		unlocks.mark_cleared(n)
	var index: CodexIndex = CodexIndex.build(unlocks)
	for id: String in NIGHT2_ENEMIES + NIGHT3_ENEMIES + NIGHT4_ENEMIES + NIGHT5_ENEMIES:
		for _i: int in 3:
			unlocks.record_sighting("enemy/" + id)
	return index


func test_night_2_to_5_enemies_and_bosses_are_indexed_from_data() -> void:
	var index: CodexIndex = _index()
	for id: String in NIGHT2_ENEMIES + NIGHT3_ENEMIES + NIGHT4_ENEMIES + NIGHT5_ENEMIES:
		var e: CodexEntry = index.get_entry("enemy/" + id)
		assert_not_null(e, "enemy/" + id)
		if e == null:
			continue
		var en: EnemyData = e.resource as EnemyData
		assert_not_null(en, id + " keeps its EnemyData")
		assert_eq(e.title, en.display_name)
		assert_true("".join(e.rules).contains("HP %d" % en.max_hp) or en.off_board, "%s HP comes from data" % id)
		assert_false(e.rules.is_empty(), id + " has rules text")
		assert_not_null(e.icon, id + " has an icon")
		assert_eq(index.enemy_portrait(StringName(id)) != null or e.icon != null, true)
	for id: String in BOSSES:
		var e: CodexEntry = index.get_entry("enemy/" + id)
		assert_eq(e.summary.begins_with("Boss"), true, id + " is labelled Boss")
		var en: EnemyData = e.resource as EnemyData
		assert_false(en.phases.is_empty(), id + " lists phases")
		assert_false(en.listed_intents().is_empty(), id + " lists intents")
		for intent: IntentData in en.listed_intents():
			assert_ne(index.intent_text(intent), "", id + " intent text")


func test_night_2_to_5_districts_arenas_and_mechanics_are_indexed() -> void:
	var index: CodexIndex = _index()
	for id: String in DISTRICTS:
		var e: CodexEntry = index.get_entry("district/" + id)
		assert_not_null(e, "district/" + id)
		if e == null:
			continue
		assert_eq(e.category, &"lore")
		assert_false(e.rules.is_empty())
		assert_not_null(e.icon, id + " district art")
	for id: String in ARENAS:
		var e: CodexEntry = index.get_entry("arena/" + id)
		assert_not_null(e, "arena/" + id)
		if e == null:
			continue
		assert_true("".join(e.rules).contains("Objective:"), id + " names its objective")
		assert_not_null(e.icon, id + " arena art")
	for id: String in MECHANICS:
		var e: CodexEntry = index.get_entry("page/" + id)
		assert_not_null(e, "page/" + id)
		if e == null:
			continue
		assert_false(e.rules.is_empty(), id + " has player-facing rules")
		assert_not_null(e.icon, id + " has an icon")
	for id: String in STATUSES:
		assert_not_null(index.get_entry("status/" + id), "status/" + id)
	assert_true("".join(index.get_entry("page/hold").rules).contains("half"), "Hold explains the loss rule")
	assert_true("".join(index.get_entry("page/detune").rules).contains("support"), "Detune is a support intent")
	var goal: RhythmGoalData = index._rhythm_goal()
	assert_not_null(goal)
	assert_true("".join(index.get_entry("page/leviathan_slumber").rules).contains(str(goal.meter_size)))
	assert_true("".join(index.get_entry("page/leviathan_slumber").rules).contains("Choir's song"))
	var weight: TuningObjectData = index._first_weight()
	assert_not_null(weight)
	assert_true("".join(index.get_entry("page/tuning_weights").rules).contains(CodexIndex._num(absf(weight.amount))))
	var surge: CodexEntry = index.get_entry("page/leviathan_surge")
	assert_not_null(surge, "page/leviathan_surge")
	assert_not_null(index.rules)
	assert_true("".join(surge.rules).contains(str(index.rules.surge_every_bells)))
	assert_false("".join(index.get_entry("page/hold").rules).contains("Ringers"), "Hold page does not name later arenas")
	assert_false("".join(index.get_entry("page/mould").rules).contains("Unrung"), "Mould page does not name the boss")
	assert_false("".join(index.get_entry("page/leviathan_slumber").rules).contains("Precentor"), "Slumber page does not name the boss")


func test_night_2_to_5_codex_build_has_no_warnings_for_those_entries() -> void:
	var index: CodexIndex = _index()
	for w: String in index.warnings:
		for id: String in NIGHT2_ENEMIES + NIGHT3_ENEMIES + NIGHT4_ENEMIES + NIGHT5_ENEMIES:
			assert_false(w.contains("enemy/" + id), w)
		for id: String in DISTRICTS:
			assert_false(w.contains("district/" + id), w)
		for id: String in ARENAS:
			assert_false(w.contains("arena/" + id), w)
		for id: String in MECHANICS:
			assert_false(w.contains("page/" + id), w)
		assert_false(w.contains("page/leviathan_surge"), w)
		assert_false(w.contains("page/mould"), w)


func test_rules_numbers_come_from_enemy_data() -> void:
	var index: CodexIndex = _index()
	var froth: EnemyData = index.get_entry("enemy/head_of_froth").resource as EnemyData
	assert_true("".join(index.get_entry("enemy/head_of_froth").rules).contains(str(froth.split_on_hit)))
	var vat: EnemyData = index.get_entry("enemy/vat_mother").resource as EnemyData
	var keg: IntentData = vat.listed_intents()[0]
	assert_true(index.intent_text(keg).contains(str(keg.damage)))
	assert_true(index.intent_text(keg).contains("turn"))
	var auditor: EnemyData = index.get_entry("enemy/auditor").resource as EnemyData
	assert_true(auditor.indemnity)
	assert_true("".join(index.get_entry("enemy/auditor").rules).contains("Indemnity"))
	var hush: EnemyData = index.get_entry("enemy/hush_acolyte").resource as EnemyData
	var detune: IntentData = null
	for intent: IntentData in hush.listed_intents():
		if intent.support:
			detune = intent
	assert_not_null(detune)
	assert_true(index.intent_text(detune).contains("interruptible"))


func test_districts_and_mechanics_unlock_with_campaign_nights() -> void:
	var unlocks: UnlockState = UnlockState.new()
	var index: CodexIndex = CodexIndex.build(unlocks)
	assert_eq(index.state_of("district/tallow_reach"), UnlockState.State.KNOWN, "Night 1 district is open")
	assert_eq(index.state_of("district/brewery_wharves"), UnlockState.State.LOCKED)
	assert_eq(index.title_of("district/brewery_wharves"), "???")
	assert_eq(index.state_of("page/hold"), UnlockState.State.LOCKED)
	assert_eq(index.state_of("page/detune"), UnlockState.State.LOCKED)
	unlocks.mark_cleared(1)
	assert_eq(index.state_of("district/brewery_wharves"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("arena/loading_bay"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("district/chancery_cut"), UnlockState.State.LOCKED)
	unlocks.mark_cleared(2)
	assert_eq(index.state_of("page/hold"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("page/indemnity"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("district/foundry_locks"), UnlockState.State.LOCKED)
	unlocks.mark_cleared(3)
	assert_eq(index.state_of("page/mould"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("district/the_constant"), UnlockState.State.LOCKED)
	unlocks.mark_cleared(4)
	assert_eq(index.state_of("page/detune"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("page/leviathan_slumber"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("page/tuning_weights"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("arena/tower_square"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("page/leviathan_surge"), UnlockState.State.KNOWN)


func test_night_2_enemies_stay_sightings_gated_after_night_1() -> void:
	var unlocks: UnlockState = UnlockState.new()
	unlocks.mark_cleared(1)
	var index: CodexIndex = CodexIndex.build(unlocks)
	assert_eq(index.state_of("district/brewery_wharves"), UnlockState.State.KNOWN)
	assert_eq(index.state_of("enemy/drayman"), UnlockState.State.LOCKED)
	assert_eq(index.title_of("enemy/vat_mother"), "???")
	assert_eq(index.state_of("page/hold"), UnlockState.State.LOCKED)


func test_locked_night_2_search_does_not_leak_names() -> void:
	var index: CodexIndex = _index()
	assert_eq(index.search("vat-mother").size(), 0)
	assert_eq(index.search("drayman").size(), 0)
	assert_eq(index.search("indemnity").size(), 0)
	assert_eq(index.search("detune").size(), 0)
	assert_eq(index.search("precentor").size(), 0)
	assert_eq(index.title_of("district/brewery_wharves"), "???")
	for e: CodexEntry in index.search("brewery wharves"):
		assert_false(e.key.begins_with("district/") or e.key.begins_with("arena/"), e.key)


func _codex_known() -> Node:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	for n: int in [1, 2, 3, 4]:
		app.unlocks.mark_cleared(n)
	app.codex = CodexIndex.build(app.unlocks)
	for id: String in NIGHT2_ENEMIES + NIGHT3_ENEMIES + NIGHT4_ENEMIES + NIGHT5_ENEMIES:
		for _i: int in 3:
			app.unlocks.record_sighting("enemy/" + id)
	for _i: int in 3:
		app.unlocks.record_sighting("status/slag")
	return app.push(&"codex")


func test_codex_screen_opens_night_2_to_5_entries_cleanly() -> void:
	var screen: Node = _codex_known()
	var keys: PackedStringArray = PackedStringArray()
	for id: String in BOSSES:
		keys.append("enemy/" + id)
	for id: String in DISTRICTS:
		keys.append("district/" + id)
	for id: String in ARENAS:
		keys.append("arena/" + id)
	for id: String in MECHANICS:
		keys.append("page/" + id)
	keys.append("page/mould")
	keys.append("page/leviathan_surge")
	keys.append("enemy/drayman")
	keys.append("enemy/hush_acolyte")
	keys.append("status/slag")
	for key: String in keys:
		screen.call("open_key", key)
		var title: Label = screen.get(&"entry_title")
		var icon: TextureRect = screen.get(&"entry_icon")
		assert_ne(title.text, "", key + " title")
		assert_ne(title.text, "???", key + " is unlocked")
		assert_not_null(icon.texture, key + " icon")
		assert_eq(icon.modulate, Color.WHITE, key + " is not a silhouette")
		assert_null(screen.find_child("UnlockHint", true, false), key + " has no lock hint")
	screen.call("open_key", "enemy/vat_mother")
	assert_not_null(screen.find_child("IntentDiagrams", true, false), "boss intents draw diagrams")
	screen.call("open_key", "district/brewery_wharves")
	assert_not_null(screen.find_child("DistrictArt", true, false), "district art is shown")
	screen.call("select_category", &"lore")
	var search: LineEdit = screen.get(&"search_field")
	search.text = "Constant"
	screen.call("refresh_list")
	var list: ItemList = screen.get(&"list")
	assert_gt(list.item_count, 0, "search finds Night 5 lore")
	screen.call("select_category", &"enemies")
	search = screen.get(&"search_field")
	search.text = ""
	screen.call("refresh_list")
	assert_gt(list.item_count, 0)
