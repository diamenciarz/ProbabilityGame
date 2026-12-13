extends GutTest
## Criterion 2: active, passive and summon cards; dice modify cards (sockets)
## and cards modify dice (verbs); the class deck draws (core rules 5).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _force_socket(required: bool = false, min_force: int = 0) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.FORCE
	s.damage_per_force = 2
	s.required = required
	s.min_force = min_force
	return s


func _battle(cards: Array[CardData], monster_hp: int = 30) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards)])
	b.spawn_monster(BF.enemy(monster_hp), Vector2i(2, 0))
	return b


func test_force_socket_adds_per_force_and_spends_the_face() -> void:
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_force_socket()])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	BF.face(b, u, "force_1")
	BF.face(b, u, "force_3")
	BF.act(b, BattleCommand.play(0, u.id, &"jab", m.id))
	assert_eq(m.hp, 30 - 2 - 6, "auto-fill takes the most Force: 2 damage per Force")
	assert_eq(u.hero.tray.size(), 1)
	assert_eq(u.hero.tray[0].force(), 1)


func test_rare_face_goes_in_the_rare_slot_not_a_force_socket() -> void:
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_force_socket()])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var hook: Face = BF.face(b, u, "hook_1")
	BF.face(b, u, "force_2")
	BF.act(b, BattleCommand.play(0, u.id, &"jab", b.monsters()[0].id))
	assert_eq(b.monsters()[0].hp, 30 - 2 - 4, "the Force face fills the socket")
	assert_false(u.hero.tray.has(hook), "the rare face was spent in the rare slot")


func test_spring_socket_unlocks_the_slot_sooner() -> void:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.SPRING
	var card: CardData = BF.card(&"jab", CardData.Group.ARTS, 4.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [s])
	var b: Battle = _battle([card], 100)
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "spring_1")
	BF.act(b, BattleCommand.play(0, u.id, &"jab", b.monsters()[0].id))
	BF.advance_to(b, 200)
	var ready: Array[int] = []
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_READY):
		if e.key == &"slot0":
			ready.append(e.tick)
	assert_eq(ready, [60], "4 s card, 2 s off for one Spring")


func test_needs_socket_blocks_the_card_when_empty() -> void:
	var card: CardData = BF.card(&"big", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.DAMAGE, 2)], [_force_socket(true, 2)])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "force_1")
	BF.act(b, BattleCommand.play(0, u.id, &"big", b.monsters()[0].id))
	assert_eq(b.monsters()[0].hp, 30)
	assert_true(u.hero.hand.clocks[0].is_ready(), "a refused play costs no cooldown")
	assert_false(b.can_play(u, card))
	BF.face(b, u, "force_2")
	assert_true(b.can_play(u, card))


func test_socket_element_applies_with_any_face() -> void:
	var s: SocketData = SocketData.new()
	s.kind = SocketData.Kind.ANY
	s.apply_element = true
	s.element = &"rust"
	var card: CardData = BF.card(&"flick", CardData.Group.ARTS, 2.5, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 2)], [s])
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "ward_1")
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"flick", b.monsters()[0].id))
	assert_true(b.monsters()[0].has_status(&"corroded"))


func test_shovel_from_data_pushes_and_takes_steam() -> void:
	var shovel: CardData = load("res://data/cards/shovel.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([shovel])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var u: Unit = b.heroes()[0]
	BF.face(b, u, "ward_1")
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
	assert_eq(u.ward, 4, "Brace: 4 Ward")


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
	BF.roll(b, b.unit(u.id), &"class_dice")
	BF.act(b, BattleCommand.play(0, u.id, &"hasten", u.id))
	BF.advance_to(b, 92)
	var ready: Array[int] = []
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_READY):
		if ev.key == &"class_dice":
			ready.append(ev.tick)
	assert_eq(ready, [89], "5 s minus 2 s; a test roll lands before tick 0's clock step")


func test_add_die_and_load_change_the_next_roll_only() -> void:
	var add: EffectData = BF.effect(K.ADD_DIE)
	add.group = &"class_dice"
	add.die = BF.die(["force_3"])
	var card: CardData = BF.card(&"add", CardData.Group.ARTS, 3.0, CardData.Target.SELF, 0, [add])
	var cls: ClassData = BF.hero_class([card])
	cls.class_dice = BF.dice_group([], 5.0)
	var b: Battle = BF.make([cls])
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"add", u.id))
	u.hero.group(&"class_dice").remaining = 0
	BF.roll(b, b.unit(u.id), &"class_dice")
	assert_eq(u.hero.tray.size(), 1, "the class group has no dice of its own here")
	assert_eq(u.hero.tray[0].label(), "force_3")
	assert_true(u.hero.group(&"class_dice").extra_dice.is_empty())


