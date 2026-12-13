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


func _cracks(u: Unit) -> int:
	var n: int = 0
	for face: Face in u.hero.tray:
		if face.kind == Face.Kind.CRACK:
			n += 1
	return n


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


func test_underwriter_bad_debt_keeps_the_crack_and_adds_cooldown() -> void:
	var shipped: ClassData = load("res://data/classes/underwriter.tres") as ClassData
	assert_true(shipped.crack_debt)
	assert_true(shipped.crack_debt_time)
	assert_false(shipped.crack_debt_hp)
	var b: Battle = _underwriter(["crack"])
	var u: Unit = b.heroes()[0]
	var hp: int = u.hp
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(_rejected(b), "")
	assert_eq(u.hp, hp, "the Crack deals no HP")
	assert_eq(BF.events_of(b, BattleEvent.Type.BACKLASH).size(), 0)
	assert_eq(_cracks(u), 1, "the Crack stays in the Tray")
	var started: BattleEvent = BF.last_of(b, BattleEvent.Type.COOLDOWN_STARTED)
	var base: int = b.rules.seconds_to_ticks(5.0)
	var penalty: int = b.rules.seconds_to_ticks(b.rules.backlash_cooldown_seconds)
	assert_eq(started.key, &"class_dice")
	assert_eq(started.amount, base, "5 s class cooldown")
	assert_eq(u.hero.group(&"class_dice").remaining, (base + penalty) * GroupState.SCALE, "+1 s")


func test_bad_debt_charges_no_hp_and_interest_per_crack() -> void:
	var shipped: ClassData = load("res://data/classes/underwriter.tres") as ClassData
	assert_eq(shipped.crack_interest_self, 1)
	var b: Battle = _underwriter(["crack", "crack"])
	var u: Unit = b.heroes()[0]
	var hp: int = u.hp
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(u.hp, hp, "two Cracks still deal no HP Backlash")
	assert_eq(_cracks(u), 2)
	b.give_face(u, Face.Kind.STAR)
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(u.hp, hp - 2, "1 HP per Crack in the Tray; the Star is free")
	assert_eq(_cracks(u), 2, "interest leaves the Cracks in the Tray")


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
