extends GutTest
## Dread intents, Stagger, Brace and the Leviathan Surge (core rules 6.4,
## 12.1); Riposte and Barnacle guards (core rules 6.5).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


func _dread(damage: int = 9) -> IntentData:
	var i: IntentData = BF.intent(FLOWER, damage, IntentData.Speed.SLOW, IntentData.Anchor.MARKED, 3)
	i.id = &"test_dread"
	i.dread = true
	i.centre_on_hero = true
	return i


func _guard(kind: GuardData.Kind, shell: int = 0, when: GuardData.When = GuardData.When.NO_HERO_IN_REACH) -> GuardData:
	var g: GuardData = GuardData.new()
	g.id = &"test_guard"
	g.kind = kind
	g.shell = shell
	g.when = when
	return g


func _guarded(hp: int, g: GuardData, data: IntentData = null) -> EnemyData:
	var e: EnemyData = BF.enemy(hp, data)
	e.guards = [g]
	return e


func _shove(push: int = 1) -> CardData:
	var c: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(EffectData.Kind.PUSH, push)])
	return c


# --- Dread --------------------------------------------------------------------

func test_dread_intent_telegraphs_slow_and_staggers_on_resolve() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike()])])
	b.spawn_monster(BF.enemy(30, _dread()), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	var started: BattleEvent = BF.last_of(b, T.TELEGRAPH_STARTED)
	assert_string_contains(started.detail, "dread")
	assert_eq(started.hexes.size(), 7, "7-hex flower")
	assert_true(started.hexes.has(u.hex), "centred on the hero")
	assert_eq(b.dread_on(u).size(), 1)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	var resolved: BattleEvent = BF.last_of(b, T.TELEGRAPH_RESOLVED)
	assert_eq(resolved.tick, 2 * b.bell_ticks, "Slow: 10 s of warning")
	assert_eq(resolved.detail, "dread")
	assert_eq(u.hp, u.max_hp - 9)
	var st: BattleEvent = BF.last_of(b, T.STAGGERED)
	assert_not_null(st, "an unbraced hero is Staggered")
	assert_eq(st.target, u.id)
	assert_eq(u.hero.staggered, 1)
	assert_false(u.hero.hand.clocks[0].is_ready(), "a ready slot locks")
	assert_eq(u.hero.hand.clocks[0].remaining, 60 * GroupState.SCALE, "for 2 s")
	assert_not_null(u.hero.hand.slots[0], "and keeps its card")


func test_stagger_adds_time_to_locked_slots_and_dice() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike()])])
	var m: Unit = b.spawn_monster(BF.enemy(30, _dread()), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 2 * b.bell_ticks - 40)
	BF.act(b, BattleCommand.play(0, u.id, &"strike", m.id))
	BF.act(b, BattleCommand.roll(0, u.id, &"class_dice"))
	var slot_before: int = u.hero.hand.clocks[0].remaining
	var dice_before: int = u.hero.group(&"class_dice").remaining
	BF.advance_to(b, 2 * b.bell_ticks)
	b.step()
	var per_tick: int = GroupState.SCALE
	assert_eq(u.hero.hand.clocks[0].remaining, slot_before - 39 * per_tick + 60 * per_tick, "+2 s on a locked slot")
	assert_eq(u.hero.group(&"class_dice").remaining, dice_before - 39 * per_tick + 60 * per_tick, "+2 s on dice on cooldown")


func test_brace_halves_dread_damage_and_prevents_stagger() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike()])])
	b.spawn_monster(BF.enemy(30, _dread()), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 2 * b.bell_ticks - 40)
	u.ward = 4
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp, "9 halved to 4, all absorbed by the 4 Ward")
	assert_not_null(BF.last_of(b, T.BRACED))
	assert_null(BF.last_of(b, T.STAGGERED), "braced: no Stagger")
	assert_true(u.hero.hand.clocks[0].is_ready())


func test_three_ward_does_not_brace() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(30, _dread()), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 2 * b.bell_ticks - 40)
	u.ward = 3
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(u.hp, u.max_hp - 6)
	assert_null(BF.last_of(b, T.BRACED))
	assert_not_null(BF.last_of(b, T.STAGGERED))


