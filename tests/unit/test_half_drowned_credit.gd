extends GutTest
## Half-Drowned damage in a 4-player fight is credited to the Half-Drowned,
## who is never heroes()[0]. Bump and status damage go to whoever applied them.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _hd_class(cards: Array[CardData]) -> ClassData:
	var c: ClassData = BF.hero_class(cards, [], 0, null, 30)
	var real: ClassData = load("res://data/classes/the_half_drowned.tres") as ClassData
	c.gauge = real.gauge
	c.move = real.move
	c.id = real.id
	return c


## Three allies, then the Half-Drowned. A far monster keeps the fight running.
func _party(cards: Array[CardData]) -> Battle:
	var strike: CardData = BF.strike(&"strike", 2, 3.0, 8)
	var classes: Array[ClassData] = [
		BF.hero_class([strike]), BF.hero_class([strike]), BF.hero_class([strike]),
	]
	classes.append(_hd_class(cards))
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _hd(b: Battle) -> Unit:
	var u: Unit = b.heroes()[3]
	assert_eq(u.hero.class_data.id, &"the_half_drowned")
	assert_ne(u, b.heroes()[0])
	return u


func _play(b: Battle, u: Unit, id: StringName, target: int = -1, dir: int = 0) -> void:
	for i: int in u.hero.hand.slots.size():
		var k: CardData = u.hero.hand.keepsake_of[i]
		if k != null and k.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	u.hero.volley_count = 0
	BF.act(b, BattleCommand.play(0, u.id, id, target, Vector2i.ZERO, dir))


func _others(b: Battle, except: Unit) -> int:
	var n: int = 0
	for h: Unit in b.heroes():
		if h != except:
			n += h.hero.damage_dealt
	return n


func test_grasp_credits_the_half_drowned() -> void:
	var b: Battle = _party([_card("grasp_of_the_deep")])
	var hd: Unit = _hd(b)
	var m: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(1, 0))
	b._gain_gauge(hd, 4)
	_play(b, hd, &"grasp_of_the_deep", m.id)
	assert_eq(m.hp, 26, "2 plus 1 per 2 Corruption, after the Corruption drawback")
	assert_eq(hd.hero.damage_dealt, 4)
	assert_eq(hd.hero.card_stat(&"grasp_of_the_deep")[1], 4)
	assert_eq(_others(b, hd), 0)
	assert_eq(hd.hero.gauge, 5)


func test_take_hold_credits_the_half_drowned() -> void:
	var b: Battle = _party([])
	var hd: Unit = _hd(b)
	var m: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(3, 0))
	b._gain_gauge(hd, 10)
	assert_eq(hd.hero.held_by, 0)
	BF.advance_to(b, 241)
	assert_eq(m.hp, 24, "the hold hits for 6")
	assert_eq(hd.hero.damage_dealt, 6)
	assert_eq(_others(b, hd), 0)
	var hit: BattleEvent = null
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.DAMAGE):
		if e.target == m.id and e.key == &"taken_hold":
			hit = e
	assert_not_null(hit)
	assert_eq(hit.source_hero, hd.id)
	assert_eq(hit.source_card, &"")


func test_let_it_in_proving_and_heal_credit_the_half_drowned() -> void:
	var b: Battle = _party([_card("let_it_in"), BF.strike(&"hd_strike", 2, 3.0, 8)])
	var hd: Unit = _hd(b)
	var ally: Unit = b.heroes()[0]
	var victim: Unit = b.spawn_monster(BF.enemy(4), hd.hex + Vector2i(2, 0))
	var beside: Unit = b.spawn_monster(BF.enemy(30), victim.hex + Vector2i(1, 0))
	hd.hp = 10
	_play(b, hd, &"let_it_in")
	assert_eq(hd.hp, 11, "heal 1 now")
	var heal: BattleEvent = BF.last_of(b, BattleEvent.Type.HEAL)
	assert_eq(heal.source_card, &"let_it_in")
	assert_eq(heal.source_hero, hd.id)
	assert_eq(heal.amount, 1)
	_play(b, hd, &"hd_strike", victim.id)
	assert_eq(victim.stacks(&"proving"), 1)
	assert_eq(victim.statuses[&"proving"].source_id, hd.id)
	victim.hp = 2
	_play(b, ally, &"strike", victim.id)
	assert_false(victim.alive)
	assert_eq(beside.hp, 29, "the death burst is the one Proving stack")
	assert_eq(hd.hero.card_stat(&"let_it_in")[1], 1)
	assert_eq(ally.hero.damage_dealt, 2, "the ally keeps only the killing blow")


