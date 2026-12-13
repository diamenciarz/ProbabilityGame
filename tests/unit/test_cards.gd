extends GutTest
## Criterion 2: active, passive and summon cards; dice modify cards (sockets)
## and cards modify dice (verbs); the class deck draws (core rules 5).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _pips_socket(required: bool = false, min_pips: int = 0) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.PIPS
	s.add_pips_to_damage = true
	s.required = required
	s.min_pips = min_pips
	return s


func _battle(cards: Array[CardData], monster_hp: int = 30) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards)])
	b.spawn_monster(BF.enemy(monster_hp), Vector2i(2, 0))
	return b


func test_pips_socket_adds_the_face_value_and_spends_it() -> void:
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_pips_socket()])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	b.give_face(u, Face.Kind.PIPS, 2)
	b.give_face(u, Face.Kind.PIPS, 5)
	BF.act(b, BattleCommand.play(0, u.id, &"jab", m.id))
	assert_eq(m.hp, 30 - 7, "auto-fill takes the highest Pips")
	assert_eq(u.hero.tray.size(), 1)
	assert_eq(u.hero.tray[0].pips, 2)


func test_star_fills_a_pips_socket_as_four() -> void:
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_pips_socket()])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.STAR)
	BF.act(b, BattleCommand.play(0, u.id, &"jab", b.monsters()[0].id))
	assert_eq(b.monsters()[0].hp, 30 - 6)


func test_needs_socket_blocks_the_card_when_empty() -> void:
	var card: CardData = BF.card(&"big", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_pips_socket(true, 4)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.PIPS, 3)
	BF.act(b, BattleCommand.play(0, u.id, &"big", b.monsters()[0].id))
	assert_eq(b.monsters()[0].hp, 30)
	assert_true(u.hero.hand.clocks[0].is_ready(), "a refused play costs no cooldown")
	assert_false(b.can_play(u, card))
	b.give_face(u, Face.Kind.PIPS, 4)
	assert_true(b.can_play(u, card))


func test_essence_socket_applies_the_face_element() -> void:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.ESSENCE
	s.apply_face_element = true
	var card: CardData = BF.card(&"flick", CardData.Group.ARTS, 2.5, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 2)], [s])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"rust")
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"flick", b.monsters()[0].id))
	assert_true(b.monsters()[0].has_status(&"corroded"))


func test_shovel_from_data_pushes_and_takes_steam() -> void:
	var shovel: CardData = load("res://data/cards/shovel.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([shovel])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"steam")
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"shovel", m.id))
	assert_eq(m.hp, 28)
	assert_eq(m.hex, Vector2i(2, 0), "pushed 1 away")
	assert_eq(m.stacks(&"pressure"), 2)


func test_rite_lasts_its_bells_and_reduces_damage() -> void:
	var wind: CardData = load("res://data/cards/second_wind.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([wind])])
	b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var u: Unit = b.heroes()[0]
	u.hp = u.max_hp - 5
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"second_wind", u.id))
	assert_true(u.has_status(&"second_wind"))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp - 5 - 2 + 1, "Second Wind takes 1 off the hit and heals 1 at the Bell")
	BF.advance_to(b, 2 * b.bell_ticks)
	assert_true(u.has_status(&"second_wind"))
	b.step()
	assert_false(u.has_status(&"second_wind"), "2 Bells: ends during the second Bell")


func test_brace_card_gives_four_ward() -> void:
	var brace: CardData = load("res://data/cards/brace.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([brace])])
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"brace", u.id))
	assert_eq(u.ward, 4, "Brace: 4 Ward, enough to brace against Dread")


