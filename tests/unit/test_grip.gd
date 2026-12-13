extends GutTest
## Grip (core rules 6.4): any card played while standing in a Dread intent
## grips the hero. Strikes, summons, Rites and cards on yourself all do.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func _dread() -> IntentData:
	var i: IntentData = BF.intent(FLOWER, 1, IntentData.Speed.SLOW, IntentData.Anchor.MARKED, 3)
	i.id = &"test_dread"
	i.dread = true
	i.centre_on_hero = true
	return i


func _dash() -> MoveData:
	var md: MoveData = MoveData.new()
	md.id = &"test_dash"
	md.verb = MoveData.Verb.DASH
	md.range_hexes = 3
	md.cooldown_seconds = 3.0
	md.cost_star = false
	return md


func _battle(card: CardData, grips: bool = true) -> Battle:
	var cls: ClassData = BF.hero_class([card])
	cls.move = _dash()
	var rules: RulesData = BF.rules()
	rules.dread_grips = grips
	var b: Battle = BF.make([cls], 1, BF.arena(6), rules)
	b.spawn_monster(BF.enemy(40, _dread()), Vector2i(2, 0))
	BF.advance_to(b, 1)
	return b


func _play(b: Battle, card: CardData, target: int = -1, hex: Vector2i = Vector2i.ZERO) -> void:
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, card.id, target, hex))


func _summon_card() -> CardData:
	var s: SummonData = SummonData.new()
	s.id = &"test_pebble"
	s.max_hp = 4
	s.cap = 2
	var c: CardData = BF.card(&"pebble", CardData.Group.CALLS, 4.0, CardData.Target.EMPTY_HEX, 1, [])
	c.summon = s
	return c


func _rite() -> CardData:
	var st: StatusData = StatusData.new()
	st.id = &"test_rite"
	st.harmful = false
	var c: CardData = BF.card(&"rite", CardData.Group.RITES, 8.0, CardData.Target.SELF, 0, [])
	c.rite_status = st
	c.duration_bells = 2
	return c


func _ward() -> CardData:
	return BF.card(&"ward", CardData.Group.ARTS, 4.0, CardData.Target.SELF, 0, [BF.effect(EffectData.Kind.WARD, 2)])


func test_strike_grips() -> void:
	var card: CardData = BF.strike(&"strike", 2)
	var b: Battle = _battle(card)
	var u: Unit = b.heroes()[0]
	_play(b, card, b.monsters()[0].id)
	assert_true(b._intents.gripped(u), "a strike inside Dread grips")


func test_summon_grips() -> void:
	var card: CardData = _summon_card()
	var b: Battle = _battle(card)
	var u: Unit = b.heroes()[0]
	_play(b, card, -1, Vector2i(0, 1))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED), null)
	assert_true(b._intents.gripped(u), "a summon inside Dread grips")


func test_rite_grips() -> void:
	var card: CardData = _rite()
	var b: Battle = _battle(card)
	var u: Unit = b.heroes()[0]
	_play(b, card, u.id)
	assert_true(u.has_status(&"test_rite"))
	assert_true(b._intents.gripped(u), "a Rite inside Dread grips")


func test_self_ward_grips() -> void:
	var card: CardData = _ward()
	var b: Battle = _battle(card)
	var u: Unit = b.heroes()[0]
	_play(b, card, u.id)
	assert_gt(u.ward, 0)
	assert_true(b._intents.gripped(u), "a card on yourself inside Dread grips")


func test_card_outside_dread_does_not_grip() -> void:
	var card: CardData = BF.strike(&"strike", 2)
	var cls: ClassData = BF.hero_class([card])
	var b: Battle = BF.make([cls], 1, BF.arena(6))
	var m: Unit = b.spawn_monster(BF.enemy(40), Vector2i(2, 0))
	BF.advance_to(b, 1)
	_play(b, card, m.id)
	assert_false(b._intents.gripped(b.heroes()[0]))


func test_dread_grips_off() -> void:
	var card: CardData = BF.strike(&"strike", 2)
	var b: Battle = _battle(card, false)
	_play(b, card, b.monsters()[0].id)
	assert_false(b._intents.gripped(b.heroes()[0]))


func test_gripped_move_must_stay_inside() -> void:
	var card: CardData = _ward()
	var b: Battle = _battle(card)
	var u: Unit = b.heroes()[0]
	_play(b, card, u.id)
	assert_true(b._intents.gripped(u))
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(0, 3)))
	var rejected: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_eq(rejected.detail, "gripped by Dread")
	assert_eq(u.hex, Vector2i.ZERO)
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(0, 1)))
	assert_eq(u.hex, Vector2i(0, 1), "a step that stays in the Dread is legal")
