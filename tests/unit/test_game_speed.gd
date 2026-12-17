extends GutTest
## Game speed (docs/design/game-speed.md) and auto-rolling dice (core rules 4.3).

const BF := preload("res://tests/helpers/battle_fixture.gd")
var _steps: PackedInt32Array = PackedInt32Array([100, 85, 72, 61, 52, 44, 38, 32, 27, 23, 20])


func _battle(r: RulesData = null) -> Battle:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"strike", 2, 4.0)])], 1, null, r)
	b.spawn_monster(BF.enemy(100, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	return b


# --- Steps and votes --------------------------------------------------------

func test_live_rules_carry_the_geometric_steps() -> void:
	var r: RulesData = BF.auto_rules()
	assert_eq(r.game_speed_steps, _steps)
	assert_eq(r.speed_vote_cooldown_seconds, 60.0)
	for i: int in range(1, _steps.size()):
		var ratio: float = float(_steps[i]) / float(_steps[i - 1])
		assert_between(ratio, 0.83, 0.88, "each step is about 15% slower than the last")


func test_slower_and_faster_stop_at_the_ends() -> void:
	assert_eq(GameSpeed.slower(_steps, 100), 85)
	assert_eq(GameSpeed.slower(_steps, 20), 20, "20% is the floor")
	assert_eq(GameSpeed.faster(_steps, 20), 23)
	assert_eq(GameSpeed.faster(_steps, 100), 100)


func test_lobby_vote_is_the_median_rounded_towards_slower() -> void:
	var odd: Array[int] = [100, 61, 85]
	assert_eq(GameSpeed.lobby_result(_steps, odd), 85)
	var even_next: Array[int] = [100, 85]
	assert_eq(GameSpeed.lobby_result(_steps, even_next), 85, "a tie between neighbours takes the slower")
	var even_gap: Array[int] = [100, 61]
	assert_eq(GameSpeed.lobby_result(_steps, even_gap), 72, "midpoint of positions 0 and 3, rounded up")
	var six: Array[int] = [100, 100, 100, 52, 20, 20]
	assert_eq(GameSpeed.lobby_result(_steps, six), 72, "middle pair 100 and 52: positions 0 and 4 give 2")
	var solo: Array[int] = [44]
	assert_eq(GameSpeed.lobby_result(_steps, solo), 44)
	var none: Array[int] = [50]
	assert_eq(GameSpeed.lobby_result(_steps, none), 100, "votes off the step list are ignored")


func test_mid_game_vote_needs_a_strict_majority_of_players() -> void:
	assert_true(GameSpeed.vote_passes(1, 1))
	assert_false(GameSpeed.vote_passes(1, 2), "ties fail")
	assert_true(GameSpeed.vote_passes(2, 3))
	assert_false(GameSpeed.vote_passes(3, 6))
	assert_true(GameSpeed.vote_passes(4, 6))


func test_one_vote_call_per_player_per_minute() -> void:
	assert_true(GameSpeed.can_call_vote(-1.0, 5.0, 60.0))
	assert_false(GameSpeed.can_call_vote(10.0, 69.0, 60.0))
	assert_true(GameSpeed.can_call_vote(10.0, 70.0, 60.0))


# --- The speed command ------------------------------------------------------

func test_immediate_speed_change_applies_at_once_even_while_paused() -> void:
	var b: Battle = _battle()
	b.submit(BattleCommand.pause_by(0))
	b.submit(BattleCommand.set_speed(0, 61, true))
	assert_eq(b.speed_percent, 61)
	assert_eq(BF.last_of(b, BattleEvent.Type.SPEED_CHANGED).amount, 61)


func test_voted_speed_change_waits_for_the_next_bell() -> void:
	var b: Battle = _battle()
	BF.advance_to(b, 10)
	b.submit(BattleCommand.set_speed(0, 52, false))
	assert_eq(b.speed_percent, 100)
	assert_eq(b.pending_speed_percent, 52)
	BF.advance_to(b, b.next_bell_tick)
	assert_eq(b.speed_percent, 100, "not yet: the Bell tick has not run")
	b.step()
	assert_eq(b.speed_percent, 52)
	assert_eq(b.pending_speed_percent, 0)


func test_only_the_host_sets_speed_and_only_to_a_step() -> void:
	var b: Battle = _battle()
	b.submit(BattleCommand.set_speed(1, 85, true))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not host")
	b.submit(BattleCommand.set_speed(0, 50, true))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not a speed step")
	assert_eq(b.speed_percent, 100)
	assert_eq(b.check_command(BattleCommand.set_speed(0, 20, false)), "")


func test_setup_speed_starts_the_fight_at_that_step() -> void:
	var s: BattleSetup = BF.setup([BF.hero_class([BF.strike()])])
	s.speed_percent = 44
	assert_eq(Battle.new(s).speed_percent, 44)


func test_speed_never_changes_what_the_simulation_does() -> void:
	var results: Array[Dictionary] = []
	for pct: int in [100, 20]:
		var s: BattleSetup = BF.setup([BF.hero_class([BF.strike()])], 7, null, BF.auto_rules())
		s.speed_percent = pct
		var b: Battle = Battle.new(s)
		b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
		var bot: BotPolicy = BotPolicy.new(s.rules, "asap")
		while not b.ended:
			for c: BattleCommand in bot.decide(b):
				b.submit(c)
			b.step()
		var r: Dictionary = b.result()
		results.append({"ticks": b.tick, "outcome": b.outcome, "events": b.events.size(), "hp": r["heroes"][0]["damage_taken"]})
	assert_eq(results[0], results[1], "ticks are ticks: speed only changes how fast they arrive")


func test_session_feeds_fewer_ticks_per_real_second_when_slower() -> void:
	var c: ClassData = load("res://data/classes/stoker.tres") as ClassData
	var full: FightSession = FightSession.create(c, 3)
	var slow: FightSession = FightSession.create(c, 3)
	assert_eq(slow.set_speed(52), "")
	var n_full: int = 0
	var n_slow: int = 0
	for i: int in 60:
		n_full += full.advance(1.0 / 60.0)
		n_slow += slow.advance(1.0 / 60.0)
	assert_between(n_full, 29, 30, "one real second at 100% is 30 ticks")
	assert_between(n_slow, 15, 16, "one real second at 52% is about 15.6 ticks")


func test_game_speed_conversions_round_trip() -> void:
	assert_almost_eq(GameSpeed.sim_seconds(10.0, 52), 5.2, 0.0001)
	assert_almost_eq(GameSpeed.real_seconds(4.0, 20), 20.0, 0.0001, "a 4 s Bell lasts 20 real seconds at 20%")


# --- Auto-roll --------------------------------------------------------------

func test_dice_roll_themselves_when_their_cooldown_ends() -> void:
	var b: Battle = _battle(BF.auto_rules())
	var hero: Unit = b.heroes()[0]
	b.step()
	var rolls: Array[BattleEvent] = BF.events_of(b, BattleEvent.Type.DICE_ROLLED)
	assert_eq(rolls.size(), 2, "both groups roll on the first tick")
	assert_false(hero.hero.group(&"class_dice").is_ready())
	for f: Face in hero.hero.tray.duplicate():
		if f.source_group == &"class_dice":
			b._dice._spend_face(hero, f)
	var cd: int = b.rules.seconds_to_ticks(hero.hero.dice_group_data(&"class_dice").cooldown_seconds)
	BF.advance_to(b, b.tick + cd - 1)
	assert_eq(BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size(), 2, "nothing rolls while the class dice cool down and the Satchel's faces sit in the Tray")
	b.step()
	var after: Array[BattleEvent] = BF.events_of(b, BattleEvent.Type.DICE_ROLLED)
	assert_eq(after.size(), 3, "the class group rolls on the tick it is ready")
	assert_eq(after[2].key, &"class_dice")


func test_roll_command_is_refused_when_dice_roll_themselves() -> void:
	var b: Battle = _battle(BF.auto_rules())
	var hero: Unit = b.heroes()[0]
	var cmd: BattleCommand = BattleCommand.roll(0, hero.id, &"class_dice")
	assert_eq(b.check_command(cmd), "dice roll themselves")
	b.submit(cmd)
	b.step()
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "dice roll themselves")


func test_live_rules_auto_roll() -> void:
	assert_true((load(BF.RULES_PATH) as RulesData).auto_roll_dice)


func test_steady_clock_runs_on_top_of_the_chosen_speed() -> void:
	var setup: BattleSetup = BattleSetup.new()
	setup.rules = BF.rules()
	setup.encounter = load("res://data/encounters/standard.tres") as EncounterData
	setup.add_hero(load("res://data/classes/stoker.tres") as ClassData)
	setup.modifiers.append(load("res://data/modifiers/steady_clock.tres") as ModifierData)
	setup.speed_percent = 52
	var b: Battle = Battle.new(setup)
	assert_eq(b.modifier_speed_percent, 80)
	assert_almost_eq(b.effective_speed_percent(), 41.6, 0.001, "52% x 80%")