func test_spore_bloom_credits_the_caster_not_the_applier() -> void:
	var b: Battle = _party([_card("spore_bloom")])
	var hd: Unit = _hd(b)
	var ally: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(2, 0))
	var beside: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(3, 0))
	b._apply_status(m, b.rules.status(&"proving"), 3, ally, -1, &"from_ally")
	_play(b, hd, &"spore_bloom")
	assert_true(m.has_status(&"blooming"))
	BF.advance_to(b, 121)
	assert_true(m.alive)
	assert_false(m.has_status(&"proving"))
	var burst: int = 30 - beside.hp
	assert_gt(burst, 3, "the ally's stacks plus Spore Bloom's, grown at the Bell")
	assert_eq(30 - m.hp, burst, "the Blooming monster takes its own burst")
	assert_eq(hd.hero.card_stat(&"spore_bloom")[1], 2 * burst)
	assert_eq(ally.hero.damage_dealt, 0)
	assert_eq(ally.hero.support_damage, 0)


func test_drag_under_stack_is_credited_to_the_move() -> void:
	var b: Battle = _party([])
	var hd: Unit = _hd(b)
	var land: Vector2i = Vector2i(1, 0)
	var marked: Unit = b.spawn_monster(BF.enemy(8), Vector2i(1, 1))
	var beside: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 2))
	b._apply_status(marked, b.rules.status(&"proving"), 1, hd, -1, &"from_hd")
	b.board.set_cell(Vector2i(2, 0), Board.Cell.CANAL)
	BF.act(b, BattleCommand.move(0, hd.id, land))
	assert_eq(hd.hex, land, "surfaces beside the canal and the Proving unit")
	assert_eq(marked.stacks(&"proving"), 2)
	marked.hp = 1
	b._deal_damage(null, marked, 1, -1, false, &"test")
	assert_false(marked.alive)
	assert_eq(beside.hp, 28, "both stacks burst")
	assert_eq(hd.hero.card_stat(&"drag_under")[1], 1)
	assert_eq(hd.hero.card_stat(&"from_hd")[1], 1)
	assert_eq(hd.hero.damage_dealt, 2)
	assert_eq(_others(b, hd), 0)
	assert_eq(hd.hero.support_damage, 0)


func test_bump_and_status_credit_whoever_applied_them() -> void:
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(EffectData.Kind.PUSH, 1)])
	var b: Battle = _party([shove])
	var hd: Unit = _hd(b)
	var ally: Unit = b.heroes()[0]
	var first: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(1, 0))
	var second: Unit = b.spawn_monster(BF.enemy(30), hd.hex + Vector2i(2, 0))
	_play(b, hd, &"shove", first.id)
	assert_eq(first.hp, 29, "Bump 1")
	assert_eq(second.hp, 29, "Bump 1")
	assert_eq(hd.hero.damage_dealt, 2)
	assert_eq(_others(b, hd), 0)
	var drowned: Unit = b.spawn_monster(BF.enemy(5), hd.hex + Vector2i(0, 1))
	b.board.set_cell(drowned.hex + Vector2i(0, 1), Board.Cell.CANAL)
	_play(b, hd, &"shove", drowned.id)
	assert_false(drowned.alive, "pushed into the canal")
	assert_eq(hd.hero.damage_dealt, 7, "the two Bumps plus the 5 HP drowned")
	var victim: Unit = b.spawn_monster(BF.enemy(20), hd.hex + Vector2i(-1, 1))
	var splash: Unit = b.spawn_monster(BF.enemy(30), victim.hex + Vector2i(0, 1))
	b._apply_status(victim, b.rules.status(&"proving"), 2, hd, -1, &"from_a")
	b._apply_status(victim, b.rules.status(&"proving"), 1, ally, -1, &"from_b")
	BF.advance_to(b, 121)
	assert_eq(victim.stacks(&"proving"), 4, "one stack of Bell growth")
	assert_eq(victim.statuses[&"proving"].source_id, ally.id, "growth stays with the last applier")
	victim.hp = 1
	b._deal_damage(null, victim, 1, -1, false, &"test")
	assert_false(victim.alive)
	assert_eq(splash.hp, 26, "four stacks burst")
	assert_eq(hd.hero.card_stat(&"from_a")[1], 2)
	assert_eq(ally.hero.card_stat(&"from_b")[1], 2, "the added stack and the growth")
	assert_eq(hd.hero.support_damage, 0)
	assert_eq(ally.hero.support_damage, 0)
