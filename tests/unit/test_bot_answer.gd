extends GutTest
## Batch bot and the Answer bonus (core rules 5.3): a ready card that can
## hit a monster inside a live telegraph goes into it before the telegraph
## lands. keep1 and asap aim as before. The sim JSON counts the bonus.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func _flower() -> IntentData:
	var i: IntentData = BF.intent(FLOWER, 1, IntentData.Speed.SLOW, IntentData.Anchor.MARKED, 3)
	i.id = &"test_flower"
	i.centre_on_hero = true
	return i


func _rules() -> RulesData:
	var r: RulesData = BF.rules()
	r.answer_main_bonus = 1
	return r


## The caster at (0, 2) centres a slow flower on the hero. A 30 HP monster
## stands inside it at (1, 0); a weaker 10 HP one stands outside at (2, -2).
## held: the hand has a strike, a jab and a third slot that stays locked,
## so the batch bot holds both ready cards for the batch.
func _fight(held: bool) -> Battle:
	var strike: CardData = BF.strike(&"strike", 2, 3.0, 3)
	var cards: Array[CardData] = [strike]
	if held:
		cards.append(BF.strike(&"jab", 1, 3.0, 3))
	var cls: ClassData = BF.hero_class(cards, [] as Array[CardData], 3) if held else BF.hero_class(cards)
	var b: Battle = BF.make([cls] as Array[ClassData], 1, BF.arena(6), _rules())
	if held:
		b.heroes()[0].hero.hand.clocks[2].start(100000, 0)
	b.spawn_monster(BF.enemy(40, _flower()), Vector2i(0, 2))
	b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(10), Vector2i(2, -2))
	return b


## Advance until the flower has been seen for the bot's aim time, and with
## landing, until it lands within the batch time.
func _seen(b: Battle, bot: BotPolicy, landing: bool = false) -> void:
	BF.advance_to(b, 1)
	var flower: Intent = null
	for it: Intent in b.intents:
		if b.hostile(it) and it.data.id == &"test_flower":
			flower = it
	assert_not_null(flower, "the flower is showing")
	var t: int = flower.declared_tick + bot.aim_ticks + 1
	if landing:
		t = maxi(t, b.intent_due_tick(flower) - bot.batch_ticks + 1)
	BF.advance_to(b, t)
	assert_true(_covers(b, Vector2i(1, 0)), "the flower still covers (1, 0)")


func _covers(b: Battle, h: Vector2i) -> bool:
	for it: Intent in b.intents:
		if b.hostile(it) and b.intent_hexes(it).has(h):
			return true
	return false


func _strike_target(b: Battle, cmds: Array[BattleCommand]) -> Unit:
	for c: BattleCommand in cmds:
		if c.type == BattleCommand.Type.PLAY_CARD and c.card_id == &"strike":
			return b.unit(c.target_id)
	return null


func _targets(b: Battle, cmds: Array[BattleCommand]) -> Dictionary:
	var out: Dictionary = {}
	for c: BattleCommand in cmds:
		if c.type == BattleCommand.Type.PLAY_CARD:
			out[c.card_id] = b.unit(c.target_id)
	return out


func test_batch_bot_holds_then_volleys_into_the_telegraph() -> void:
	var b: Battle = _fight(true)
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var u: Unit = b.heroes()[0]
	_seen(b, bot)
	assert_true(bot._best_cards(b, u).is_empty(), "held for the batch while the flower is far from landing")
	_seen(b, bot, true)
	var cmds: Array[BattleCommand] = bot._best_cards(b, u)
	var t: Dictionary = _targets(b, cmds)
	assert_eq(t.size(), 2, "both held cards go before the flower lands")
	assert_eq((t[&"strike"] as Unit).hex, Vector2i(1, 0), "into the flower, not at the weaker monster outside")
	assert_eq((t[&"jab"] as Unit).hex, Vector2i(1, 0), "the other card joins on the same target")
	for c: BattleCommand in cmds:
		BF.act(b, c)
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER_TRIGGERED).size(), 2, "both plays got the bonus")


func test_batch_bot_aims_a_firing_volley_as_before() -> void:
	# A one-slot hand cannot fill up, so the Volley fires at once and keeps
	# its usual target: the batch bot only answers out of a hold.
	var b: Battle = _fight(false)
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	_seen(b, bot, true)
	var target: Unit = _strike_target(b, bot._best_cards(b, b.heroes()[0]))
	assert_not_null(target)


func test_batch_bot_holds_without_a_telegraph() -> void:
	var b: Battle = _fight(true)
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	# Before aim time the flower is not seen: the strike is held for the batch.
	BF.advance_to(b, 1)
	assert_true(bot._answer_plays(b, b.heroes()[0]).is_empty(), "nothing seen yet")


func test_asap_aims_as_before() -> void:
	var b: Battle = _fight(false)
	var bot: BotPolicy = BotPolicy.new(b.rules, "asap")
	_seen(b, bot)
	var target: Unit = _strike_target(b, bot._best_cards(b, b.heroes()[0]))
	assert_not_null(target)
	assert_eq(target.hp, 10, "asap still takes the weakest monster in reach")


func test_sim_json_answers_count_the_bonus() -> void:
	var b: Battle = _fight(false)
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var inside: Unit = b.board.unit_at(Vector2i(1, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"strike", inside.id))
	assert_eq(u.hero.answer_triggers, 1)
	var row: Dictionary = {}
	for r: Dictionary in b.result()["heroes"]:
		row = r
	assert_eq(int(row["answers"]), BF.events_of(b, BattleEvent.Type.ANSWER_TRIGGERED).size(), "answers counts ANSWER_TRIGGERED")
	assert_true(row.has("cooldown_answers"), "the old half-cooldown count keeps its own field")
