extends GutTest

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
## The campaign save (docs/rules/dice.md 8.7): cleared Nights, the shared bag
## pool and each hero's loadout. Headless, no scene tree.

const PATH: String = "user://gut_campaign_save.json"

var _catalog: BagCatalog
var _nights: NightList


func before_each() -> void:
	_catalog = BagCatalog.scan()
	_nights = NightList.load_default()
	_clean()


func after_each() -> void:
	_clean()


func _clean() -> void:
	for p: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _fresh() -> CampaignSave:
	return CampaignSave.new(_catalog, _nights)


func _write(text: String) -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## A save with cleared Nights, a pool and two loadouts.
func _played() -> CampaignSave:
	var s: CampaignSave = _fresh()
	assert_true(s.record_clear(1, 2))
	assert_true(s.record_clear(1, 0))
	assert_true(s.record_clear(2, 3))
	assert_true(BagFixture.award(s, &"wet_pennies", 2))
	assert_true(BagFixture.award(s, &"gaffers_pocket"))
	assert_true(BagFixture.award(s, &"old_ladle"))
	assert_true(s.equip(&"stoker", &"starter"))
	assert_true(s.equip(&"stoker", &"wet_pennies"))
	assert_true(s.equip(&"kitchen_witch", &"starter"))
	assert_true(s.equip(&"kitchen_witch", &"wet_pennies"))
	assert_true(s.equip(&"kitchen_witch", &"old_ladle"))
	return s


# --- Data -----------------------------------------------------------------------

func test_every_bag_in_data_is_valid_and_legal() -> void:
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	assert_not_null(_catalog.starter(), "the starter bag exists")
	assert_eq(_catalog.bags.size(), 1, "the starter bag is the only hand-written bag")
	for id: StringName in _catalog.bags:
		var bag: BagData = _catalog.bags[id]
		assert_eq(bag.problems(), PackedStringArray(), "bag %s" % id)
		assert_eq(bag.rarity, BagData.rarity_for_score(bag.score), "%s: rarity comes from the score" % id)
		var g: DiceGroupData = bag.to_group()
		assert_true(BagPrice.legal(rules, g.dice, g.attunements), "%s fits the bag budget" % id)
		assert_almost_eq(g.reload_seconds(rules), bag.cooldown_seconds, 0.0001, "%s reloads on its own cooldown" % id)
	assert_eq(_catalog.starter().dice.size(), 2)
	assert_almost_eq(_catalog.starter().cooldown_seconds, 3.7, 0.0001)


func test_the_night_list_matches_the_docs() -> void:
	assert_eq(_nights.count(), 5)
	assert_eq(_nights.entry(1).display_name, "The Tallow Reach")
	assert_eq(_nights.entry(3).display_name, "The Chancery Cut")
	assert_eq(_nights.entry(5).display_name, "The Constant")
	assert_true(_nights.entry(1).has_content(), "Night 1 has its NightData")
	assert_null(_nights.entry(6))


# --- Save and load --------------------------------------------------------------

func test_save_round_trip_is_identical() -> void:
	var s: CampaignSave = _played()
	assert_eq(s.save_to(PATH), OK)
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "no temp file is left behind")
	var back: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
	assert_eq(back.status, CampaignSave.Status.LOADED)
	assert_true(s.same_as(back))
	assert_eq(back.times_cleared(1), 2)
	assert_eq(back.times_cleared(2), 1)
	assert_eq(int(back.best_fathom[1]), 2, "the best Fathom is kept")
	assert_eq(back.owned(&"wet_pennies"), 2)
	assert_eq(back.loadout(&"stoker"), [&"starter", &"wet_pennies"] as Array[StringName])
	assert_eq(back.loadout(&"kitchen_witch"), [&"starter", &"wet_pennies", &"old_ladle"] as Array[StringName])
	assert_eq(back.to_dict(), s.to_dict())
	assert_eq(back.save_to(PATH), OK)
	assert_eq(CampaignSave.load_or_new(PATH, _catalog, _nights).to_dict(), s.to_dict(), "a second round trip changes nothing")


