extends GutTest
## The Bellringer, Affineur and Scrap Shepherd deck cards that came in with
## their class pages (docs/classes/bellringer.md, affineur.md,
## scrap-shepherd.md): one test or more per new effect or engine mechanic,
## through the real card data.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero at (0, 0) holding `cards` as keepsakes, at tick 1, with a far
## monster to keep the fight running.
func _battle(cards: Array[CardData], heroes: int = 1, ally_cards: Array[CardData] = []) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		var held: Array[CardData] = ally_cards
		if i == 0:
			held = cards
		classes.append(BF.hero_class(held, [], 0, null, 30))
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	return b


func _run_seconds(b: Battle, seconds: float) -> void:
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(seconds))


func _play(b: Battle, u: Unit, card: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, faces: Array[Face] = [], dir: int = 0) -> void:
	var cmd: BattleCommand = BattleCommand.play(0, u.id, card, target, hex, dir)
	var uids: PackedInt32Array = PackedInt32Array()
	for f: Face in faces:
		uids.append(f.uid)
	cmd.face_uids = uids
	BF.act(b, cmd)


## A summon of `u` placed by its keepsake card on `hex` (adjacent to `u`).
func _summon(b: Battle, u: Unit, card: StringName, hex: Vector2i) -> Unit:
	_play(b, u, card, -1, hex)
	var v: Unit = b.board.unit_at(hex)
	assert_not_null(v, "%s placed on %s" % [card, hex])
	return v


# --- Bellringer ----------------------------------------------------------------

func test_plain_hunt_rings_the_picks_in_order_1_2_3() -> void:
	var b: Battle = _battle([_card("plain_hunt")])
	var u: Unit = b.heroes()[0]
	var m1: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var m2: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, 2))
	var m3: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-2, 0))
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"plain_hunt", m1.id)
	cmd.target_ids = PackedInt32Array([m1.id, m2.id, m3.id])
	BF.act(b, cmd)
	assert_eq(30 - m1.hp, 1, "first rung takes 1")
	assert_eq(30 - m2.hp, 2, "second takes 2")
	assert_eq(30 - m3.hp, 3, "third takes 3")
	assert_false(m1.has_status(&"exposed"))
	assert_true(m3.has_status(&"exposed"), "the last one rung is Exposed")


func test_plain_hunt_fills_missing_picks_with_the_nearest_monsters_ahead() -> void:
	var b: Battle = _battle([_card("plain_hunt")])
	var u: Unit = b.heroes()[0]
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var picked: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"plain_hunt", picked.id))
	assert_eq(30 - near.hp, 1, "the nearest other monster in range is rung first")
	assert_eq(30 - picked.hp, 2, "the pick is rung last; the order counts from 1")


func test_plain_hunt_rejects_a_hero() -> void:
	var b: Battle = _battle([_card("plain_hunt")], 2)
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"plain_hunt", b.heroes()[1].id))
	assert_not_null(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED))


func test_passing_bell_deals_1_and_knell_2() -> void:
	var b: Battle = _battle([_card("passing_bell")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"passing_bell", m.id))
	assert_eq(30 - m.hp, 1)
	assert_eq(m.stacks(&"knell"), 2)


