extends GutTest
## The Long Night draws on the campaign's bag pool and returns to it, like a
## campaign Night (docs/campaign/long-night.md 5.2, docs/rules/dice.md 8.7).

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const PATH: String = "user://campaign_slot_2.json"

var _cfg: BagGenData


func before_each() -> void:
	_cfg = BagGenData.load_default()
	_clean()


func after_each() -> void:
	_clean()
	Fixture.clean()


func _clean() -> void:
	for p: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _cleared() -> CampaignSave:
	var s: CampaignSave = CampaignSave.new()
	s.record_clear(1)
	return s


func test_the_long_night_opens_after_night_one() -> void:
	assert_false(LongNightBags.is_open(CampaignSave.new()))
	assert_true(LongNightBags.is_open(_cleared()))
	assert_ne(LongNightBags.take(CampaignSave.new(), &"stoker", &"starter"), "")


func test_a_run_draws_bags_from_the_pool_and_returns_them() -> void:
	var s: CampaignSave = _cleared()
	BagFixture.award(s, &"wet_pennies")
	BagFixture.award(s, &"old_ladle", 2)
	assert_eq(LongNightBags.take(s, &"stoker", &"wet_pennies"), "", "the Stoker draws a pool bag")
	assert_eq(LongNightBags.take(s, &"kitchen_witch", &"old_ladle"), "")
	assert_eq(LongNightBags.take(s, &"lamplighter", &"old_ladle"), "")
	assert_ne(LongNightBags.take(s, &"lamplighter", &"old_ladle"), "", "the pool has no third copy")
	assert_ne(LongNightBags.take(s, &"stoker", &"wet_pennies"), "", "nor a second Wet Pennies")
	assert_eq(s.free_copies(&"old_ladle"), 0)
	assert_eq(s.free_copies(&"wet_pennies"), 0)
	assert_eq(s.bags_for(&"stoker")[0].id, &"wet_pennies", "the fight carries the drawn bag")
	var before: int = s.pool_size()
	LongNightBags.finish_run(s)
	assert_true(s.loadouts.is_empty(), "every bag is back in the pool")
	assert_eq(s.pool_size(), before, "nothing was lost")
	assert_eq(s.free_copies(&"old_ladle"), 2)
	assert_eq(s.free_copies(&"wet_pennies"), 1)


func test_each_bell_wave_awards_one_bag_per_hero_into_the_pool() -> void:
	var s: CampaignSave = _cleared()
	assert_true(LongNightBags.is_bell_wave(5))
	assert_true(LongNightBags.is_bell_wave(20))
	assert_false(LongNightBags.is_bell_wave(4))
	assert_false(LongNightBags.is_bell_wave(0))
	assert_true(LongNightBags.award_bell_wave(_cfg, s, 4, 3, 0, SimRng.new(1)).is_empty(), "a standard wave awards nothing")
	var ids: Array[StringName] = LongNightBags.award_bell_wave(_cfg, s, 5, 3, 0, SimRng.new(1))
	assert_eq(ids.size(), 3)
	assert_eq(s.pool_size(), 3)
	for id: StringName in ids:
		assert_true(s.has_bag(id))
	# A run that cleared 12 waves had two Bell waves: 5 and 10.
	var run: CampaignSave = _cleared()
	assert_eq(LongNightBags.award_run(_cfg, run, 12, 2, 0, SimRng.new(2)).size(), 4)
	assert_eq(run.pool_size(), 4)
	assert_eq(LongNightBags.award_run(_cfg, run, 4, 2, 0, SimRng.new(2)).size(), 0)


func test_the_bell_wave_awards_are_generated_at_the_long_night_centre() -> void:
	var score_total: int = 0
	for b: BagData in BagAwards.for_long_night(_cfg, 80, 300, 0, SimRng.new(9)):
		score_total += b.score
	assert_between(float(score_total) / 300.0, 2500.0, 2800.0, "wave 80 centres near 2700")
	var low: int = 0
	for b: BagData in BagAwards.for_long_night(_cfg, 5, 300, 0, SimRng.new(9)):
		low += b.score
	assert_lt(low, score_total)
	var again: Array[BagData] = BagAwards.for_long_night(_cfg, 40, 4, 2, SimRng.new(3))
	var same: Array[BagData] = BagAwards.for_long_night(_cfg, 40, 4, 2, SimRng.new(3))
	for i: int in again.size():
		assert_eq(again[i].to_dict(), same[i].to_dict(), "the same seed, the same bags")


func test_the_endless_summary_banks_the_awards_and_returns_the_bags() -> void:
	var save: CampaignSave = _cleared()
	BagFixture.award(save, &"wet_pennies")
	save.save_to(PATH)
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	(app.top().find_child("PlayButton", true, false) as BaseButton).pressed.emit()
	(app.top().find_child("Endless", true, false) as BaseButton).pressed.emit()
	assert_eq(app.top().name, "endless")
	assert_true((app.top().find_child("OpenLobby", true, false) as BaseButton).disabled, "pick a slot first")
	assert_true((app.top().find_child("LongSlot1", true, false) as BaseButton).disabled, "an empty campaign has not cleared Night 1")
	(app.top().find_child("LongSlot2", true, false) as BaseButton).pressed.emit()
	assert_false((app.top().find_child("OpenLobby", true, false) as BaseButton).disabled)
	var s: MenuSession = app.session
	assert_eq(s.mode, MenuSession.Mode.ENDLESS)
	s.start_lobby("Ada")
	s.players = [{"name": "Ada", "class_id": &"stoker", "ready": true, "ping": 0, "local": true}, {"name": "Bo", "class_id": &"lamplighter", "ready": true, "ping": 0, "local": false}]
	s.save.equip(&"stoker", &"wet_pennies")
	s.fights_won = 11
	app.push(&"night_summary", {"won": false})
	assert_eq(s.bags_awarded.size(), 4, "Bell waves 5 and 10: one bag per hero each")
	assert_eq(s.save.pool_size(), 5)
	assert_true(s.save.loadouts.is_empty(), "the party's bags are back in the pool")
	var back: CampaignSave = CampaignSave.load_or_new(PATH)
	assert_true(back.same_as(s.save), "the pool is saved")
	assert_eq(app.unlocks.best_wave, 11)