func test_a_missing_save_starts_a_fresh_campaign() -> void:
	var s: CampaignSave = CampaignSave.load_or_new("user://gut_no_such_campaign.json", _catalog, _nights)
	assert_eq(s.status, CampaignSave.Status.NEW)
	assert_eq(s.unlocked_count(), 1)
	assert_eq(s.pool_size(), 0)
	assert_true(s.loadouts.is_empty())


func test_a_corrupt_save_starts_a_fresh_campaign_without_crashing() -> void:
	var bad: Array[String] = [
		"",
		"not json at all {{{",
		"[1, 2, 3]",
		"42",
		"null",
		'{"format_version": 1, "clears": {"1": 1}',
		'{"clears": {"1": 1}}',
		'{"format_version": "one"}',
		'{"format_version": 99, "clears": {"1": 1}}',
		'{"format_version": 0}',
	]
	for text: String in bad:
		_write(text)
		var s: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
		assert_eq(s.status, CampaignSave.Status.RECOVERED, "unreadable: %s" % text)
		assert_eq(s.unlocked_count(), 1, "fresh: %s" % text)
		assert_eq(s.pool_size(), 0)
		assert_true(s.loadouts.is_empty())


func test_wrong_types_inside_a_good_save_are_ignored() -> void:
	_write(JSON.stringify({
		"format_version": 1,
		"clears": {"1": 1, "x": 3, "2": "two", "9": 4},
		"best_fathom": [],
		"bags": {"wet_pennies": BagFixture.bag(&"wet_pennies").to_dict(), "garbled": {"id": "garbled", "dice": "no"}},
		"pool": {"wet_pennies": 1, "no_such_bag": 5, "starter": 3, "old_ladle": -2, "gaffers_pocket": "many"},
		"loadouts": {"stoker": "starter", "kitchen_witch": ["starter", 7, null, "no_such_bag", "wet_pennies"], "": ["starter"]},
	}))
	var s: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
	assert_eq(s.status, CampaignSave.Status.LOADED)
	assert_eq(s.clears.keys(), [1] as Array, "only Night 1 is a real, well-formed clear")
	assert_eq(s.pool.keys(), [&"wet_pennies"] as Array, "unknown bags, the starter bag and bad counts are dropped")
	assert_false(s.loadouts.has(&"stoker"))
	assert_false(s.loadouts.has(&""))
	assert_eq(s.loadout(&"kitchen_witch"), [&"starter", &"wet_pennies"] as Array[StringName])


func test_a_hand_edited_save_cannot_hold_more_than_the_pool() -> void:
	_write(JSON.stringify({
		"format_version": 1,
		"bags": {"wet_pennies": BagFixture.bag(&"wet_pennies").to_dict()},
		"pool": {"wet_pennies": 1},
		"loadouts": {
			"stoker": ["wet_pennies", "starter", "starter", "starter", "starter"],
			"lamplighter": ["wet_pennies", "starter"],
		},
	}))
	var s: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
	assert_eq(s.loadout(&"stoker").size(), 4, "cut to 4 bags")
	assert_eq(s.equipped(&"wet_pennies"), 1, "one copy in the pool is one copy equipped")
	assert_eq(s.loadout(&"lamplighter"), [&"starter"] as Array[StringName], "the second hero loses the bag the first holds")


# --- Loadouts -------------------------------------------------------------------

func test_a_loadout_holds_at_most_four_bags_on_q_w_e_r() -> void:
	var s: CampaignSave = _fresh()
	assert_eq(CampaignSave.BAG_KEYS, ["Q", "W", "E", "R"] as Array[String])
	for i: int in 4:
		assert_true(s.equip(&"stoker", &"starter"), "bag %d" % (i + 1))
	assert_false(s.equip(&"stoker", &"starter"), "a fifth bag is refused")
	assert_eq(s.equip_problem(&"stoker", &"starter"), "All 4 slots are full.")
	assert_eq(s.loadout(&"stoker").size(), 4)
	assert_false(s.equip(&"stoker", &"starter", 4), "there is no fifth slot")
	assert_eq(s.equip_problem(&"stoker", &"starter", -2), "No such slot.")