func test_count_the_changes_hastens_the_longest_locked_slot_at_each_bell() -> void:
	var b: Battle = _battle([_card("count_the_changes"), _card("passing_bell")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"count_the_changes")
	var clocks: Array[GroupState] = u.hero.hand.clocks
	var longest: GroupState = clocks[0]
	var other: GroupState = clocks[1]
	other.start(b.rules.seconds_to_ticks(9.0), b.tick)
	BF.advance_to(b, b.next_bell_tick)
	var before_long: int = longest.remaining
	var before_other: int = other.remaining
	b.step()
	var cut: int = b.rules.seconds_to_ticks(1.5) * GroupState.SCALE
	assert_eq(longest.remaining, before_long - GroupState.SCALE - cut, "the longest lock loses 1.5 s at the Bell")
	assert_eq(other.remaining, before_other - GroupState.SCALE, "the other slot only ticks")


func test_count_the_changes_ward_reaches_every_hero_within_3() -> void:
	var b: Battle = _battle([_card("count_the_changes")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	assert_lt(HexCoord.distance_v(u.hex, ally.hex), 4, "fixture puts the ally within 3")
	_play(b, u, &"count_the_changes", -1, Vector2i.ZERO, [BF.face(b, u, "ward_1")])
	assert_eq(u.ward, 3)
	assert_eq(ally.ward, 3)


func test_wake_up_chime_hastens_the_allys_locked_slots_when_it_rings() -> void:
	var b: Battle = _battle([_card("wake_up_chime")], 2, [_card("passing_bell")])
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var clock: GroupState = ally.hero.hand.clocks[0]
	clock.start(b.rules.seconds_to_ticks(20.0), b.tick)
	_play(b, u, &"wake_up_chime", ally.id)
	var start: int = clock.remaining
	_run_seconds(b, 3.0)
	var ticked: int = b.rules.seconds_to_ticks(3.0) * GroupState.SCALE
	assert_lt(clock.remaining, start - ticked, "the Chime took time off the ally's locked slot")


func test_cracked_bell_peals_on_everything_within_2_of_her() -> void:
	var b: Battle = _battle([_card("cracked_bell")], 2)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	var hp: int = u.hp
	_play(b, u, &"cracked_bell")
	assert_eq(m.hp, 30, "nothing until the Fuse ends")
	_run_seconds(b, 3.1)
	assert_eq(30 - m.hp, 3)
	assert_eq(far.hp, 30, "out of reach")
	assert_lt(u.hp, hp, "she is in her own peal")


func test_clapper_swing_pushes_and_exposes() -> void:
	var b: Battle = _battle([_card("clapper_swing")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"clapper_swing", m.id))
	assert_eq(30 - m.hp, 2)
	assert_eq(m.hex, Vector2i(2, 0), "pushed 1")
	assert_true(m.has_status(&"exposed"))


# --- Affineur ------------------------------------------------------------------

func test_bowl_needs_an_adjacent_wheel() -> void:
	var b: Battle = _battle([_card("bowl")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"bowl"))
	var rej: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_not_null(rej)
	assert_string_contains(String(rej.detail), "cheese_wheel")


func test_bowl_rolls_the_wheel_away_and_hits_for_4_plus_hexes() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel"), _card("bowl")])
	var u: Unit = b.heroes()[0]
	var w: Unit = _summon(b, u, &"roll_out_a_wheel", Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"bowl"))
	assert_eq(w.hex, Vector2i(3, 0), "rolled 2 hexes into the monster")
	assert_eq(30 - m.hp, 6, "4 + 2 hexes travelled")
	assert_true(m.has_status(&"curdled"))


func test_turn_the_wheels_rolls_every_wheel_the_chosen_way() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel"), _card("turn_the_wheels")])
	var u: Unit = b.heroes()[0]
	var w: Unit = _summon(b, u, &"roll_out_a_wheel", Vector2i(0, 1))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 1))
	_play(b, u, &"turn_the_wheels", -1, Vector2i.ZERO, [], 0)
	assert_eq(w.hex, Vector2i(0, 1), "a wheel that strikes at once stays put")
	assert_eq(30 - m.hp, 2)
	assert_true(m.has_status(&"curdled"))


func test_grater_shaves_the_wheel_and_hits_everything_beside_it() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel"), _card("grater")])
	var u: Unit = b.heroes()[0]
	var w: Unit = _summon(b, u, &"roll_out_a_wheel", Vector2i(1, 0))
	var wheel_hp: int = w.hp
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var hp: int = u.hp
	BF.act(b, BattleCommand.play(0, u.id, &"grater"))
	assert_eq(wheel_hp - w.hp, 2, "the wheel loses 2 HP")
	assert_eq(30 - m.hp, 2)
	assert_true(m.has_status(&"curdled"))
	assert_eq(hp - u.hp, 2, "she stands beside the wheel: allies included")


func test_pungent_rind_taunts_monsters_within_2_at_the_bell() -> void:
	var b: Battle = _battle([_card("pungent_rind")])
	var u: Unit = b.heroes()[0]
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, 4))
	_play(b, u, &"pungent_rind")
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(b._effects.taunter_for(near), u)
	assert_null(b._effects.taunter_for(far))


