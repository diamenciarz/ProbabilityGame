extends GutTest
## Notary deck cards added with the full page (docs/classes/notary-of-the-deep.md):
## Postdated Clause and Power of Attorney, and the deck itself.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _played(b: Battle, card: StringName) -> bool:
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.CARD_PLAYED):
		if e.key == card:
			return true
	return false


func test_postdated_clause_turns_the_live_intent_when_it_falls_due() -> void:
	var cls: ClassData = BF.hero_class([_card("postdated_clause")], [], 0, null, 30)
	var b: Battle = BF.make([cls], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(40, BF.intent([Vector2i(1, 0)], 1)), u.hex + HexCoord.DIRECTIONS[0] * 2)
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"postdated_clause", m.id))
	assert_true(_played(b, &"postdated_clause"))
	var lit: int = b.tick
	assert_eq(BF.events_of(b, BattleEvent.Type.TELEGRAPH_ROTATED).size(), 0, "nothing turns when it is signed")
	BF.advance_to(b, lit + b.rules.seconds_to_ticks(4.0) + 1)
	var rotated: Array[BattleEvent] = BF.events_of(b, BattleEvent.Type.TELEGRAPH_ROTATED)
	if b.live_intents_of(m).is_empty() and rotated.is_empty():
		assert_not_null(BF.last_of(b, BattleEvent.Type.FUSE_RESOLVED), "no live intent: the clause lapses")
	else:
		assert_eq(rotated.size(), 1, "the clause turns the intent on its due date")


func test_power_of_attorney_swaps_the_notary_and_the_ally_3_s_later() -> void:
	var cls: ClassData = BF.hero_class([_card("power_of_attorney")], [], 0, null, 30)
	var b: Battle = BF.make([cls, BF.hero_class()], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.spawn_monster(BF.enemy(40), Vector2i(-4, 4))
	BF.advance_to(b, 1)
	u.hero.tray.clear()
	BF.face(b, u, "ward_1")
	var mine: Vector2i = u.hex
	var theirs: Vector2i = ally.hex
	assert_true(HexCoord.distance_v(mine, theirs) <= 4, "the ally is in range")
	var ward: int = ally.ward
	BF.act(b, BattleCommand.play(0, u.id, &"power_of_attorney", ally.id))
	assert_true(_played(b, &"power_of_attorney"))
	assert_eq(u.hex, mine, "nothing until it comes into force")
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(3.0) + 1)
	assert_eq(u.hex, theirs)
	assert_eq(ally.hex, mine)
	assert_eq(ally.ward - ward, 2, "open [W]: 2 Ward on the ally")


func test_deck_holds_two_copies_of_each_drawn_card() -> void:
	var c: ClassData = load("res://data/classes/notary_of_the_deep.tres") as ClassData
	var counts: Dictionary[StringName, int] = {}
	for card: CardData in c.deck:
		counts[card.id] = counts.get(card.id, 0) + 1
	assert_eq(counts.size(), 9)
	for id: StringName in counts:
		assert_eq(counts[id], 2, String(id))
	assert_eq(c.keepsakes[0].id, &"amend_the_clause")
	assert_eq((load("res://data/cards/notary_jab.tres") as CardData).display_name, "Paper Cut")
	assert_eq((load("res://data/cards/notary_lunge.tres") as CardData).display_name, "Serve Papers")