func test_third_rite_ends_the_oldest() -> void:
	var rites: Array[CardData] = []
	for id: StringName in [&"banked_coals", &"second_wind", &"keen_eye"]:
		rites.append(load("res://data/cards/%s.tres" % id) as CardData)
	var b: Battle = BF.make([BF.hero_class(rites)])
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	for c: CardData in rites:
		BF.act(b, BattleCommand.play(0, u.id, c.id, u.id))
	assert_false(u.has_status(&"banked_coals"))
	assert_true(u.has_status(&"second_wind"))
	assert_true(u.has_status(&"keen_eye"))


func test_summon_attacks_adjacent_monster_on_the_bell() -> void:
	var construct: CardData = load("res://data/cards/construct.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([construct])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"construct", -1, Vector2i(1, 0)))
	assert_eq(BF.events_of(b, BattleEvent.Type.SUMMONED).size(), 1)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(m.hp, 28)
	assert_eq(u.hero.damage_dealt, 2, "summon damage is credited to its hero")
	BF.advance_to(b, 3 * b.bell_ticks + 2)
	assert_eq(BF.events_of(b, BattleEvent.Type.SUMMON_EXPIRED).size(), 1, "gone after 3 Bells")
	assert_eq(m.hp, 24, "it struck on each of its 3 Bells")


func test_hasten_cuts_a_dice_group_cooldown() -> void:
	var e: EffectData = BF.effect(K.HASTEN, 20)
	e.group = &"class_dice"
	var card: CardData = BF.card(&"hasten", CardData.Group.ARTS, 3.0, CardData.Target.SELF, 0, [e])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	BF.act(b, BattleCommand.play(0, u.id, &"hasten", u.id))
	BF.advance_to(b, 92)
	var ready: Array[int] = []
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_READY):
		if ev.key == &"class_dice":
			ready.append(ev.tick)
	assert_eq(ready, [90], "5 s minus 2 s, from tick 0")


func test_add_die_and_load_change_the_next_roll_only() -> void:
	var add: EffectData = BF.effect(K.ADD_DIE)
	add.group = &"class_dice"
	add.die = BF.die(["6"])
	var card: CardData = BF.card(&"add", CardData.Group.ARTS, 3.0, CardData.Target.SELF, 0, [add])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"add", u.id))
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	assert_eq(u.hero.tray.size(), 3, "two class dice plus the added die")
	assert_eq(u.hero.tray[2].pips, 6)
	assert_true(u.hero.group(&"class_dice").extra_dice.is_empty())


func test_flip_and_gift_from_data_card() -> void:
	var odds: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([odds]), BF.hero_class()])
	b.spawn_monster(BF.enemy(30), Vector2i(3, 3))
	var u: Unit = b.heroes()[0]
	var f: Face = b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.play(0, u.id, &"adjust_the_odds", u.id))
	assert_eq(f.kind, Face.Kind.WARD, "Flip swaps Motion and Ward")
	var gift: EffectData = BF.effect(K.GIFT_FACE, 1)
	var giver: CardData = BF.card(&"gift", CardData.Group.ARTS, 3.0, CardData.Target.ALLY_OR_SELF, 4, [gift])
	var b2: Battle = BF.make([BF.hero_class([giver]), BF.hero_class()])
	b2.spawn_monster(BF.enemy(30), Vector2i(3, 3))
	var a: Unit = b2.heroes()[0]
	var ally: Unit = b2.heroes()[1]
	b2.give_face(a, Face.Kind.STAR)
	BF.act(b2, BattleCommand.play(0, a.id, &"gift", ally.id))
	assert_eq(a.hero.tray.size(), 0)
	assert_eq(ally.hero.tray.size(), 1)
	assert_eq(ally.hero.tray[0].kind, Face.Kind.STAR)


