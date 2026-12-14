extends GutTest
## Campaign save format 2 (docs/campaign-save.md): progress, seed, difficulty and
## player seats survive a save and a load, a format 1 file still loads, and a
## seat outlives its player.

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
const PATH: String = "user://gut_campaign_resume.json"


func after_each() -> void:
	for p: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _party() -> CampaignSave:
	var s: CampaignSave = CampaignSave.new()
	s.record_clear(1, 2)
	BagFixture.award(s, &"old_ladle", 2)
	BagFixture.award(s, &"wet_pennies", 1)
	s.rng_seed = 424242
	s.set_position(2, 1, 3)
	s.set_difficulty(3, [&"fog"] as Array[StringName], [&"easy_rite"] as Array[StringName])
	s.claim_slot("host", "Ada")
	s.set_slot_class("host", &"stoker")
	s.equip(&"stoker", &"old_ladle")
	s.claim_slot("k-bo", "Bo")
	s.set_slot_class("k-bo", &"lamplighter")
	s.equip(&"lamplighter", &"wet_pennies")
	return s


func test_round_trip_keeps_everything_and_resumes_at_the_between_fight_node() -> void:
	var s: CampaignSave = _party()
	assert_eq(s.save_to(PATH), OK)
	var back: CampaignSave = CampaignSave.load_or_new(PATH)
	assert_eq(back.status, CampaignSave.Status.LOADED)
	assert_true(back.same_as(s), "the loaded campaign has the same dictionary")
	assert_eq(back.night_index, 1)
	assert_eq(back.night_number(), 2)
	assert_eq(back.node_index, 1)
	assert_eq(back.fights_cleared, 3)
	assert_eq(back.rng_seed, 424242)
	assert_eq(back.fathom, 3)
	assert_eq(Array(back.omens), ["fog"])
	assert_eq(Array(back.easings), ["easy_rite"])
	assert_true(back.is_cleared(1))
	assert_eq(back.best_fathom[1], 2)
	assert_eq(back.owned(&"old_ladle"), 2, "the shared pool")
	assert_eq(back.slots.size(), 2)
	assert_eq(back.slot_for_key("k-bo").class_id, &"lamplighter")
	assert_eq(back.loadout(&"lamplighter"), [&"starter", &"wet_pennies"] as Array[StringName], "each seat's loadout")
	assert_eq(back.fight_seed(), s.fight_seed(), "the next fight rolls the same seed")
	for slot: CampaignSave.PlayerSlot in back.slots:
		assert_false(slot.present, "nobody is connected after a load")


func test_resume_puts_the_run_on_the_map_at_the_saved_node() -> void:
	var nights: NightList = NightList.load_default()
	var entry: NightList.Entry = null
	for e: NightList.Entry in nights.nights:
		if e.has_content():
			entry = e
			break
	assert_not_null(entry, "a Night has content")
	var run: CampaignRun = CampaignRun.start(NightContent.load_night(entry.resource_path), SimRng.new(1))
	run.resume_at(1, 1)
	assert_eq(run.phase, CampaignRun.Phase.MAP)
	assert_eq(run.node_index, 1)
	assert_eq(run.fights_cleared, 1)
	assert_not_null(run.current_node())


func test_a_fight_seed_follows_progress_and_the_campaign_seed() -> void:
	var s: CampaignSave = CampaignSave.new()
	s.rng_seed = 7
	var first: int = s.fight_seed()
	assert_eq(s.fight_seed(), first, "stable")
	s.fight_cleared()
	assert_ne(s.fight_seed(), first, "the next fight has another seed")
	var t: CampaignSave = CampaignSave.new()
	t.rng_seed = 8
	assert_ne(t.fight_seed(), first)


