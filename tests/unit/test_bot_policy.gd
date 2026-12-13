extends GutTest
## Batch bot card timing: a ready damage card is not held past a non-damage
## play, or longer than about its own cooldown while the bot waits to batch.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _ids(cmds: Array[BattleCommand]) -> Array[StringName]:
	var out: Array[StringName] = []
	for c: BattleCommand in cmds:
		if c.type == BattleCommand.Type.PLAY_CARD:
			out.append(c.card_id)
	return out


## A hero holding one 2-damage strike and one harmless self Rite, a monster
## within reach of the strike.
func _battle() -> Battle:
	var strike: CardData = BF.strike(&"strike", 2, 3.0, 3)
	var rite: CardData = BF.card(&"calm", CardData.Group.RITES, 6.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.HEAL, 1)] as Array[EffectData])
	var keeps: Array[CardData] = [strike, rite]
	# A third, empty slot stays locked, so the batch bot holds one ready card.
	var b: Battle = BF.make([BF.hero_class(keeps, [] as Array[CardData], 3)] as Array[ClassData], 1, BF.arena(6))
	b.heroes()[0].hero.hand.clocks[2].start(100000, 0)
	b.spawn_monster(BF.enemy(200), Vector2i(2, 0))
	BF.advance_to(b, 1)
	return b


func test_batch_bot_plays_a_held_damage_card_with_a_non_damage_rite() -> void:
	var b: Battle = _battle()
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var ids: Array[StringName] = _ids(bot._best_cards(b, b.heroes()[0]))
	assert_has(ids, &"calm", "the Rite is played as soon as it is ready")
	assert_has(ids, &"strike", "the held damage card goes out with it")


func test_batch_bot_does_not_hold_a_damage_card_past_its_cooldown() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	# Take the Rite out of the hand so only the batch hold applies.
	var hand: CardHand = u.hero.hand
	for i: int in hand.slots.size():
		if hand.slots[i] != null and hand.slots[i].id == &"calm":
			hand.slots[i] = null
	assert_eq(_ids(bot._best_cards(b, u)), [] as Array[StringName], "one ready card is held for the batch")
	BF.advance_to(b, 1 + 3 * b.rules.tick_rate + 1)
	assert_has(_ids(bot._best_cards(b, u)), &"strike", "after its own cooldown the held strike is played")


func test_keep1_and_asap_are_unchanged_by_the_batch_hold_limit() -> void:
	var b: Battle = _battle()
	var u: Unit = b.heroes()[0]
	var asap: BotPolicy = BotPolicy.new(b.rules, "asap")
	# Every mode plays a ready Rite first; the strike follows on a later tick.
	assert_eq(_ids(asap._best_cards(b, u)), [&"calm"] as Array[StringName])
	var keep: BotPolicy = BotPolicy.new(b.rules, "keep1")
	var before: Array[StringName] = _ids(keep._best_cards(b, u))
	BF.advance_to(b, 1 + 4 * b.rules.tick_rate)
	assert_eq(_ids(keep._best_cards(b, u)), before, "keep1 does not use the batch hold timer")
