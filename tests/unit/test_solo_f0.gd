extends GutTest
## Solo Fathom 0 levers (core rules 11, 16.7): solo_f0_hp_percent and
## solo_f0_last_breath touch only a solo hero at Fathom 0.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _hero(r: RulesData, players: int, fathom: int) -> HeroState:
	return _unit(r, players, fathom).hero


func _unit(r: RulesData, players: int, fathom: int) -> Unit:
	var classes: Array[ClassData] = []
	for p: int in players:
		classes.append(BF.hero_class([], [], 0, null, 20))
	var s: BattleSetup = BF.setup(classes, 1, null, r)
	s.fathom = fathom
	return Battle.new(s).heroes()[0]


func test_defaults_are_a_no_op() -> void:
	var shipped: RulesData = load(BF.RULES_PATH) as RulesData
	assert_eq(shipped.solo_f0_hp_percent, -1)
	assert_true(shipped.solo_f0_last_breath)
	var r: RulesData = BF.rules()
	var solo_hp: int = roundi(20.0 * float(r.solo_hp_percent) / 100.0)
	for fathom: int in [0, 1]:
		var u: Unit = _unit(r, 1, fathom)
		assert_eq(u.max_hp, solo_hp, "solo F%d keeps solo_hp_percent" % fathom)
		assert_eq(u.hero.last_breath, r.solo_last_breath)


func test_f0_hp_percent_replaces_solo_hp_at_fathom_0_only() -> void:
	var r: RulesData = BF.rules()
	r.solo_f0_hp_percent = 110
	assert_eq(_unit(r, 1, 0).max_hp, 22, "20 x 110%")
	assert_eq(_unit(r, 1, 1).max_hp, roundi(20.0 * float(r.solo_hp_percent) / 100.0), "Fathom 1 untouched")
	assert_eq(_unit(r, 2, 0).max_hp, 20, "parties untouched")


func test_f0_last_breath_off_at_fathom_0_only() -> void:
	var r: RulesData = BF.rules()
	r.solo_last_breath = true
	r.solo_f0_last_breath = false
	assert_false(_hero(r, 1, 0).last_breath)
	assert_true(_hero(r, 1, 1).last_breath, "Fathom 1 keeps Last Breath")
	assert_false(_hero(r, 2, 0).last_breath, "parties never have it")


func test_f0_last_breath_cannot_grant_it_when_solo_has_none() -> void:
	var r: RulesData = BF.rules()
	r.solo_last_breath = false
	r.solo_f0_last_breath = true
	assert_false(_hero(r, 1, 0).last_breath)
