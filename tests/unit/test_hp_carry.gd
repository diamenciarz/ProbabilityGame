extends GutTest
## HP carries between fights of one Night: the 30% heal, Ghosts, Patch Up, and the resets.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const Slots := preload("res://ui/screens/campaign_slots_screen.gd")
const Fixture := preload("res://tests/helpers/menu_fixture.gd")
const SLOT := 8


func after_each() -> void:
	var path: String = Slots.slot_path(SLOT)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _rules() -> RulesData:
	return load("res://data/rules/core_rules.tres") as RulesData


func _class(hp: int) -> ClassData:
	return BF.hero_class([BF.strike()], [], 1, null, hp)


func _battle(starts: Array[int], class_hp: int) -> Battle:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.rules()
	s.encounter = BF.encounter(BF.arena())
	s.rng_seed = 1
	for i: int in starts.size():
		s.add_hero(_class(class_hp), i, starts[i])
	return Battle.new(s)


func _by_player(battle: Battle, player_id: int) -> Unit:
	for u: Unit in battle.heroes():
		if u.hero.player_id == player_id:
			return u
	return null


func test_rules_name_the_heal_percents() -> void:
	var rules: RulesData = _rules()
	assert_eq(rules.post_fight_heal_percent, 30)
	assert_eq(rules.patch_up_heal_percent, 40)
	assert_eq(RulesData.percent_hp(21, 30), 7, "21 * 30% rounds up")
	assert_eq(RulesData.percent_hp(20, 30), 6, "20 * 30% is exact")
	assert_eq(RulesData.percent_hp(32, 30), 10, "32 * 30% rounds up")
	assert_eq(RulesData.percent_hp(22, 40), 9, "22 * 40% rounds up")


func test_hp_carries_into_the_next_fight() -> void:
	var rules: RulesData = _rules()
	var run: NightRun = NightRun.new()
	assert_eq(run.record_hero(0, 8, 25, false, rules), 16, "8 + ceil(30% of 25)")
	assert_eq(run.record_hero(1, 3, 20, false, rules), 9, "3 + ceil(30% of 20)")
	var battle: Battle = _battle([run.starting_hp(0), run.starting_hp(1)], 20)
	assert_eq(_by_player(battle, 0).hp, 16)
	assert_eq(_by_player(battle, 0).max_hp, 20)
	assert_eq(_by_player(battle, 1).hp, 9)
	var solo: Battle = _battle([-1], 20)
	assert_eq(solo.heroes()[0].hp, solo.heroes()[0].max_hp, "omitted starting HP is full")
	assert_eq(solo.heroes()[0].max_hp, 25, "solo still uses 125%")


func test_post_fight_heal_rounds_up_and_caps() -> void:
	var rules: RulesData = _rules()
	var run: NightRun = NightRun.new()
	assert_eq(run.record_hero(0, 0, 21, false, rules), 7)
	assert_eq(run.record_hero(1, 0, 32, false, rules), 10)
	assert_eq(run.record_hero(2, 19, 20, false, rules), 20, "heal cannot pass max")
	assert_eq(run.record_hero(3, 20, 20, false, rules), 20)
	var capped: Battle = _battle([100], 20)
	assert_eq(capped.heroes()[0].hp, capped.heroes()[0].max_hp)


func test_ghost_returns_at_thirty_percent() -> void:
	var rules: RulesData = _rules()
	var run: NightRun = NightRun.new()
	assert_eq(run.record_hero(0, 14, 20, true, rules), 6, "a Ghost is healed from 0, not from 14")
	assert_eq(run.record_hero(1, 0, 21, true, rules), 7)
	var battle: Battle = _battle([run.starting_hp(0), -1], 20)
	assert_eq(_by_player(battle, 0).hp, 6)
	assert_eq(_by_player(battle, 0).max_hp, 20)
	assert_false(_by_player(battle, 0).hero.ghost)