func test_brace_card_braces() -> void:
	var brace: CardData = load("res://data/cards/brace.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([brace])])
	b.spawn_monster(BF.enemy(30, _dread(10)), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 2 * b.bell_ticks - 40)
	BF.act(b, BattleCommand.play(0, u.id, &"brace", u.id))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	# Brace's 4 Ward is played inside the Dread telegraph, so Answer makes it 5.
	assert_eq(u.hp, u.max_hp, "10 halved to 5, all absorbed by Ward 5")
	assert_null(BF.last_of(b, T.STAGGERED))


func test_a_hero_is_targeted_by_one_dread_intent_at_a_time() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(30, _dread()), Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30, _dread()), Vector2i(-2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_eq(BF.events_of(b, T.TELEGRAPH_STARTED).size(), 1, "the second Dread source waits")
	assert_eq(b.dread_on(u).size(), 1)


func test_dredger_dredges_then_starts_another_routine() -> void:
	var dredger: EnemyData = load("res://data/enemies/dredger.tres") as EnemyData
	assert_eq(dredger.guard(GuardData.Kind.BARNACLE).shell, 4)
	assert_eq(dredger.routines.size(), 3)
	assert_eq(dredger.routines[0].id, &"dredger_dredge")
	var b: Battle = BF.make([BF.hero_class()])
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(3, 0))
	var m: Unit = b.spawn_monster(dredger, Vector2i(0, 0))
	m.move = 0
	m.routine = dredger.routines[0]
	m.routine_step = 0
	assert_eq(m.shell, 4)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	var ids: Array[StringName] = []
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_STARTED):
		ids.append(e.key)
	assert_eq(ids, [&"dredger_rake", &"dredger_undertow"] as Array[StringName], "Rake, then Undertow")
	BF.advance_to(b, 4 * b.bell_ticks + 1)
	ids.clear()
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_STARTED):
		ids.append(e.key)
	var openers: Array[StringName] = [&"dredger_rake", &"dredger_undertow", &"dredger_scoop"]
	assert_true(openers.has(ids[2]), "the next Bell starts another routine")


func test_leviathan_surge_from_fathom_one() -> void:
	for fathom: int in [0, 1]:
		var s: BattleSetup = BF.setup([BF.hero_class()], 1, null, BF.legacy_rules())
		s.fathom = fathom
		var b: Battle = Battle.new(s)
		b.spawn_monster(BF.enemy(200), Vector2i(4, 0))
		var u: Unit = b.heroes()[0]
		BF.advance_to(b, 6 * b.bell_ticks + 1)
		var surge: Array[Intent] = b.dread_on(u)
		if fathom == 0:
			assert_true(surge.is_empty(), "no Surge at Fathom 0")
			continue
		assert_eq(surge.size(), 1, "Bell 6: the canal declares on the hero")
		assert_true(surge[0].canal)
		assert_eq(surge[0].damage, 8)
		BF.advance_to(b, 8 * b.bell_ticks + 1)
		assert_eq(u.hp, u.max_hp - 8, "resolves 2 Bells later")
		assert_not_null(BF.last_of(b, T.STAGGERED))


# --- Riposte -----------------------------------------------------------------

