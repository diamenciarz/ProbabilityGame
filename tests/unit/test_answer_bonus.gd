extends GutTest
## Answer's main-number bonus (core rules 5.3): +1 once when the card hits,
## moves or shields a hex inside a live enemy telegraph. The play emits
## ANSWER_TRIGGERED once, and answer_eligible is the hand-glow query.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func _dread() -> IntentData:
	var i: IntentData = BF.intent(FLOWER, 1, IntentData.Speed.SLOW, IntentData.Anchor.MARKED, 3)
	i.id = &"test_dread"
	i.dread = true
	i.centre_on_hero = true
	return i


func _rules(bonus: int = 1) -> RulesData:
	var r: RulesData = BF.rules()
	r.answer_main_bonus = bonus
	return r


## Caster sits 2 hexes from the hero, inside marked_range 3, so the flower
## centres on the hero. (0, 4) is out of range and the Dread declares nothing.
func _fight(card: CardData, bonus: int = 1) -> Battle:
	var b: Battle = BF.make([BF.hero_class([card])], 1, BF.arena(6), _rules(bonus))
	b.spawn_monster(BF.enemy(40, _dread()), Vector2i(0, 2))
	return b


func _show(b: Battle) -> void:
	BF.advance_to(b, 1)


func _play(b: Battle, card: CardData, target: int) -> void:
	b.heroes()[0].hero.volley_count = 0
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, card.id, target))


func _covers(b: Battle, h: Vector2i) -> bool:
	for it: Intent in b.intents:
		if b.hostile(it) and b.intent_hexes(it).has(h):
			return true
	return false


func _triggers(b: Battle) -> Array[BattleEvent]:
	return BF.events_of(b, BattleEvent.Type.ANSWER_TRIGGERED)


func test_hit_inside_telegraph_adds_one() -> void:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 3)
	var b: Battle = _fight(card)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	_show(b)
	assert_true(_covers(b, victim.hex), "the flower covers the victim")
	var before: int = b.events.size()
	var hash: String = BattleStateHash.of(b)
	assert_true(b.answer_eligible(hero, card))
	assert_eq(b.events.size(), before, "the query emits nothing")
	assert_eq(BattleStateHash.of(b), hash, "the query does not change the fight")
	_play(b, card, victim.id)
	assert_eq(victim.hp, 25, "4 + 1")
	var fired: Array[BattleEvent] = _triggers(b)
	assert_eq(fired.size(), 1, "once per play")
	assert_eq(fired[0].actor, hero.id)
	assert_eq(fired[0].key, card.id)
	assert_eq(fired[0].hex, victim.hex)
	assert_eq(fired[0].amount, 1)
	var kept: Array[BattleEvent] = []
	for e: BattleEvent in b.events:
		if e.type != BattleEvent.Type.ANSWER_TRIGGERED:
			kept.append(e)
	var with_pop: String = BattleStateHash.of(b)
	b.events = kept
	assert_eq(BattleStateHash.of(b), with_pop, "the pop is not in the state hash")


func test_overlapping_telegraphs_add_one_and_emit_once() -> void:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 3)
	var b: Battle = _fight(card)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_show(b)
	var extra: IntentData = BF.intent([Vector2i.ZERO], 0, IntentData.Speed.STANDARD, IntentData.Anchor.MARKED)
	extra.id = &"extra_mark"
	var other: Unit = b.spawn_monster(BF.enemy(20), Vector2i(0, -3))
	var marked: Array[Vector2i] = [victim.hex]
	b._declare(other, extra, 0, marked, false)
	assert_true(_covers(b, victim.hex))
	var covering: int = 0
	for it: Intent in b.intents:
		if b.hostile(it) and b.intent_hexes(it).has(victim.hex):
			covering += 1
	assert_gte(covering, 2, "two telegraphs cover the victim")
	_play(b, card, victim.id)
	assert_eq(victim.hp, 25, "overlap is still +1")
	assert_eq(_triggers(b).size(), 1, "one event, not one per telegraph")
	assert_eq(_triggers(b)[0].hex, victim.hex)


