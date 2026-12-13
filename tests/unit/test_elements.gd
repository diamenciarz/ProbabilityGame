extends GutTest
## Criterion 4: damage, statuses and the 8 elements as data-driven effects
## (core rules 9, elements.md).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _zap(element: StringName, damage: int = 0, stacks: int = 1) -> CardData:
	var effects: Array[EffectData] = []
	if damage > 0:
		effects.append(BF.effect(K.DAMAGE, damage))
	var e: EffectData = BF.effect(K.APPLY_ELEMENT, stacks)
	e.element = element
	effects.append(e)
	return BF.card(StringName("zap_%s_%d_%d" % [element, damage, stacks]), CardData.Group.ARTS, 2.5, CardData.Target.UNIT, 5, effects)


## Battle at tick 1 (after Bell 0) with one hero holding the given cards.
func _battle(cards: Array[CardData], heroes: int = 1) -> Battle:
	var classes: Array[ClassData] = [BF.hero_class(cards)]
	for i: int in heroes - 1:
		classes.append(BF.hero_class())
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 4))  # keeps the fight running
	BF.advance_to(b, 1)
	return b


func _play(b: Battle, card: CardData, target: Unit) -> void:
	var u: Unit = b.heroes()[0]
	var i: int = u.hero.hand.keepsake_of.find(card)
	u.hero.hand.clocks[i].reset(b.tick)
	u.hero.hand.fill(i, b.rng)
	u.hero.volley_count = 0  # element checks, not Volleys
	BF.act(b, BattleCommand.play(0, u.id, card.id, target.id))


func test_eight_elements_each_have_a_status() -> void:
	var r: RulesData = BF.rules()
	var ids: Array[StringName] = []
	for e: ElementData in r.elements:
		assert_not_null(e.status, String(e.id))
		ids.append(e.id)
	assert_eq(ids, [&"brine", &"cheese", &"milk", &"steam", &"ink", &"rust", &"gaslight", &"ferment"] as Array[StringName])


func test_salted_canal_born_take_one_more_and_cannot_heal() -> void:
	var brine: CardData = _zap(&"brine")
	var hit: CardData = BF.strike(&"hit", 2, 2.5, 5)
	var b: Battle = _battle([brine, hit])
	var m: Unit = b.spawn_monster(BF.enemy(20, null, 0, true), Vector2i(2, 0))
	_play(b, brine, m)
	_play(b, hit, m)
	assert_eq(m.hp, 17)


func test_corroded_stacks_add_damage_and_decay_each_bell() -> void:
	var rust: CardData = _zap(&"rust", 0, 2)
	var hit: CardData = BF.strike(&"hit", 2, 2.5, 5)
	var b: Battle = _battle([rust, hit])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, rust, m)
	assert_eq(m.stacks(&"corroded"), 2)
	_play(b, hit, m)
	assert_eq(m.hp, 26, "2 + 2 stacks")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(m.stacks(&"corroded"), 1)


func test_exposed_adds_three_to_the_next_hit_only() -> void:
	var gas: CardData = _zap(&"gaslight")
	var hit: CardData = BF.strike(&"hit", 2, 2.5, 5)
	var b: Battle = _battle([gas, hit])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, gas, m)
	_play(b, hit, m)
	assert_eq(m.hp, 25)
	_play(b, hit, m)
	assert_eq(m.hp, 23)


func test_pressure_vents_at_four_stacks() -> void:
	var steam: CardData = _zap(&"steam", 0, 4)
	var b: Battle = _battle([steam])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_play(b, steam, m)
	assert_eq(m.hp, 26, "Vent: 4 damage")
	assert_eq(near.hex, Vector2i(4, 0), "adjacent units pushed 1")
	assert_false(m.has_status(&"pressure"))


func test_proving_grows_and_bursts_on_death() -> void:
	var ferment: CardData = _zap(&"ferment")
	var kill: CardData = BF.strike(&"kill", 50, 2.5, 5)
	var b: Battle = _battle([ferment, kill])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_play(b, ferment, m)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(m.stacks(&"proving"), 3)
	_play(b, kill, m)
	assert_false(m.alive)
	assert_eq(near.hp, 27, "burst deals its stacks to adjacent units")