func test_the_same_bag_cannot_be_equipped_beyond_its_pool_count() -> void:
	var s: CampaignSave = _fresh()
	assert_false(s.equip(&"stoker", &"wet_pennies"), "an empty pool has no copy to take")
	BagFixture.award(s, &"wet_pennies", 2)
	assert_true(s.equip(&"stoker", &"wet_pennies"))
	assert_true(s.equip(&"kitchen_witch", &"wet_pennies"))
	assert_eq(s.free_copies(&"wet_pennies"), 0)
	assert_false(s.equip(&"stoker", &"wet_pennies"), "a third copy does not exist")
	assert_false(s.equip(&"lamplighter", &"wet_pennies"))
	assert_eq(s.equip_problem(&"lamplighter", &"wet_pennies"), "No copy of that bag is left in the pool.")
	assert_eq(s.equipped(&"wet_pennies"), 2)
	assert_eq(s.taken_by(&"wet_pennies"), &"kitchen_witch")
	assert_true(s.unequip(&"stoker", 0), "putting a bag back frees its copy")
	assert_true(s.equip(&"lamplighter", &"wet_pennies"))


func test_the_starter_bag_never_runs_out() -> void:
	var s: CampaignSave = _fresh()
	for hero: StringName in [&"stoker", &"kitchen_witch", &"lamplighter", &"bellringer", &"lockkeeper", &"affineur"]:
		assert_true(s.equip(hero, &"starter"), String(hero))
	assert_false(BagFixture.award(s, &"starter"), "the starter bag is not in the pool")
	assert_eq(s.pool_size(), 0)


func test_equip_replaces_a_slot_and_unequip_closes_the_gap() -> void:
	var s: CampaignSave = _fresh()
	BagFixture.award(s, &"wet_pennies")
	BagFixture.award(s, &"old_ladle")
	s.equip(&"stoker", &"starter")
	s.equip(&"stoker", &"wet_pennies")
	s.equip(&"stoker", &"starter")
	assert_true(s.equip(&"stoker", &"old_ladle", 1), "slot W is replaced")
	assert_eq(s.loadout(&"stoker"), [&"starter", &"old_ladle", &"starter"] as Array[StringName])
	assert_eq(s.free_copies(&"wet_pennies"), 1, "the replaced bag is back in the pool")
	assert_true(s.unequip(&"stoker", 0))
	assert_eq(s.loadout(&"stoker"), [&"old_ladle", &"starter"] as Array[StringName], "belt order has no gaps")
	assert_false(s.unequip(&"stoker", 5))
	assert_false(s.equip(&"stoker", &"no_such_bag"))
	assert_false(s.equip(&"", &"starter"))


func test_a_loadout_becomes_the_heros_bags_in_belt_order() -> void:
	var s: CampaignSave = _fresh()
	BagFixture.award(s, &"old_ladle")
	s.equip(&"stoker", &"old_ladle")
	s.equip(&"stoker", &"starter")
	var stoker: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var kit: ClassData = s.kit_for(stoker)
	assert_eq(kit.satchel_dice.id, &"old_ladle", "bag 1 on Q is the Satchel")
	assert_eq(kit.extra_bags.size(), 1)
	assert_eq(kit.extra_bags[0].id, &"starter")
	assert_eq(kit.bag_ids().size(), 2)
	assert_not_null(stoker.satchel_dice, "the class resource itself is untouched")
	assert_ne(stoker.satchel_dice.id, &"old_ladle")
	var deck: RunDeck = RunDeck.from_class(stoker, load("res://data/rules/core_rules.tres") as RulesData)
	assert_true(deck.apply_loadout(s.bags_for(&"stoker")))
	assert_eq(deck.bag_list().size(), 2)
	assert_eq(deck.validate(), PackedStringArray())
	assert_false(deck.apply_loadout([] as Array[BagData]), "an empty loadout is refused")
	var empty: CampaignSave = _fresh()
	assert_eq(empty.bags_for(&"stoker"), [_catalog.starter()] as Array[BagData], "a hero with no bags carries the starter bag")


func test_bag_cooldowns_and_slowdown_reach_the_fight() -> void:
	var s: CampaignSave = _fresh()
	BagFixture.award(s, &"old_ladle")
	s.equip(&"stoker", &"starter")
	s.equip(&"stoker", &"old_ladle")
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = load("res://data/rules/core_rules.tres") as RulesData
	setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
	setup.rng_seed = 5
	setup.add_hero(s.kit_for(load("res://data/classes/stoker.tres") as ClassData))
	var battle: Battle = Battle.new(setup)
	var hero: Unit = battle.heroes()[0]
	assert_eq(hero.hero.bag_count(), 2)
	assert_eq(setup.rules.card_cooldown_percent(hero.hero.bag_count(), 100), 110, "the second bag slows cards by 10%")


