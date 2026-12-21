extends GutTest
## Underwriter deck cards (docs/classes/underwriter.md): Collateral, Write Off,
## Call the Coin, Futures Contract, Margin Call, Policy, Payout, Claim Denied
## and Adjust the Odds' collect.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero holding `ids` (always in hand), and a monster beside them.
func _battle(ids: Array[String], monster_hp: int = 40, intent: IntentData = null, seed_value: int = 1) -> Battle:
	var cards: Array[CardData] = []
	for id: String in ids:
		cards.append(_card(id))
	var b: Battle = BF.make([BF.hero_class(cards, [], 0, null, 30)], seed_value, BF.arena(6))
	var u: Unit = b.heroes()[0]
	b.spawn_monster(BF.enemy(monster_hp, intent), u.hex + HexCoord.DIRECTIONS[0])
	BF.advance_to(b, 1)
	u.hero.tray.clear()
	return b


func _hero(b: Battle) -> Unit:
	return b.heroes()[0]


func _play(b: Battle, card: StringName, target: int, option: int = 0) -> void:
	var cmd: BattleCommand = BattleCommand.play(0, _hero(b).id, card, target)
	cmd.option = option
	BF.act(b, cmd)


func _played(b: Battle, card: StringName) -> bool:
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.CARD_PLAYED):
		if e.key == card:
			return true
	return false


func _labels(u: Unit) -> Array[String]:
	var out: Array[String] = []
	for f: Face in u.hero.tray:
		out.append(f.label())
	return out


func test_collateral_holds_a_face_and_returns_it_bigger_at_the_bell() -> void:
	var b: Battle = _battle(["collateral"])
	var u: Unit = _hero(b)
	BF.face(b, u, "ward_1")
	_play(b, &"collateral", u.id)
	assert_true(_played(b, &"collateral"))
	assert_eq(u.hero.escrow.size(), 1, "the face leaves the Tray")
	assert_eq(u.hero.escrow[0].label(), "ward_1")
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hero.escrow.size(), 0)
	assert_true(_labels(u).has("ward_2"), "back at the Bell with 1 more of its first symbol")


func test_collateral_holds_its_only_face_instead_of_socketing_it() -> void:
	var b: Battle = _battle(["collateral"])
	var u: Unit = _hero(b)
	BF.face(b, u, "spring_1")
	_play(b, &"collateral", u.id)
	assert_true(_played(b, &"collateral"), "the only face is held, not spent on [S]")
	assert_eq(u.hero.escrow.size(), 1)
	assert_eq(u.hero.escrow[0].label(), "spring_1")
	assert_eq(u.hero.tray.size(), 0)
	var held: bool = false
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.FACE_SPENT):
		if e.source_card == &"collateral":
			held = true
	assert_true(held, "the hold names Collateral")
	BF.advance_to(b, b.next_bell_tick + 1)
	var returned: bool = false
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.FACE_ADDED):
		if e.source_card == &"collateral":
			returned = true
	assert_true(returned, "the Bell return names Collateral")
	assert_true(_labels(u).has("spring_2"))


func test_collateral_needs_a_face_in_the_target_tray() -> void:
	var b: Battle = _battle(["collateral"])
	var u: Unit = _hero(b)
	_play(b, &"collateral", u.id)
	assert_false(_played(b, &"collateral"))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "no face")


func test_write_off_hits_harder_while_a_class_die_waits_on_a_blank() -> void:
	var b: Battle = _battle(["write_off"])
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, &"write_off", m.id)
	assert_eq(hp - m.hp, 1, "no Blank waiting: 1 damage")
	var b2: Battle = _battle(["write_off"])
	var u2: Unit = _hero(b2)
	var m2: Unit = b2.monsters()[0]
	u2.hero.group(ClassData.CLASS_DICE_GROUP).waiting.append(BF.die(["blank"]))
	var hp2: int = m2.hp
	_play(b2, &"write_off", m2.id)
	assert_eq(hp2 - m2.hp, 3, "a Blank waiting: +2 damage")
	assert_ne(u, u2)


func test_call_the_coin_deals_3_on_heads_and_1_on_tails() -> void:
	var seen: Dictionary[int, bool] = {}
	for s: int in range(1, 13):
		var b: Battle = _battle(["call_the_coin"], 40, null, s)
		var m: Unit = b.monsters()[0]
		var hp: int = m.hp
		_play(b, &"call_the_coin", m.id)
		var toss: BattleEvent = BF.last_of(b, BattleEvent.Type.COIN_TOSSED)
		assert_not_null(toss, "the card tosses a coin")
		var heads: bool = toss.amount == 1
		seen[toss.amount] = true
		assert_eq(hp - m.hp, 3 if heads else 1)
	assert_eq(seen.size(), 2, "both sides come up over 12 seeds")