func test_hit_outside_telegraph_adds_nothing() -> void:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 4)
	var b: Battle = _fight(card)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_show(b)
	assert_false(_covers(b, victim.hex))
	assert_false(b.answer_eligible(b.heroes()[0], card))
	_play(b, card, victim.id)
	assert_eq(victim.hp, 26, "4, outside the telegraph")
	assert_eq(_triggers(b).size(), 0)


func test_expired_telegraph_adds_nothing() -> void:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 3)
	var b: Battle = _fight(card)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var caster: Unit = null
	for m: Unit in b.monsters():
		if m.enemy != null and m.enemy.intent != null and m.enemy.intent.dread:
			caster = m
	# Tick 2 * bell_ticks is the Bell the Slow telegraph resolves on. Stop just before it.
	BF.advance_to(b, 2 * b.bell_ticks)
	assert_true(_covers(b, victim.hex), "the Slow telegraph is still showing")
	caster.hp = 0
	caster.alive = false
	b.step()
	assert_false(_covers(b, victim.hex), "a dead owner does not redeclare")
	assert_false(b.answer_eligible(b.heroes()[0], card))
	var before: int = victim.hp
	_play(b, card, victim.id)
	assert_eq(victim.hp, before - 4)
	assert_eq(_triggers(b).size(), 0)


func test_bonus_off_adds_nothing() -> void:
	var card: CardData = BF.strike(&"strike", 4, 3.0, 3)
	var b: Battle = _fight(card, 0)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_show(b)
	assert_true(_covers(b, victim.hex), "the telegraph is real; the bonus is off")
	assert_false(b.answer_eligible(b.heroes()[0], card))
	_play(b, card, victim.id)
	assert_eq(victim.hp, 26)
	assert_eq(_triggers(b).size(), 0)


func test_push_inside_telegraph_adds_one() -> void:
	var card: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(EffectData.Kind.PUSH, 1)])
	var b: Battle = _fight(card)
	var victim: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_show(b)
	assert_true(b.answer_eligible(b.heroes()[0], card))
	_play(b, card, victim.id)
	assert_eq(HexCoord.distance_v(Vector2i.ZERO, victim.hex), 3, "push 1 becomes 2")
	assert_eq(_triggers(b).size(), 1)
	assert_eq(_triggers(b)[0].hex, Vector2i(1, 0))


func test_ward_inside_telegraph_adds_one() -> void:
	var card: CardData = BF.card(&"ward", CardData.Group.ARTS, 4.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.WARD, 2)])
	var b: Battle = _fight(card)
	var u: Unit = b.heroes()[0]
	_show(b)
	assert_true(_covers(b, u.hex))
	assert_true(b.answer_eligible(u, card))
	_play(b, card, u.id)
	assert_eq(u.ward, 3, "Ward 2 becomes 3")
	assert_eq(_triggers(b).size(), 1)
	assert_eq(_triggers(b)[0].hex, u.hex)
	var packed: Dictionary = _triggers(b)[0].to_dict()
	assert_eq(packed["actor"], u.id)
	assert_eq(packed["key"], String(card.id))
	assert_eq(packed["hex"], [u.hex.x, u.hex.y])


func test_ward_outside_telegraph_is_unchanged() -> void:
	var card: CardData = BF.card(&"ward", CardData.Group.ARTS, 4.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.WARD, 2)])
	var b: Battle = BF.make([BF.hero_class([card])], 1, BF.arena(6), _rules(1))
	# A telegraph is showing, and it does not cover the hero.
	b.spawn_monster(BF.enemy(40), Vector2i(4, 0))
	var u: Unit = b.heroes()[0]
	_show(b)
	assert_gt(b.intents.size(), 0)
	assert_false(_covers(b, u.hex))
	assert_false(b.answer_eligible(u, card))
	_play(b, card, u.id)
	assert_eq(u.ward, 2)
	assert_eq(_triggers(b).size(), 0)
