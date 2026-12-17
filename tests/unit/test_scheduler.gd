extends GutTest
## Criterion 1: time-based turns, per-slot card cooldowns, dice group
## cooldowns and the monster Bell (core rules 2, 3, 14).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _battle_with_strike(cooldown: float) -> Battle:
	var c: ClassData = BF.hero_class([BF.strike(&"strike", 2, cooldown)])
	var b: Battle = BF.make([c])
	b.spawn_monster(BF.enemy(200), Vector2i(2, 0))
	return b


func _ticks_of(b: Battle, type: BattleEvent.Type, key: StringName = &"") -> Array[int]:
	var out: Array[int] = []
	for e: BattleEvent in BF.events_of(b, type):
		if key == &"" or e.key == key:
			out.append(e.tick)
	return out


func test_bell_rings_every_five_seconds_with_half_bells_between() -> void:
	var b: Battle = _battle_with_strike(3.0)
	var bell: int = b.bell_ticks
	var half: int = b.half_ticks
	assert_eq(bell, 150)
	assert_eq(half, 75)
	BF.advance_to(b, 2 * bell + 1)
	assert_eq(_ticks_of(b, BattleEvent.Type.BELL), [0, bell, 2 * bell])
	assert_eq(_ticks_of(b, BattleEvent.Type.HALF_BELL), [half, bell + half])


func test_bell_length_comes_from_rules_data() -> void:
	var r: RulesData = BF.rules()
	r.bell_seconds = 3.0
	r.half_bell_seconds = 1.5
	var b: Battle = BF.make([BF.hero_class()], 1, null, r)
	b.spawn_monster(BF.enemy(50), Vector2i(3, 0))
	BF.advance_to(b, 181)
	assert_eq(_ticks_of(b, BattleEvent.Type.BELL), [0, 90, 180])


func test_acting_early_leaves_the_card_slot_on_cooldown() -> void:
	# Core rules 14: a 5 s card used 4.5 s after a Bell is back at 9.5 s,
	# too late to answer the next Bell's telegraphs (needs ready by 9.0 s).
	var late: Battle = _battle_with_strike(5.0)
	var hero: Unit = late.heroes()[0]
	var monster: Unit = late.monsters()[0]
	BF.advance_to(late, 135)
	BF.act(late, BattleCommand.play(0, hero.id, &"strike", monster.id))
	BF.advance_to(late, 270)
	assert_false(hero.hero.hand.clocks[0].is_ready(), "not ready by 9.0 s")
	assert_eq(_ticks_of(late, BattleEvent.Type.COOLDOWN_READY, &"slot0"), [], "no ready yet")
	BF.advance_to(late, 286)
	assert_eq(_ticks_of(late, BattleEvent.Type.COOLDOWN_READY, &"slot0"), [285])
	# Acting at 0.8 s brings it back at 5.8 s, inside the next window.
	var early: Battle = _battle_with_strike(5.0)
	BF.advance_to(early, 24)
	BF.act(early, BattleCommand.play(0, early.heroes()[0].id, &"strike", early.monsters()[0].id))
	BF.advance_to(early, 200)
	assert_eq(_ticks_of(early, BattleEvent.Type.COOLDOWN_READY, &"slot0"), [174])


func test_acting_early_leaves_the_dice_group_on_cooldown() -> void:
	var b: Battle = _battle_with_strike(3.0)
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 9)
	BF.act(b, BattleCommand.roll(b.tick, hero.id, &"class_dice"))
	# The cooldown starts once the roll is used.
	var used_at: int = b.tick
	for f: Face in hero.hero.tray.duplicate():
		if f.source_group == &"class_dice":
			b._dice._spend_face(hero, f)
	BF.advance_to(b, 150)
	BF.act(b, BattleCommand.roll(b.tick, hero.id, &"class_dice"))
	var rejected: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_not_null(rejected)
	assert_eq(rejected.detail, "cooldown")
	BF.advance_to(b, 170)
	assert_eq(_ticks_of(b, BattleEvent.Type.COOLDOWN_READY, &"class_dice"), [used_at + 149], "a test spend lands before the tick's clock step")