func test_riposte_when_no_hero_in_reach_parries_cards() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 3, 3.0, 4)])])
	var m: Unit = b.spawn_monster(_guarded(20, _guard(GuardData.Kind.RIPOSTE), BF.intent([Vector2i(1, 0)], 5)), Vector2i(4, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_not_null(BF.last_of(b, T.RIPOSTE_RAISED), "no hero in reach: Riposte instead of an intent")
	assert_true(b.live_intents_of(m).is_empty())
	BF.act(b, BattleCommand.play(0, u.id, &"strike", m.id))
	assert_eq(m.hp, 20, "parried: no damage")
	assert_eq(u.hp, u.max_hp - 2, "the hitter takes 2")
	assert_not_null(BF.last_of(b, T.PARRIED))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_not_null(BF.last_of(b, T.RIPOSTE_ENDED), "lasts until the next Bell")


func test_riposte_does_not_stop_pushes() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()])])
	var m: Unit = b.spawn_monster(_guarded(20, _guard(GuardData.Kind.RIPOSTE), BF.intent([Vector2i(1, 0)], 5)), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_not_null(m.riposte)
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(m.hex, Vector2i(4, 0), "pushed 1 even while parrying")
	assert_eq(u.hp, u.max_hp - 2)


func test_monster_intents_still_hurt_a_riposting_monster() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(_guarded(20, _guard(GuardData.Kind.RIPOSTE), BF.intent([Vector2i(1, 0)], 5)), Vector2i(4, 0))
	BF.advance_to(b, 1)
	b._deal_damage(null, m, 3, -1, false, &"canal")
	assert_eq(m.hp, 17)


func test_riposte_after_snap() -> void:
	var e: EnemyData = _guarded(30, _guard(GuardData.Kind.RIPOSTE, 0, GuardData.When.AFTER_SNAP), BF.intent([Vector2i(1, 0)], 6, IntentData.Speed.SLOW))
	e.elite = true
	e.snap_intent = BF.intent([Vector2i(1, 0)], 5, IntentData.Speed.SNAP)
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(e, Vector2i(1, 0))
	BF.advance_to(b, b.half_ticks + 1)
	assert_null(m.riposte, "Snap resolves on the half-Bell")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_not_null(m.riposte, "Riposte at the Bell after the Snap")
	assert_true(b.live_intents_of(m).is_empty())


# --- Barnacle ----------------------------------------------------------------

func test_barnacle_absorbs_and_reflects_small_hits() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 2)])])
	var m: Unit = b.spawn_monster(_guarded(14, _guard(GuardData.Kind.BARNACLE, 3)), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	assert_eq(m.shell, 3)
	BF.act(b, BattleCommand.play(0, u.id, &"strike", m.id))
	assert_eq(m.hp, 14)
	assert_eq(m.shell, 1)
	assert_eq(u.hp, u.max_hp - 1, "fully absorbed: 1 reflected")
	BF.advance_to(b, 100)
	BF.act(b, BattleCommand.play(0, u.id, &"strike", m.id))
	assert_eq(m.shell, 0, "the shell is gone")
	assert_eq(m.hp, 13, "1 absorbed, 1 through")
	assert_eq(u.hp, u.max_hp - 1, "not fully absorbed: no reflection")
	assert_not_null(BF.last_of(b, T.SHELL_BROKEN))


func test_barnacle_breaks_on_a_big_hit() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 4)])])
	var m: Unit = b.spawn_monster(_guarded(16, _guard(GuardData.Kind.BARNACLE, 4)), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"strike", m.id))
	assert_eq(m.shell, 0, "4 damage breaks the whole shell")
	assert_eq(m.hp, 12, "and goes through in full")
	assert_eq(u.hp, u.max_hp)


func test_barnacle_breaks_on_a_push() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()])])
	var m: Unit = b.spawn_monster(_guarded(14, _guard(GuardData.Kind.BARNACLE, 3)), Vector2i(2, 0))
	var u: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(m.shell, 0)
	assert_eq(BF.last_of(b, T.SHELL_BROKEN).key, &"push")


# --- Bots --------------------------------------------------------------------

func test_batch_bot_never_hits_riposte_but_asap_does() -> void:
	for mode: String in ["batch", "asap"]:
		var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 3, 3.0, 4)])])
		var m: Unit = b.spawn_monster(_guarded(20, _guard(GuardData.Kind.RIPOSTE), BF.intent([Vector2i(1, 0)], 5)), Vector2i(4, 0))
		BF.advance_to(b, 1)
		assert_not_null(m.riposte)
		var bot: BotPolicy = BotPolicy.new(b.rules, mode)
		var plays: int = 0
		for cmd: BattleCommand in bot.decide(b):
			if cmd.type == BattleCommand.Type.PLAY_CARD:
				plays += 1
		assert_eq(plays, 0 if mode == "batch" else 1, mode)


func test_a_move_that_hits_riposte_is_parried() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	var m: Unit = b.spawn_monster(_guarded(30, _guard(GuardData.Kind.RIPOSTE)), Vector2i(1, 0))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	u.hero.tray.clear()
	u.hero.gauge = 5
	b._raise_riposte(m, m.enemy.guards[0])
	var hp: int = u.hp
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(3, 0)))
	assert_eq(u.hex, Vector2i(3, 0), "Steam Dash still goes through")
	assert_eq(m.hp, 30, "parried: no damage")
	assert_eq(m.stacks(&"pressure"), 0, "and no status")
	assert_eq(u.hp, hp - 2, "the Stoker takes 2")