# --- Nights ---------------------------------------------------------------------

func test_night_one_is_open_and_each_clear_opens_the_next() -> void:
	var s: CampaignSave = _fresh()
	assert_true(s.is_unlocked(1))
	for n: int in range(2, 6):
		assert_false(s.is_unlocked(n), "Night %d starts locked" % n)
	assert_eq(s.unlocked_count(), 1)
	assert_false(s.record_clear(2), "a locked Night cannot be cleared")
	assert_false(s.is_cleared(2))
	assert_true(s.record_clear(1))
	assert_true(s.is_cleared(1))
	assert_true(s.is_unlocked(2))
	assert_false(s.is_unlocked(3), "only the next Night opens")
	assert_eq(s.unlocked_count(), 2)
	assert_true(s.record_clear(2))
	assert_true(s.is_unlocked(3))
	assert_false(s.is_unlocked(6), "there is no Night 6")
	assert_false(s.is_unlocked(0))


func test_a_replay_never_loses_progress() -> void:
	var s: CampaignSave = _fresh()
	s.record_clear(1, 3)
	s.record_clear(2)
	s.record_clear(1, 1)
	assert_eq(s.times_cleared(1), 2)
	assert_eq(int(s.best_fathom[1]), 3, "a lower Fathom does not lower the best")
	assert_true(s.is_unlocked(3), "Night 3 stays open")
	assert_true(s.is_cleared(2))


func test_a_save_that_clears_a_night_out_of_order_still_loads_valid() -> void:
	_write(JSON.stringify({"format_version": 1, "clears": {"3": 1}}))
	var s: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
	assert_true(s.is_cleared(3))
	assert_false(s.is_unlocked(3), "Night 3 stays locked while Night 2 is not cleared")


# --- Awards ---------------------------------------------------------------------

func test_a_clear_awards_one_generated_bag_per_hero() -> void:
	var cfg: BagGenData = BagGenData.load_default()
	for party: int in [1, 3, 6]:
		var bags: Array[BagData] = BagAwards.for_night(cfg, 1, party, 0, SimRng.new(11))
		assert_eq(bags.size(), party)
		var s: CampaignSave = _fresh()
		var ids: Array[StringName] = BagAwards.put_in_pool(s, bags)
		assert_eq(ids.size(), party)
		for id: StringName in ids:
			assert_true(s.has_bag(id))
			assert_ne(id, BagData.STARTER_ID)
			assert_gt(s.owned(id), 0)
	assert_true(BagAwards.for_night(cfg, 0, 2, 0, SimRng.new(1)).is_empty())


func test_a_higher_fathom_raises_the_bag_odds() -> void:
	var cfg: BagGenData = BagGenData.load_default()
	var low: int = 0
	var high: int = 0
	for b: BagData in BagAwards.for_night(cfg, 1, 400, 0, SimRng.new(5)):
		low += BagData.RARITIES.find(b.rarity)
	for b: BagData in BagAwards.for_night(cfg, 1, 400, 8, SimRng.new(5)):
		high += BagData.RARITIES.find(b.rarity)
	assert_gt(high, low, "Fathom 8 drops rarer bags than Fathom 0")


func test_generated_bags_survive_a_save_and_load() -> void:
	var s: CampaignSave = _fresh()
	s.record_clear(1)
	var ids: Array[StringName] = BagAwards.put_in_pool(s, BagAwards.for_night(BagGenData.load_default(), 1, 4, 0, SimRng.new(8)))
	s.equip(&"stoker", ids[0])
	assert_eq(s.save_to(PATH), OK)
	var back: CampaignSave = CampaignSave.load_or_new(PATH, _catalog, _nights)
	assert_eq(back.to_dict(), s.to_dict(), "pool, loadouts and the bags themselves come back")
	assert_eq(back.bag(ids[0]).problems(), PackedStringArray())
	assert_eq(back.bag(ids[0]).dice[0].symbol_faces, s.bag(ids[0]).dice[0].symbol_faces)