func test_flip_and_gift_from_data_card() -> void:
	var odds: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([odds]), BF.hero_class()])
	b.spawn_monster(BF.enemy(30), Vector2i(3, 3))
	var u: Unit = b.heroes()[0]
	var f: Face = BF.face(b, u, "motion_1")
	BF.act(b, BattleCommand.play(0, u.id, &"adjust_the_odds", u.id))
	assert_eq(f.label(), "ward_1", "Flip turns Motion into Ward")
	var gift: EffectData = BF.effect(K.GIFT_FACE, 1)
	var giver: CardData = BF.card(&"gift", CardData.Group.ARTS, 3.0, CardData.Target.ALLY_OR_SELF, 4, [gift])
	var b2: Battle = BF.make([BF.hero_class([giver]), BF.hero_class()])
	b2.spawn_monster(BF.enemy(30), Vector2i(3, 3))
	var a: Unit = b2.heroes()[0]
	var ally: Unit = b2.heroes()[1]
	BF.face(b2, a, "force_2")
	BF.act(b2, BattleCommand.play(0, a.id, &"gift", ally.id))
	assert_eq(a.hero.tray.size(), 0)
	assert_eq(ally.hero.tray.size(), 1)
	assert_eq(ally.hero.tray[0].label(), "force_2")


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
	BF.face(b, u, "motion_1")
	BF.act(b, BattleCommand.play(0, u.id, &"open_the_sluice", -1, Vector2i.ZERO, 0))
	assert_eq(swimmer.hex, Vector2i(4, 0), "pushed 2 with the Motion face")
	assert_eq(walker.hex, Vector2i(3, 0))
	assert_eq(swimmer.hp, 18, "1 damage per hex moved")
	assert_eq(walker.hp, 18)
	assert_eq(b.live_intents_of(walker).size(), 0, "not Canal-born, pushed 2: knocked down")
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
	var bright: int = 0
	for f: Face in u.hero.tray:
		if f.force() >= 2:
			bright += 1
	assert_gte(bright, 1, "a force x2 face for hitting a monster")


func test_amend_the_clause_turns_120_degrees_only_with_a_socket() -> void:
	var amend: CardData = load("res://data/cards/amend_the_clause.tres") as CardData
	for with_ink: bool in [false, true]:
		var b: Battle = BF.make([BF.hero_class([amend])])
		var lamprey: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
		var other: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, -1))
		var u: Unit = b.heroes()[0]
		BF.advance_to(b, 10)
		if with_ink:
			BF.face(b, u, "force_1")
		BF.act(b, BattleCommand.play(0, u.id, &"amend_the_clause", lamprey.id))
		assert_eq(lamprey.has_status(&"exposed"), with_ink)
		BF.advance_to(b, b.bell_ticks + 1)
		assert_eq(other.hp, 22 if with_ink else 30)


func test_flip_mirrors_force_on_its_die() -> void:
	var odds: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([odds])])
	b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var low: Face = BF.face(b, u, "force_1+hook_1")
	low.die = BF.die(["force_1", "force_3"])
	var play: BattleCommand = BattleCommand.play(0, u.id, &"adjust_the_odds", u.id)
	play.face_uids = PackedInt32Array([-1, -1])  # leave the sockets empty: the face stays in the Tray
	BF.act(b, play)
	assert_eq(low.force(), 3, "n Force becomes lo + hi - n")
	assert_eq(low.count(&"hook"), 1, "rares stay")


func test_auto_fill_prefers_a_face_that_also_carries_a_rare() -> void:
	var s2: SocketData = SocketData.new()
	s2.kind = SocketData.Kind.WARD
	var card: CardData = BF.card(&"poke", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(K.DAMAGE, 1)], [s2])
	var b: Battle = BF.make([BF.hero_class([card])])
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var plain: Face = BF.face(b, u, "ward_1")
	var hook: Face = BF.face(b, u, "ward_1+hook_1")
	BF.act(b, BattleCommand.play(0, u.id, &"poke", m.id))
	assert_false(u.hero.tray.has(hook), "the Ward socket takes the face that also carries hook")
	assert_true(u.hero.tray.has(plain))