func test_unused_reload_is_wasted_and_no_charges_are_stored() -> void:
	var b: Battle = _battle_with_strike(3.0)
	var hero: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	BF.act(b, BattleCommand.play(0, hero.id, &"strike", m.id))
	BF.advance_to(b, 180)
	# Ready since tick 90; waiting 3 s stored nothing: one play, then cooldown.
	b.submit(BattleCommand.play(180, hero.id, &"strike", m.id))
	b.submit(BattleCommand.play(180, hero.id, &"strike", m.id))
	b.step()
	assert_eq(BF.events_of(b, BattleEvent.Type.CARD_PLAYED).size(), 2)
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).tick, 180)
	var slot: GroupState = hero.hero.hand.clocks[0]
	assert_eq(slot.idle_ticks, 90, "3 s of idle reload counted as lost")
	BF.advance_to(b, 271)
	assert_eq(_ticks_of(b, BattleEvent.Type.COOLDOWN_READY, &"slot0"), [90, 270], "next ready counts from the late use")
	var r: Dictionary = b.result()
	var row: Dictionary = r["heroes"][0]
	assert_gt(float(row["cooldown_idle_seconds"]), 2.9)


func test_cards_and_dice_have_independent_clocks() -> void:
	var c: ClassData = BF.hero_class([BF.strike(&"a", 2, 3.0), BF.strike(&"b", 2, 5.0)])
	var b: Battle = BF.make([c])
	var m: Unit = b.spawn_monster(BF.enemy(200), Vector2i(2, 0))
	var hero: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, hero.id, &"b", m.id))
	assert_true(hero.hero.hand.clocks[0].is_ready(), "the other slot stays ready")
	assert_false(hero.hero.hand.clocks[1].is_ready())
	assert_true(hero.hero.group(&"class_dice").is_ready(), "dice keep their own timer")
	BF.act(b, BattleCommand.play(0, hero.id, &"a", m.id))
	assert_eq(BF.events_of(b, BattleEvent.Type.CARD_PLAYED).size(), 2)


func test_monsters_act_only_on_the_bell() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	var full: int = hero.max_hp
	BF.advance_to(b, b.bell_ticks)
	assert_eq(hero.hp, full, "no damage during the window")
	b.step()
	assert_eq(hero.hp, full - 3, "hit on the Bell tick")
	assert_eq(BF.last_of(b, BattleEvent.Type.DAMAGE).tick, b.bell_ticks)


func test_heroes_act_on_any_tick_and_before_the_bell() -> void:
	var c: ClassData = BF.hero_class([BF.strike(&"strike", 20, 3.0, 1)])
	var b: Battle = BF.make([c])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, b.bell_ticks)
	# Kill it on the Bell tick itself: hero actions resolve first, so the hit never lands.
	BF.act(b, BattleCommand.play(0, hero.id, &"strike", m.id))
	assert_false(m.alive)
	assert_eq(hero.hp, hero.max_hp)


func test_played_slot_draws_again_when_its_cooldown_ends() -> void:
	var a: CardData = BF.strike(&"a", 1, 3.0)
	var c: ClassData = BF.hero_class([], [a, BF.strike(&"b", 1, 3.0)], 1)
	var b: Battle = BF.make([c])
	var m: Unit = b.spawn_monster(BF.enemy(200), Vector2i(2, 0))
	var hero: Unit = b.heroes()[0]
	var first: CardData = hero.hero.hand.slots[0]
	BF.act(b, BattleCommand.play(0, hero.id, first.id, m.id))
	assert_null(hero.hero.hand.slots[0], "slot empty while locked")
	BF.advance_to(b, 90)
	assert_null(hero.hero.hand.slots[0])
	b.step()
	assert_not_null(hero.hero.hand.slots[0], "drawn when the slot unlocks")
	assert_eq(BF.last_of(b, BattleEvent.Type.CARD_DRAWN).tick, 90)
