extends GutTest
## Codex criterion 3: locked entries render as silhouettes with the name
## hidden; Known entries render in full.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")


func after_all() -> void:
	Fixture.clean()


func test_states_follow_unlock_rules() -> void:
	var unlocks: UnlockState = UnlockState.new()
	var index: CodexIndex = CodexIndex.build(unlocks)
	assert_eq(index.state_of("class/stoker"), UnlockState.State.KNOWN, "starter class")
	assert_eq(index.state_of("card/coal_hook"), UnlockState.State.KNOWN, "starter deck card")
	assert_eq(index.state_of("class/kitchen_witch"), UnlockState.State.KNOWN, "second starter class")
	assert_eq(index.state_of("class/affineur"), UnlockState.State.KNOWN, "six classes are open from the start")
	assert_eq(index.state_of("class/scrap_shepherd"), UnlockState.State.LOCKED, "a class a Night opens stays locked")
	assert_eq(index.title_of("class/scrap_shepherd"), "???")
	assert_eq(Array(index.starters.starter_classes), [&"stoker", &"kitchen_witch", &"lockkeeper", &"affineur", &"lamplighter", &"bellringer"], "starters come from data")
	assert_eq(index.state_of("element/brine"), UnlockState.State.KNOWN, "elements always Known")
	assert_eq(index.state_of("enemy/lamprey"), UnlockState.State.LOCKED)
	assert_eq(index.title_of("enemy/lamprey"), "???")
	unlocks.record_sighting("enemy/lamprey")
	assert_eq(index.state_of("enemy/lamprey"), UnlockState.State.SEEN)
	unlocks.record_sighting("enemy/lamprey")
	unlocks.record_sighting("enemy/lamprey")
	assert_eq(index.state_of("enemy/lamprey"), UnlockState.State.KNOWN)
	assert_eq(index.title_of("enemy/lamprey"), "Lamprey")
	assert_true(unlocks.is_new("enemy/lamprey"))
	unlocks.mark_opened("enemy/lamprey")
	assert_false(unlocks.is_new("enemy/lamprey"))


func test_locked_search_does_not_leak_names() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	assert_eq(index.search("lamprey").size(), 0)


func test_unlock_state_saves_and_loads() -> void:
	var u: UnlockState = UnlockState.new()
	u.unlock("card/heavy_swing")
	u.record_sighting("enemy/brinebloat")
	u.best_wave = 7
	assert_eq(u.save_to(Fixture.UNLOCKS_PATH), OK)
	var back: UnlockState = UnlockState.load_or_new(Fixture.UNLOCKS_PATH)
	assert_true(back.campaign_unlocks.has("card/heavy_swing"))
	assert_eq(back.sightings_of("enemy/brinebloat"), 1)
	assert_eq(back.best_wave, 7)


func _codex_with(unlocks_setup: Callable) -> Node:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	unlocks_setup.call(app.unlocks)
	return app.push(&"codex", {"key": "enemy/lamprey"})


func _list_index(screen: Node, key: String) -> int:
	var list: ItemList = screen.get(&"list")
	for i: int in list.item_count:
		if str(list.get_item_metadata(i)) == key:
			return i
	return -1


func test_locked_entry_renders_as_silhouette() -> void:
	var screen: Node = _codex_with(func(_u: UnlockState) -> void: pass)
	var title: Label = screen.get(&"entry_title")
	var icon: TextureRect = screen.get(&"entry_icon")
	assert_eq(title.text, "???")
	assert_eq(icon.modulate, UiKit.SILHOUETTE)
	assert_not_null(icon.texture, "silhouette still shows the shape")
	assert_not_null(screen.find_child("UnlockHint", true, false), "unlock hint shown")
	var list: ItemList = screen.get(&"list")
	var i: int = _list_index(screen, "enemy/lamprey")
	assert_gt(i, -1)
	assert_eq(list.get_item_text(i), "???")
	assert_eq(list.get_item_icon_modulate(i), UiKit.SILHOUETTE)


func test_known_entry_renders_in_full() -> void:
	var screen: Node = _codex_with(func(u: UnlockState) -> void:
		for n: int in 3:
			u.record_sighting("enemy/lamprey"))
	var title: Label = screen.get(&"entry_title")
	var icon: TextureRect = screen.get(&"entry_icon")
	assert_eq(title.text, "Lamprey")
	assert_eq(icon.modulate, Color.WHITE)
	assert_null(screen.find_child("UnlockHint", true, false))
	var list: ItemList = screen.get(&"list")
	var i: int = _list_index(screen, "enemy/lamprey")
	assert_true(list.get_item_text(i).begins_with("Lamprey"))
	assert_eq(list.get_item_icon_modulate(i), Color.WHITE)


func test_night_2_district_locks_until_night_1_is_cleared() -> void:
	var unlocks: UnlockState = UnlockState.new()
	var index: CodexIndex = CodexIndex.build(unlocks)
	assert_eq(index.state_of("district/brewery_wharves"), UnlockState.State.LOCKED)
	assert_eq(index.get_entry("district/brewery_wharves").unlock_hint, "Clear Night 1")
	unlocks.mark_cleared(1)
	assert_eq(index.state_of("district/brewery_wharves"), UnlockState.State.KNOWN)
	assert_eq(index.title_of("arena/great_vat"), "The Great Vat")


func test_night_5_mechanics_stay_locked_on_a_fresh_profile() -> void:
	var screen: Node = _codex_with(func(_u: UnlockState) -> void: pass)
	screen.call("open_key", "page/tuning_weights")
	assert_eq((screen.get(&"entry_title") as Label).text, "???")
	assert_not_null(screen.find_child("UnlockHint", true, false))