func test_rind_wrap_sets_rind_and_immovability_after_its_fuse() -> void:
	var b: Battle = _battle([_card("rind_wrap")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	_play(b, u, &"rind_wrap", ally.id)
	assert_eq(ally.rind, 0, "nothing until it sets")
	_run_seconds(b, 3.1)
	assert_eq(ally.rind, 4)
	assert_true(ally.has_status(&"rind_wrap"), "wrapped until the next Bell")
	assert_true(ally.immovable(), "cannot be pushed or pulled")


func test_washed_rind_parcel_bursts_4_on_the_unit_and_1_beside_it() -> void:
	var b: Battle = _battle([_card("washed_rind_parcel")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var beside: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"washed_rind_parcel", m.id))
	_run_seconds(b, 4.1)
	assert_eq(30 - m.hp, 4)
	assert_eq(30 - beside.hp, 1)
	assert_true(m.has_status(&"curdled"))
	assert_true(beside.has_status(&"curdled"))


func test_cheese_iron_needs_a_straight_line() -> void:
	var b: Battle = _battle([_card("cheese_iron")])
	var u: Unit = b.heroes()[0]
	var off: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 1))
	BF.act(b, BattleCommand.play(0, u.id, &"cheese_iron", off.id))
	assert_not_null(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED))
	assert_eq(off.hp, 30)


func test_brine_wash_heals_a_wheel_4() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel"), _card("brine_wash")])
	var u: Unit = b.heroes()[0]
	var w: Unit = _summon(b, u, &"roll_out_a_wheel", Vector2i(1, 0))
	w.hp -= 5
	var before: int = w.hp
	BF.act(b, BattleCommand.play(0, u.id, &"brine_wash", w.id))
	assert_eq(w.hp - before, 4)


# --- Scrap Shepherd ------------------------------------------------------------

func test_lamb_in_a_crate_springs_a_3_hp_lamb_and_hits_monsters_beside_it() -> void:
	var b: Battle = _battle([_card("lamb_in_a_crate")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	_play(b, u, &"lamb_in_a_crate", -1, Vector2i(2, 0), [BF.face(b, u, "motion_1")])
	assert_null(b.board.unit_at(Vector2i(2, 0)), "nothing until the Fuse ends")
	_run_seconds(b, 3.1)
	var lamb: Unit = b.board.unit_at(Vector2i(2, 0))
	assert_not_null(lamb)
	assert_eq(lamb.max_hp, 3)
	assert_eq(lamb.nibble_stacks, 2, "open [M]: Corroded 2 on every nibble")
	assert_eq(30 - m.hp, 1, "lands beside the monster for 1")


func test_lamb_in_a_crate_lands_beside_a_squatter_and_hits_it() -> void:
	var b: Battle = _battle([_card("lamb_in_a_crate")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"lamb_in_a_crate", -1, Vector2i(2, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_run_seconds(b, 3.1)
	assert_eq(b.board.unit_at(Vector2i(2, 0)), m, "the monster keeps its hex")
	assert_eq(30 - m.hp, 1, "whatever stood there takes 1")
	var lambs: int = 0
	for v: Unit in b.units:
		if v.alive and v.kind == Unit.Kind.SUMMON and v.owner_id == u.id:
			lambs += 1
	assert_eq(lambs, 1, "the lamb landed on the nearest free hex")


func test_overwound_bursts_the_lamb_after_its_fuse() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("overwound")])
	var u: Unit = b.heroes()[0]
	var lamb: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var hp: int = u.hp
	BF.act(b, BattleCommand.play(0, u.id, &"overwound", lamb.id))
	_run_seconds(b, 3.1)
	assert_false(lamb.alive, "the lamb is destroyed")
	assert_true(30 - m.hp >= 2, "2 damage beside it")
	assert_lt(u.hp, hp, "allies beside it are hit too")


func test_shear_cuts_and_every_lamb_beside_the_monster_nibbles_now() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("shear")])
	var u: Unit = b.heroes()[0]
	_summon(b, u, &"wind_a_lamb", Vector2i(0, 1))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"shear", m.id))
	assert_eq(30 - m.hp, 4, "2 from the shears, then the nibble's 1 + 1 for the Corroded the cut left")
	assert_true(m.stacks(&"corroded") >= 2, "Corroded from the cut and the nibble")


func test_bellwether_leads_the_flock_and_presses_monsters_beside_it() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("bellwether")])
	var u: Unit = b.heroes()[0]
	var leader: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"bellwether", leader.id))
	assert_true(leader.has_status(&"bellwether"))
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_true(m.stacks(&"pressure") >= 1, "Pressure on monsters beside the bellwether")