func test_patch_up_heals_forty_percent_and_grants_no_card() -> void:
	var rules: RulesData = _rules()
	var deck: RunDeck = RunDeck.from_class(load("res://data/classes/stoker.tres") as ClassData, rules)
	var size: int = deck.deck.size()
	var run: NightRun = NightRun.new()
	run.deck = deck
	assert_eq(run.record_hero(0, 4, 32, false, rules), 14, "4 + ceil(30% of 32)")
	assert_eq(run.patch_up(0, 32, rules), 27, "14 + ceil(40% of 32)")
	assert_eq(deck.deck.size(), size)
	assert_eq(run.deck.deck.size(), size)
	assert_eq(run.patch_up(0, 32, rules), 32, "the second Patch Up caps at max")
	assert_eq(deck.deck.size(), size)
	var campaign: CampaignRun = CampaignRun.start(NightContent.load_night(), SimRng.new(3))
	campaign.finish_intro()
	campaign.begin_from_map()
	campaign.on_tide_cleared()
	assert_eq(campaign.phase, CampaignRun.Phase.REWARD)
	var before: int = deck.deck.size()
	campaign.prepare_offers(deck, [], [])
	campaign.take_patch_up()
	assert_eq(campaign.last_reward_id, &"patch_up")
	assert_eq(deck.deck.size(), before)
	assert_false(campaign.apply_card(load("res://data/cards/jab.tres") as CardData, deck))


func test_night_start_and_endless_checkpoint_restore_full_hp() -> void:
	var rules: RulesData = _rules()
	var run: NightRun = NightRun.new()
	run.record_hero(0, 1, 20, false, rules)
	run.begin_night()
	assert_eq(run.starting_hp(0), -1)
	assert_eq(run.save_text(), "")
	var fresh: Battle = _battle([run.starting_hp(0)], 20)
	assert_eq(fresh.heroes()[0].hp, fresh.heroes()[0].max_hp)
	run.record_hero(0, 1, 20, false, rules)
	run.record_hero(1, 2, 24, false, rules)
	run.checkpoint()
	assert_eq(run.starting_hp(0), -1)
	assert_eq(run.starting_hp(1), -1)
	var session: MenuSession = MenuSession.new()
	session.hp_carry.record_hero(0, 4, 20, false, rules)
	session.on_checkpoint()
	assert_eq(session.hp_carry.starting_hp(0), -1)


func test_carried_hp_roundtrips_through_the_save() -> void:
	var rules: RulesData = _rules()
	var run: NightRun = NightRun.new()
	run.deck = RunDeck.from_class(load("res://data/classes/stoker.tres") as ClassData, rules)
	run.record_hero(1, 0, 22, true, rules)
	run.record_hero(0, 8, 25, false, rules)
	assert_eq(run.save_text(), "0:16:25,1:7:22")
	var copy: NightRun = NightRun.new()
	copy.deck = run.deck
	copy.apply_save(run.to_save())
	assert_eq(copy.starting_hp(0), 16)
	assert_eq(copy.starting_hp(1), 7)
	assert_eq(copy.max_for(0), 25)
	Slots.store_hero_hp(SLOT, run.save_text())
	var loaded: NightRun = NightRun.new()
	loaded.load_text(Slots.stored_hero_hp(SLOT))
	assert_eq(loaded.save_text(), run.save_text())
	assert_eq(loaded.starting_hp(0), 16)


func test_reward_screen_patch_up_skips_the_card() -> void:
	var app: MenuApp = Fixture.make_app()
	add_child_autofree(app)
	var stoker: ClassData = app.codex.find_class(&"stoker")
	app.session.start_lobby("Tester")
	app.session.mode = MenuSession.Mode.CAMPAIGN
	app.session.fight_number = 1
	app.session.run_deck = RunDeck.from_class(stoker, app.rules)
	app.session.hp_carry.deck = app.session.run_deck
	var size: int = app.session.run_deck.deck.size()
	app.session.hp_carry.record_hero(0, 4, 32, false, app.rules)
	app.push(&"reward_pick")
	var b: BaseButton = app.top().find_child("PatchUp", true, false) as BaseButton
	assert_not_null(b)
	b.pressed.emit()
	assert_eq(app.session.run_deck.deck.size(), size)
	assert_eq(app.session.hp_carry.starting_hp(0), 27)
	Fixture.clean()
