extends GutTest
## Pausable master clock: pause freezes every timer; only the host may pause;
## resume runs a countdown before the clock moves (core rules 2.1).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _battle() -> Battle:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 2, 4.0)])])
	b.spawn_monster(BF.enemy(100, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	return b


func test_pause_freezes_cooldowns_telegraphs_and_tray() -> void:
	var b: Battle = _battle()
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 30)
	BF.act(b, BattleCommand.play(0, hero.id, &"strike", b.monsters()[0].id))
	BF.act(b, BattleCommand.roll(0, hero.id, &"class_dice"))
	var slot_left: int = hero.hero.hand.clocks[0].remaining
	var dice_left: int = hero.hero.group(&"class_dice").remaining
	var due: int = b.intent_due_tick(b.intents[0])
	var face_expiry: int = hero.hero.tray[0].expires_tick
	var t: int = b.tick
	b.submit(BattleCommand.pause_by(0))
	assert_true(b.clock.paused)
	for i: int in 300:
		b.step()
	assert_eq(b.tick, t, "no game time passes while paused")
	assert_eq(hero.hero.hand.clocks[0].remaining, slot_left)
	assert_eq(hero.hero.group(&"class_dice").remaining, dice_left)
	assert_eq(b.intent_due_tick(b.intents[0]), due)
	assert_eq(hero.hero.tray[0].expires_tick, face_expiry)
	assert_eq(hero.hp, hero.max_hp, "the telegraph did not resolve")


func test_commands_are_rejected_while_paused() -> void:
	var b: Battle = _battle()
	BF.advance_to(b, 10)
	b.submit(BattleCommand.pause_by(0))
	b.submit(BattleCommand.roll(b.tick, b.heroes()[0].id, &"class_dice"))
	var rej: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_not_null(rej)
	assert_eq(rej.detail, "paused")
	assert_true(b.heroes()[0].hero.group(&"class_dice").is_ready())


func test_only_the_host_may_pause_or_resume() -> void:
	var b: Battle = _battle()
	b.submit(BattleCommand.pause_by(1))
	assert_false(b.clock.paused)
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not host")
	b.submit(BattleCommand.pause_by(0))
	b.submit(BattleCommand.pause_by(1, true))
	assert_true(b.clock.paused)
	assert_eq(BF.events_of(b, BattleEvent.Type.RESUME_COUNTDOWN).size(), 0)


func test_resume_waits_out_a_one_second_countdown() -> void:
	var b: Battle = _battle()
	BF.advance_to(b, 50)
	b.submit(BattleCommand.pause_by(0))
	b.step()
	b.submit(BattleCommand.pause_by(0, true))
	for i: int in 29:
		b.step()
	assert_true(b.clock.paused, "still counting down")
	assert_eq(b.tick, 50)
	b.step()
	assert_false(b.clock.paused)
	assert_eq(BF.events_of(b, BattleEvent.Type.RESUMED).size(), 1)
	b.step()
	assert_eq(b.tick, 51)


func _play_out(pause_at: int, pause_steps: int) -> Battle:
	var s: BattleSetup = BattleSetup.new()
	s.rules = BF.rules()
	s.encounter = load("res://data/encounters/standard.tres") as EncounterData
	s.rng_seed = 99
	s.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	var b: Battle = Battle.new(s)
	var bot: BotPolicy = BotPolicy.new(s.rules)
	var paused_once: bool = false
	var guard: int = 0
	while not b.ended and guard < 20000:
		guard += 1
		if not paused_once and b.tick == pause_at:
			paused_once = true
			b.submit(BattleCommand.pause_by(0))
			for i: int in pause_steps:
				b.step()
			b.submit(BattleCommand.pause_by(0, true))
			continue
		if not b.clock.paused:
			for c: BattleCommand in bot.decide(b):
				b.submit(c)
		b.step()
	return b


func _without_pause_events(b: Battle) -> Array:
	var skip: Array[String] = ["paused", "resume_countdown", "resumed"]
	return b.event_log().filter(func(d: Dictionary) -> bool: return not skip.has(String(d["type"])))


func test_paused_fight_ends_exactly_like_an_unpaused_one() -> void:
	var plain: Battle = _play_out(-1, 0)
	var paused: Battle = _play_out(500, 400)
	assert_true(paused.paused_steps >= 430)
	assert_eq(paused.result(), plain.result())
	assert_eq(_without_pause_events(paused), _without_pause_events(plain))