func test_a_format_1_file_still_loads_with_default_progress() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"format_version": 1, "clears": {"1": 1}, "pool": {}, "loadouts": {}}))
	f.close()
	var s: CampaignSave = CampaignSave.load_or_new(PATH)
	assert_eq(s.status, CampaignSave.Status.LOADED)
	assert_true(s.is_cleared(1))
	assert_eq(s.night_index, 0)
	assert_eq(s.rng_seed, 0)
	assert_eq(s.slots.size(), 0)
	assert_eq(s.to_dict()["format_version"], CampaignSave.FORMAT_VERSION, "it is written back as the current format")


func test_a_newer_or_broken_file_starts_fresh() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"format_version": CampaignSave.FORMAT_VERSION + 1, "clears": {"1": 1}}))
	f.close()
	assert_eq(CampaignSave.load_or_new(PATH).status, CampaignSave.Status.RECOVERED)


func test_bad_values_in_progress_and_slots_are_made_valid() -> void:
	var s: CampaignSave = CampaignSave.from_dict({
		"format_version": 2,
		"progress": {"night_index": 999, "node_index": -4, "fights_cleared": "x", "rng_seed": -1},
		"difficulty": {"fathom": 99, "omens": [1, "fog"]},
		"slots": [{"key": "a", "class_id": "stoker"}, {"key": "a"}, {"key": "b", "class_id": "stoker"}, 5, {"key": ""}],
	})
	assert_not_null(s)
	assert_eq(s.night_index, s.nights.count() - 1)
	assert_eq(s.node_index, 0)
	assert_eq(s.fights_cleared, 0)
	assert_eq(s.rng_seed, 0)
	assert_eq(s.fathom, 8)
	assert_eq(Array(s.omens), ["fog"])
	assert_eq(s.slots.size(), 2, "a repeated key and a non-seat are dropped")
	assert_eq(s.slot_for_key("b").class_id, &"", "a class held by another seat is dropped from the later one")


func test_a_seat_keeps_its_class_and_loadout_when_the_player_leaves() -> void:
	var s: CampaignSave = _party()
	s.leave_slot("k-bo")
	var seat: CampaignSave.PlayerSlot = s.slot_for_key("k-bo")
	assert_false(seat.present)
	assert_eq(seat.class_id, &"lamplighter")
	assert_eq(s.loadout(&"lamplighter"), [&"starter", &"wet_pennies"] as Array[StringName])
	assert_false(s.set_slot_class("k-new", &"lamplighter"), "no seat, no class")
	s.claim_slot("k-new", "Cy")
	assert_false(s.set_slot_class("k-new", &"lamplighter"), "a class held by a seat that left is not taken by someone else")
	assert_true(s.set_slot_class("k-new", &"kitchen_witch"))
	var back: CampaignSave.PlayerSlot = s.claim_slot("k-bo", "Bo")
	assert_true(back.present)
	assert_eq(back.class_id, &"lamplighter", "the return restores the class")
	assert_eq(s.loadout(&"lamplighter"), [&"starter", &"wet_pennies"] as Array[StringName], "and the loadout")


func test_a_seat_with_no_class_is_dropped_on_leave_and_seats_are_capped() -> void:
	var s: CampaignSave = CampaignSave.new()
	s.claim_slot("a", "A")
	s.leave_slot("a")
	assert_eq(s.slots.size(), 0)
	for i: int in CampaignSave.PLAYER_SLOTS:
		assert_not_null(s.claim_slot("k%d" % i, "P"))
	assert_null(s.claim_slot("one-too-many", "P"))


func test_a_night_clear_moves_to_the_next_night_in_the_sequence() -> void:
	var s: CampaignSave = CampaignSave.new()
	s.set_position(1, 2, 2)
	s.finish_night(1, true, 1)
	assert_eq(s.night_number(), 2)
	assert_eq(s.node_index, 0)
	assert_eq(s.fights_cleared, 0)
	assert_true(s.is_cleared(1))
	s.set_position(2, 1, 1)
	s.finish_night(2, false)
	assert_eq(s.night_number(), 2, "a lost Night is replayed")
	assert_false(s.is_cleared(2))
