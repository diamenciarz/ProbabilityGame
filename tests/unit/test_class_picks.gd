extends GutTest
## Playtest's four class picks, plus Bad Debt's HP and Bell interest.
## Each test loads the shipped class or status and checks the fight.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## The real `class_id` hero at tick 1, with a far monster keeping the fight going.
func _class_battle(class_id: String) -> Battle:
	var c: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _play(b: Battle, id: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO) -> void:
	var u: Unit = b.heroes()[0]
	for i: int in u.hero.hand.slots.size():
		var card: CardData = u.hero.hand.slots[i]
		if card != null and card.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
	var cmd: BattleCommand = BattleCommand.play(0, u.id, id, target, hex)
	BF.act(b, cmd)


func _rejected(b: Battle) -> String:
	var e: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	return e.detail if e != null else ""


func _put(u: Unit, card: CardData, slot: int) -> void:
	u.hero.hand.slots[slot] = card
	u.hero.hand.clocks[slot].reset(0)


## Underwriter dice replaced with `faces`, so the roll is fixed. Debt flags stay.
func _underwriter(faces: Array[String]) -> Battle:
	var c: ClassData = (load("res://data/classes/underwriter.tres") as ClassData).duplicate() as ClassData
	var dice: Array[DiceData] = []
	for face: String in faces:
		dice.append(BF.die([face]))
	c.class_dice = BF.dice_group(dice, 5.0)
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func test_notary_gains_ward_on_redirect_and_heals_when_it_resolves() -> void:
	var shipped: ClassData = load("res://data/classes/notary_of_the_deep.tres") as ClassData
	assert_eq(shipped.max_hp, 22, "Notary HP")
	assert_eq(shipped.redirect_ward, 3)
	assert_eq(shipped.redirect_heal, 4)
	var b: Battle = _class_battle("notary_of_the_deep")
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_false(b.live_intents_of(m).is_empty(), "the monster has a live intent")
	u.hp = u.max_hp - 8
	_play(b, &"amend_the_clause", m.id)
	assert_eq(_rejected(b), "")
	assert_eq(u.ward, 3, "Ward 3 when the intent is redirected")
	assert_eq(u.hp, u.max_hp - 8, "the heal waits for the intent")
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, u.max_hp - 4, "heals 4 when the redirected intent resolves")
	assert_eq(u.ward, 0, "Ward ends at that Bell")


func test_underwriter_trait_is_interest() -> void:
	var shipped: ClassData = load("res://data/classes/underwriter.tres") as ClassData
	assert_true(shipped.blank_interest, "Interest: a rerolled Blank lands +1 of its first symbol")
	var b: Battle = _underwriter(["force_1"])
	assert_true(b.heroes()[0].hero.class_data.blank_interest, "the trait stays on the class")


func test_knell_fades_one_bell_after_the_last_toll() -> void:
	var knell: StatusData = load("res://data/statuses/knell.tres") as StatusData
	assert_eq(knell.duration_bells, 1)
	var b: Battle = BF.make([BF.hero_class([_card("toll")])], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_play(b, &"toll")
	assert_eq(_rejected(b), "")
	assert_eq(m.stacks(&"knell"), 1)
	var bell: int = b.next_bell_tick
	BF.advance_to(b, bell - 1)
	assert_true(m.has_status(&"knell"), "Knell holds until the next Bell")
	BF.advance_to(b, bell + 1)
	assert_false(m.has_status(&"knell"), "it fades 1 Bell after the last Toll")
	# Toll's cooldown is longer than a Bell: wait for its slot.
	var hand: CardHand = b.heroes()[0].hero.hand
	var slot: int = hand.find_slot(&"toll")
	while not hand.clocks[slot].is_ready():
		BF.advance_to(b, b.tick + 1)
	assert_false(m.has_status(&"knell"), "still faded while Toll comes back")
	_play(b, &"toll")
	assert_true(m.has_status(&"knell"), "a new Toll starts it again")
	bell = b.next_bell_tick
	BF.advance_to(b, bell + 1)
	assert_false(m.has_status(&"knell"), "that Toll also fades on the following Bell")


func test_half_drowned_let_it_in_and_corruption_drain() -> void:
	var shipped: ClassData = load("res://data/classes/the_half_drowned.tres") as ClassData
	assert_eq(shipped.max_hp, 24)
	assert_eq(shipped.gauge.drain_at, 4)
	assert_eq(shipped.gauge.drain_hp, 1)
	var rite: StatusData = load("res://data/statuses/let_it_in.tres") as StatusData
	assert_eq(rite.heal_per_bell, 0)
	assert_eq(rite.canal_heal_bonus, 0)
	var card: CardData = _card("let_it_in")
	for effect: EffectData in card.effects:
		assert_ne(effect.kind, EffectData.Kind.HEAL, "Let It In has no heal effect")
	var b: Battle = _class_battle("the_half_drowned")
	var u: Unit = b.heroes()[0]
	var solo_hp: int = maxi(1, roundi(float(shipped.max_hp * b.rules.solo_hp_percent) / 100.0))
	assert_eq(u.max_hp, solo_hp, "a solo fight scales the 24")
	u.hp = 10
	_put(u, card, 0)
	_play(b, &"let_it_in")
	assert_eq(_rejected(b), "")
	assert_eq(u.hero.gauge, 2, "gain 2 Corruption")
	assert_eq(u.hp, 10, "Let It In does not heal")
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_put(u, BF.strike(&"hd_strike", 2), 1)
	_play(b, &"hd_strike", m.id)
	assert_eq(m.stacks(&"proving"), 1, "hits apply Proving")
	u.hero.gauge = 3
	var hp: int = u.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp, "Corruption 3 does not drain")
	u.hero.gauge = 4
	hp = u.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp - 1, "Corruption 4 drains 1 HP")
	u.hero.gauge = 9
	hp = u.hp
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp - 1, "the drain stays 1 HP above the threshold")