func test_milk_heals_and_cheese_gives_rind_to_allies() -> void:
	var milk: CardData = _zap(&"milk")
	var cheese: CardData = _zap(&"cheese")
	var b: Battle = _battle([milk, cheese], 2)
	var ally: Unit = b.heroes()[1]
	ally.hp -= 5
	_play(b, milk, ally)
	assert_eq(ally.hp, ally.max_hp - 3)
	_play(b, cheese, ally)
	assert_eq(ally.rind, 2)
	assert_false(ally.has_status(&"curdled"))


func test_other_elements_hurt_allies_like_monsters() -> void:
	var rust: CardData = _zap(&"rust")
	var b: Battle = _battle([rust], 2)
	_play(b, rust, b.heroes()[1])
	assert_true(b.heroes()[1].has_status(&"corroded"))


func test_combo_fires_and_consumes_both_statuses() -> void:
	var steam: CardData = _zap(&"steam", 0, 1)
	var milk: CardData = _zap(&"milk")
	var b: Battle = _battle([steam, milk])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_play(b, steam, m)
	_play(b, milk, m)
	var combo: BattleEvent = BF.last_of(b, BattleEvent.Type.COMBO)
	assert_not_null(combo)
	assert_eq(combo.key, &"froth")
	assert_eq(m.hp, 24, "2 detonation damage, then Froth vents at once for 4")
	assert_eq(near.hex, Vector2i(5, 0), "pushing adjacent units 2")
	assert_false(m.has_status(&"pressure"))


func test_wrong_order_fizzles() -> void:
	var steam: CardData = _zap(&"steam")
	var cheese: CardData = _zap(&"cheese")
	var b: Battle = _battle([steam, cheese])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, steam, m)
	_play(b, cheese, m)
	assert_null(BF.last_of(b, BattleEvent.Type.COMBO), "Pressure is not Fondue's primer")
	assert_eq(BF.last_of(b, BattleEvent.Type.COMBO_FIZZLED).key, &"fondue")
	assert_true(m.has_status(&"pressure"))
	assert_true(m.has_status(&"curdled"))
	assert_eq(m.hp, 30)
	_play(b, steam, m)
	assert_eq(BF.last_of(b, BattleEvent.Type.COMBO).key, &"fondue", "Curdled then Steam fires")


func test_combo_can_keep_a_status() -> void:
	var brine: CardData = _zap(&"brine")
	var rust: CardData = _zap(&"rust")
	var b: Battle = _battle([brine, rust])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, brine, m)
	_play(b, rust, m)
	assert_eq(BF.last_of(b, BattleEvent.Type.COMBO).key, &"pitting")
	assert_true(m.has_status(&"salted"), "Pitting keeps Salted")
	assert_eq(m.stacks(&"corroded"), 3)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(m.stacks(&"corroded"), 3, "no decay while Salted")


func test_pairs_without_a_combo_apply_both_statuses() -> void:
	var brine: CardData = _zap(&"brine")
	var gas: CardData = _zap(&"gaslight")
	var b: Battle = _battle([brine, gas])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, brine, m)
	_play(b, gas, m)
	assert_true(m.has_status(&"salted"))
	assert_true(m.has_status(&"exposed"))


func test_ward_then_rind_absorb_damage() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 6)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, b.bell_ticks - 10)
	var w: Face = b.give_face(hero, Face.Kind.WARD)
	BF.act(b, BattleCommand.tap(0, hero.id, w.uid))
	hero.rind = 3
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.ward, 0)
	assert_eq(hero.rind, 0)
	assert_eq(hero.hp, hero.max_hp - 1)


func test_status_numbers_come_from_data() -> void:
	var r: RulesData = BF.rules()
	var exposed: StatusData = r.status(&"exposed").duplicate() as StatusData
	exposed.next_hit_bonus = 10
	r.elements[6] = r.elements[6].duplicate() as ElementData
	r.elements[6].status = exposed
	var gas: CardData = _zap(&"gaslight")
	var hit: CardData = BF.strike(&"hit", 2, 2.5, 5)
	var b: Battle = BF.make([BF.hero_class([gas, hit])], 1, null, r)
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.advance_to(b, 1)
	_play(b, gas, m)
	_play(b, hit, m)
	assert_eq(m.hp, 18)