func test_keepsake_returns_to_its_slot() -> void:
	var keep: CardData = BF.strike(&"keep", 1, 3.0)
	var c: ClassData = BF.hero_class([keep], [BF.strike(&"other", 1, 3.0)], 2)
	var b: Battle = BF.make([c])
	var m: Unit = b.spawn_monster(BF.enemy(100), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	assert_eq(u.hero.hand.slots[0].id, &"keep")
	assert_eq(u.hero.hand.slots[1].id, &"other")
	BF.act(b, BattleCommand.play(0, u.id, &"keep", m.id))
	BF.advance_to(b, 91)
	assert_eq(u.hero.hand.slots[0].id, &"keep")
	assert_true(u.hero.hand.discard.is_empty(), "keepsakes never reach the discard")


func test_draws_are_deterministic_and_reshuffle_the_discard() -> void:
	var deck: Array[CardData] = []
	for i: int in 6:
		deck.append(BF.strike(StringName("c%d" % i), 1, 2.5))
	var seqs: Array = []
	for run: int in 2:
		var b: Battle = BF.make([BF.hero_class([], deck, 2)], 77)
		var m: Unit = b.spawn_monster(BF.enemy(500), Vector2i(2, 0))
		var u: Unit = b.heroes()[0]
		for k: int in 10:
			BF.advance_to(b, k * 80)
			b.submit(BattleCommand.play(b.tick, u.id, &"", m.id))
			var cmd: BattleCommand = BattleCommand.play(b.tick, u.id, u.hero.hand.slots[0].id if u.hero.hand.slots[0] != null else &"", m.id)
			cmd.slot = 0
			b.submit(cmd)
			b.step()
		var drawn: Array[String] = []
		for e: BattleEvent in BF.events_of(b, BattleEvent.Type.CARD_DRAWN):
			drawn.append(String(e.key))
		seqs.append(drawn)
		assert_gt(u.hero.hand.draws, deck.size(), "drew past the deck: the discard was reshuffled")
	assert_eq(seqs[0], seqs[1], "same seed, same draws")
	var other: Battle = BF.make([BF.hero_class([], deck, 2)], 78)
	var first: Array[String] = []
	for e: BattleEvent in BF.events_of(other, BattleEvent.Type.CARD_DRAWN):
		first.append(String(e.key))
	assert_eq(first.size(), 2)


func _slot_ready_ticks(b: Battle, slot: int) -> Array[int]:
	var out: Array[int] = []
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_READY):
		if e.key == StringName("slot%d" % slot):
			out.append(e.tick)
	return out


func test_answer_killing_a_threat_halves_the_slot_lock() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"kill", 50, 4.0, 2)])])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 4))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"kill", m.id))
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1)
	BF.advance_to(b, 200)
	assert_eq(_slot_ready_ticks(b, 0), [70], "4 s card unlocks after 2 s")
	assert_eq(b.heroes()[0].hero.answers, 1)


func test_answer_by_rotating_or_delaying_the_intent() -> void:
	var ink: EffectData = BF.effect(K.APPLY_ELEMENT, 1)
	ink.element = &"ink"
	var blot: CardData = BF.card(&"blot", CardData.Group.ARTS, 4.0, CardData.Target.UNIT, 3, [ink])
	var b: Battle = BF.make([BF.hero_class([blot])])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, hero.id, &"blot", m.id))
	assert_eq(BF.events_of(b, BattleEvent.Type.TELEGRAPH_ROTATED).size(), 1)
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.hp, hero.max_hp, "the rotated attack misses")


func test_hitting_a_monster_that_threatens_nobody_is_not_an_answer() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"kill", 50, 4.0, 3)])])
	var far: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(3, 0))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 4))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"kill", far.id))
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 0)
	BF.advance_to(b, 200)
	assert_eq(_slot_ready_ticks(b, 0), [130])


func test_answer_by_stepping_the_hero_out() -> void:
	var lunge: CardData = load("res://data/cards/lunge.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([lunge])])
	b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var target: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-2, 2))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, hero.id, &"lunge", target.id))
	assert_ne(hero.hex, Vector2i(0, 0))
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1, "moving out of the telegraph is an Answer")