func test_bellwether_ward_gives_the_lamb_hp() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("bellwether")])
	var u: Unit = b.heroes()[0]
	var leader: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	var hp: int = leader.max_hp
	_play(b, u, &"bellwether", leader.id, Vector2i.ZERO, [BF.face(b, u, "ward_1")])
	assert_gt(leader.max_hp, hp)


func test_spare_parts_heals_lambs_and_adds_a_bell() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("spare_parts")])
	var u: Unit = b.heroes()[0]
	var lamb: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	lamb.hp -= 3
	var hp: int = lamb.hp
	var bells: int = lamb.bells_left
	BF.act(b, BattleCommand.play(0, u.id, &"spare_parts"))
	assert_eq(lamb.hp - hp, 2)
	assert_eq(lamb.bells_left - bells, 1)


func test_fold_the_flock_brings_lambs_beside_her() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("fold_the_flock")])
	var u: Unit = b.heroes()[0]
	var lamb: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	b.board.place(lamb, Vector2i(4, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"fold_the_flock"))
	assert_eq(HexCoord.distance_v(lamb.hex, u.hex), 1)


func test_steam_bleat_hits_monsters_beside_her_lambs() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("steam_bleat")])
	var u: Unit = b.heroes()[0]
	_summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"steam_bleat"))
	assert_eq(30 - m.hp, 1)
	assert_eq(m.stacks(&"pressure"), 1)


func test_wind_a_lamb_force_2_lamb_bursts_when_killed() -> void:
	var b: Battle = _battle([_card("wind_a_lamb")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"wind_a_lamb", -1, Vector2i(1, 0), [BF.face(b, u, "force_2")])
	var lamb: Unit = b.board.unit_at(Vector2i(1, 0))
	assert_eq(lamb.death_burst, 2)
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b._damage._kill(lamb, -1)
	assert_eq(30 - m.hp, 2)
	assert_eq(m.stacks(&"pressure"), 1)


func test_alarm_peal_wards_only_heroes_standing_in_a_telegraph() -> void:
	var b: Battle = _battle([_card("alarm_peal")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var slow: IntentData = BF.intent([Vector2i(1, 0)], 5, IntentData.Speed.SLOW)
	b.spawn_monster(BF.enemy(30, slow), u.hex + Vector2i(1, 0))
	BF.advance_to(b, b.next_bell_tick + 1)
	var marked: bool = false
	for it: Intent in b.intents:
		if b.hostile(it) and b.intent_hexes(it).has(u.hex):
			marked = true
		assert_false(b.intent_hexes(it).has(ally.hex), "the ally stands clear")
	assert_true(marked, "the monster aims at her")
	BF.act(b, BattleCommand.play(0, u.id, &"alarm_peal"))
	assert_eq(u.ward, 3, "in a telegraph: 3 Ward")
	assert_eq(ally.ward, 0, "not in one: nothing")


func test_washed_rind_parcel_force_adds_1_per_force_to_every_unit_hit() -> void:
	var b: Battle = _battle([_card("washed_rind_parcel")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var beside: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	_play(b, u, &"washed_rind_parcel", m.id, Vector2i.ZERO, [BF.face(b, u, "force_2")])
	_run_seconds(b, 4.1)
	assert_eq(30 - m.hp, 6, "4 + 2")
	assert_eq(30 - beside.hp, 3, "1 + 2")
	assert_true(m.has_status(&"salted"))
	assert_true(beside.has_status(&"salted"))


func test_overwound_motion_corrodes_3() -> void:
	var b: Battle = _battle([_card("wind_a_lamb"), _card("overwound")])
	var u: Unit = b.heroes()[0]
	var lamb: Unit = _summon(b, u, &"wind_a_lamb", Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_play(b, u, &"overwound", lamb.id, Vector2i.ZERO, [BF.face(b, u, "motion_1")])
	_run_seconds(b, 3.1)
	assert_eq(m.stacks(&"corroded"), 3)


func test_bowl_motion_also_grants_a_step() -> void:
	var b: Battle = _battle([_card("roll_out_a_wheel"), _card("bowl")])
	var u: Unit = b.heroes()[0]
	_summon(b, u, &"roll_out_a_wheel", Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"bowl")
	cmd.face_uids = PackedInt32Array([-1, BF.face(b, u, "motion_1").uid])
	BF.act(b, cmd)
	assert_gt(u.hero.steps_ready, 0, "a Step is ready")
