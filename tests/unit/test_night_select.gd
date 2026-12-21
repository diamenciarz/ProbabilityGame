extends GutTest

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
## Night select and the bag pool screen (docs/ui/menus.md): Nights listed with
## locked or unlocked state from the save, and starting one launches it.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SLOT: int = 1
const PATH: String = "user://campaign_slot_2.json"

var app: MenuApp


func before_each() -> void:
	_clean()
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_each() -> void:
	_clean()
	Fixture.clean()


func _clean() -> void:
	for p: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _press(name: String) -> void:
	var b: BaseButton = app.top().find_child(name, true, false) as BaseButton
	assert_not_null(b, "button %s on %s" % [name, app.top().name])
	if b != null:
		assert_false(b.disabled, "%s enabled" % name)
		b.pressed.emit()


func _button(name: String) -> BaseButton:
	return app.top().find_child(name, true, false) as BaseButton


func _open_slot() -> void:
	_press("PlayButton")
	_press("Campaign")
	_press("Slot%d" % (SLOT + 1))


func test_a_new_campaign_opens_only_night_one() -> void:
	_open_slot()
	assert_eq(app.top().name, "night_select")
	assert_false(_button("Night1").disabled)
	for n: int in range(2, 6):
		assert_true(_button("Night%d" % n).disabled, "Night %d is locked" % n)
		assert_string_contains(_button("Night%d" % n).text, "Locked")
	assert_string_contains(_button("Night1").text, "The Tallow Reach")
	assert_string_contains(_button("Night1").text, "Unlocked, not yet played")
	assert_false(_button("PlayNight").disabled)


func test_the_save_decides_which_nights_are_open() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	save.record_clear(2)
	assert_eq(save.save_to(PATH), OK)
	_open_slot()
	assert_string_contains(_button("Night1").text, "Cleared, replay")
	assert_string_contains(_button("Night2").text, "Cleared, replay")
	assert_false(_button("Night3").disabled, "clearing Night 2 opens Night 3")
	assert_true(_button("Night4").disabled)
	assert_true(_button("Night5").disabled)
	assert_string_contains(_button("Night4").text, "Clear Night 3 to unlock")


func test_the_slot_list_reads_the_save() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	BagFixture.award(save, &"wet_pennies", 2)
	save.save_to(PATH)
	_press("PlayButton")
	_press("Campaign")
	assert_string_contains(_button("Slot2").text, "2 of 5 Nights unlocked")
	assert_string_contains(_button("Slot2").text, "2 bags in the pool")
	assert_string_contains(_button("Slot1").text, "New campaign")


func test_a_corrupt_slot_opens_as_a_new_campaign() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{ this is not a save")
	f.close()
	_press("PlayButton")
	_press("Campaign")
	assert_string_contains(_button("Slot2").text, "New campaign")
	_press("Slot2")
	assert_eq(app.top().name, "night_select")
	assert_false(_button("Night1").disabled)
	assert_true(_button("Night2").disabled)


func test_a_locked_night_cannot_be_started_and_an_open_one_launches() -> void:
	_open_slot()
	var screen: MenuScreen = app.top()
	screen.call(&"_select", 3)
	assert_true(_button("PlayNight").disabled, "a locked Night cannot be played")
	screen.call(&"_start")
	assert_eq(app.top().name, "night_select", "starting a locked Night does nothing")
	screen.call(&"_select", 1)
	_press("PlayNight")
	assert_eq(app.top().name, "lobby", "Night 1 launches through the lobby")
	assert_eq(app.session.night, 1)
	assert_not_null(app.session.campaign, "the host owns the Night's run")


func test_every_listed_night_has_content() -> void:
	var list: NightList = NightList.load_default()
	for night: int in range(1, 6):
		var entry: NightList.Entry = list.entry(night)
		assert_not_null(entry, "night %d" % night)
		assert_true(entry.has_content(), "night %d has a resource" % night)
	var save: CampaignSave = CampaignSave.new()
	for night: int in range(1, 5):
		save.record_clear(night)
	assert_true(save.is_unlocked(5))
	save.save_to(PATH)
	_open_slot()
	app.top().call(&"_select", 5)
	_press("PlayNight")
	assert_eq(app.session.night, 5)
	assert_eq(app.top().name, "lobby", "Night 5 launches through the lobby")
	assert_not_null(app.session.campaign, "the host owns the Night's run")


func test_the_pool_screen_equips_up_to_four_bags_and_saves_on_ready() -> void:
	var save: CampaignSave = CampaignSave.new()
	save.record_clear(1)
	for id: StringName in [&"wet_pennies", &"old_ladle", &"gaffers_pocket", &"cellar_dust"]:
		BagFixture.award(save, id)
	save.save_to(PATH)
	_open_slot()
	app.session.chosen_class = load("res://data/classes/stoker.tres") as ClassData
	app.session.run_deck = RunDeck.from_class(app.session.chosen_class, app.rules)
	app.push(&"bag_pool", {"next": "deck_view"})
	var pool: MenuScreen = app.top()
	assert_eq(pool.name, "bag_pool")
	assert_eq(app.session.save.loadout(&"stoker"), [&"starter"] as Array[StringName], "the hero drops in with the starter bag")
	for id: StringName in [&"wet_pennies", &"old_ladle", &"gaffers_pocket", &"cellar_dust"]:
		var take: BaseButton = _button("Take_" + String(id))
		assert_not_null(take, String(id))
		if take != null and not take.disabled:
			take.pressed.emit()
	assert_eq(app.session.save.loadout(&"stoker").size(), 4, "the fourth slot is the last")
	assert_true(_button("Take_starter").disabled, "no fifth bag")
	assert_not_null(_button("Slot_stoker_3"), "four slots: Q, W, E and R")
	_press("Done")
	assert_eq(app.top().name, "deck_view")
	assert_eq(app.session.run_deck.bag_list().size(), 4)
	var back: CampaignSave = CampaignSave.load_or_new(PATH)
	assert_eq(back.loadout(&"stoker"), app.session.save.loadout(&"stoker"), "the loadout is saved")


func test_a_cleared_night_awards_bags_and_returns_them_to_the_pool() -> void:
	_open_slot()
	var s: MenuSession = app.session
	s.night = 1
	s.players = [{"name": "Ada", "class_id": &"stoker", "ready": true, "ping": 0, "local": true}, {"name": "Bo", "class_id": &"lamplighter", "ready": true, "ping": 0, "local": false}]
	BagFixture.award(s.save, &"wet_pennies")
	s.save.equip(&"stoker", &"wet_pennies")
	app.push(&"night_summary", {"won": true})
	assert_true(s.save.is_cleared(1))
	assert_true(s.save.is_unlocked(2))
	assert_eq(s.bags_awarded.size(), 2, "one bag per hero")
	assert_eq(s.save.pool_size(), 3, "the pool grew by the awards")
	assert_true(s.save.loadouts.is_empty(), "every bag goes back to the pool")
	var back: CampaignSave = CampaignSave.load_or_new(PATH)
	assert_true(back.same_as(s.save), "the clear is saved")
	app.pop()
	app.push(&"night_summary", {"won": false})
	assert_eq(s.save.times_cleared(1), 1, "a lost Night records nothing")