func test_futures_contract_matures_into_force_faces_and_a_hit() -> void:
	var b: Battle = _battle(["futures_contract"])
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	BF.face(b, u, "spring_1")
	var hp: int = m.hp
	_play(b, &"futures_contract", u.id)
	assert_false(_labels(u).has("force_2"), "nothing until it matures")
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(5.0) + 1)
	var n: int = 0
	for l: String in _labels(u):
		if l == "force_2":
			n += 1
	assert_eq(n, 2, "a force x2 face, and a second for the open Spring")
	assert_eq(hp - m.hp, 3, "the Spring also collects 3 from the nearest monster")


func test_margin_call_counts_bright_faces_when_it_lands() -> void:
	var b: Battle = _battle(["margin_call"])
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, &"margin_call", m.id)
	assert_eq(m.hp, hp, "a Fuse deals nothing when it is lit")
	for i: int in 4:
		BF.face(b, u, "force_2")
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(4.0) + 1)
	assert_eq(hp - m.hp, 2 + 2 * 3, "2, +2 per bright face, at most 3 count")


func test_policy_pays_once_per_bell_when_the_insured_hero_is_hit() -> void:
	var b: Battle = _battle(["policy"])
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	_play(b, &"policy", u.id)
	assert_true(u.has_status(&"policy"))
	b._deal_damage(m, u, 2, m.id, false, &"test")
	b._deal_damage(m, u, 2, m.id, false, &"test")
	assert_eq(_labels(u).count("force_2"), 1, "one force x2 face per Bell")
	assert_eq(_labels(u).count("ward_1"), 1, "and one Ward face for the insurer")


func test_payout_heals_more_under_policy() -> void:
	var b: Battle = _battle(["payout"])
	var u: Unit = _hero(b)
	u.hp = 10
	_play(b, &"payout", u.id)
	assert_eq(u.hp, 13, "3 without a Policy")
	var b2: Battle = _battle(["payout", "policy"])
	var u2: Unit = _hero(b2)
	u2.hp = 10
	_play(b2, &"policy", u2.id)
	_play(b2, &"payout", u2.id)
	assert_eq(u2.hp, 15, "5 while her Policy runs on them")


func test_claim_denied_needs_an_intent_on_a_hero() -> void:
	var cards: Array[CardData] = [_card("claim_denied")]
	var b: Battle = BF.make([BF.hero_class(cards, [], 0, null, 30)], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(40), u.hex + HexCoord.DIRECTIONS[0] * 4)
	BF.advance_to(b, 1)
	assert_true(WardToCoveredEffect.heroes_under_aim(b, m).is_empty())
	_play(b, &"claim_denied", m.id)
	assert_false(_played(b, &"claim_denied"))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "no intent on a hero")


func test_claim_denied_turns_the_intent_and_wards_who_it_covered() -> void:
	var b: Battle = _battle(["claim_denied"], 40, BF.intent([Vector2i(1, 0)], 1))
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	if WardToCoveredEffect.heroes_under_aim(b, m).is_empty():
		BF.advance_to(b, b.next_bell_tick + 1)
	assert_false(WardToCoveredEffect.heroes_under_aim(b, m).is_empty(), "the monster aims at the hero")
	u.hero.tray.clear()
	BF.face(b, u, "ward_1")
	var ward: int = u.ward
	_play(b, &"claim_denied", m.id)
	assert_true(_played(b, &"claim_denied"))
	assert_eq(u.ward - ward, 3, "[W]: 3 Ward to each hero it covered")
	assert_true(WardToCoveredEffect.heroes_under_aim(b, m).is_empty(), "the intent is turned off the hero")


func test_adjust_the_odds_collects_from_the_monster_nearest_the_tray() -> void:
	var b: Battle = _battle(["adjust_the_odds"])
	var u: Unit = _hero(b)
	var m: Unit = b.monsters()[0]
	BF.face(b, u, "motion_1")
	var hp: int = m.hp
	_play(b, &"adjust_the_odds", u.id, 1)
	assert_true(_played(b, &"adjust_the_odds"))
	assert_eq(hp - m.hp, 2, "the collect: 2 damage")


func test_call_the_coin_shares_the_double_or_nothing_toss() -> void:
	var b: Battle = _battle(["double_or_nothing"])
	var u: Unit = _hero(b)
	BF.face(b, u, "force_1")
	_play(b, &"double_or_nothing", u.id)
	assert_eq(BF.events_of(b, BattleEvent.Type.COIN_TOSSED).size(), 1)