func test_open_the_sluice_pushes_damages_and_knocks_down() -> void:
	var sluice: CardData = load("res://data/cards/open_the_sluice.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([sluice])], 1, BF.arena(6))
	var walker: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var swimmer: Unit = b.spawn_monster(BF.enemy(20, null, 0, true), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	assert_eq(b.live_intents_of(walker).size(), 1)
	b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.play(0, u.id, &"open_the_sluice", -1, Vector2i.ZERO, 0))
	# The swimmer stands in the walker's telegraph, so Answer adds 1 to the push.
	assert_eq(swimmer.hex, Vector2i(5, 0), "pushed 3 with the Motion face")
	assert_eq(walker.hex, Vector2i(4, 0))
	assert_eq(swimmer.hp, 17, "1 damage per hex moved")
	assert_eq(walker.hp, 17)
	assert_eq(b.live_intents_of(walker).size(), 0, "not Canal-born, pushed 3: knocked down")
	assert_eq(BF.last_of(b, BattleEvent.Type.TELEGRAPH_CANCELLED).key, &"knocked down")


func test_amend_the_clause_turns_the_intent_onto_a_monster() -> void:
	var amend: CardData = load("res://data/cards/amend_the_clause.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([amend])])
	var lamprey: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var other: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, 1))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, u.id, &"amend_the_clause", lamprey.id))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp)
	assert_eq(other.hp, 22, "3, +2 for the amended intent, +3 Enrage")
	assert_eq(lamprey.enrage, 0, "Enrage is spent by that intent")
	var stars: int = 0
	for f: Face in u.hero.tray:
		if f.kind == Face.Kind.STAR:
			stars += 1
	assert_gte(stars, 1, "a Star for hitting a monster")


func test_amend_the_clause_turns_120_degrees_only_with_a_socket() -> void:
	var amend: CardData = load("res://data/cards/amend_the_clause.tres") as CardData
	for with_ink: bool in [false, true]:
		var b: Battle = BF.make([BF.hero_class([amend])])
		var lamprey: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
		var other: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, -1))
		var u: Unit = b.heroes()[0]
		BF.advance_to(b, 10)
		if with_ink:
			b.give_face(u, Face.Kind.ESSENCE, 0, &"ink")
		BF.act(b, BattleCommand.play(0, u.id, &"amend_the_clause", lamprey.id))
		assert_eq(lamprey.has_status(&"exposed"), with_ink)
		BF.advance_to(b, b.bell_ticks + 1)
		assert_eq(other.hp, 22 if with_ink else 30)


func test_flip_takes_a_crack_first_and_collects_the_debt() -> void:
	var odds: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([odds])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var pips: Face = b.give_face(u, Face.Kind.PIPS, 2)
	var crack: Face = b.give_face(u, Face.Kind.CRACK)
	BF.act(b, BattleCommand.play(0, u.id, &"adjust_the_odds", u.id))
	assert_eq(crack.kind, Face.Kind.STAR)
	assert_eq(pips.pips, 2, "only one face flipped")
	assert_eq(m.hp, 27, "debt collected: 3 damage")


func test_flip_takes_the_lowest_pips_and_leaves_essence() -> void:
	var odds: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([odds])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var essence: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"ink")
	var low: Face = b.give_face(u, Face.Kind.PIPS, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"adjust_the_odds", u.id))
	assert_eq(low.pips, 6)
	assert_eq(essence.kind, Face.Kind.ESSENCE)
	assert_eq(m.hp, 30)


func test_auto_fill_uses_a_star_only_when_nothing_else_fits() -> void:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.PIPS
	s.add_pips_to_damage = true
	var card: CardData = BF.card(&"poke", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 1)], [s])
	var b: Battle = BF.make([BF.hero_class([card])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var star: Face = b.give_face(u, Face.Kind.STAR)
	b.give_face(u, Face.Kind.PIPS, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_eq(m.hp, 28, "the Pips 1 face was used")
	assert_true(u.hero.tray.has(star))
