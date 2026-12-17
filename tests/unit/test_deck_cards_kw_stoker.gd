extends GutTest
## The Kitchen Witch and Stoker deck cards that came in with their class
## pages (docs/classes/kitchen-witch.md, docs/classes/stoker.md): one test
## or more per card's effect, through the real card data.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero at (0, 0) holding `cards`, at tick 1, with a far monster to keep
## the fight running. `gauge` gives the hero the Stoker's Boiler.
func _battle(cards: Array[CardData], heroes: int = 1, gauge: bool = false) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		var held: Array[CardData] = []
		if i == 0:
			held = cards
		var c: ClassData = BF.hero_class(held, [], 0, null, 30)
		if gauge and i == 0:
			c.gauge = (load("res://data/classes/stoker.tres") as ClassData).gauge
		classes.append(c)
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	return b


func _run_seconds(b: Battle, seconds: float) -> void:
	BF.advance_to(b, b.tick + b.rules.seconds_to_ticks(seconds))


func _ticks_to_next_bell(b: Battle) -> int:
	return b.next_bell_tick - b.tick


# --- Kitchen Witch -------------------------------------------------------------

func test_packed_lunch_heals_the_ally_4_after_its_fuse() -> void:
	var b: Battle = _battle([_card("packed_lunch")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	ally.hp = 10
	BF.act(b, BattleCommand.play(0, u.id, &"packed_lunch", ally.id))
	assert_eq(ally.hp, 10, "nothing until the Fuse ends")
	_run_seconds(b, 4.1)
	assert_eq(ally.hp, 14, "heals 4 when it opens")


func test_packed_lunch_open_ward_gives_them_3_ward_per_ward() -> void:
	var b: Battle = _battle([_card("packed_lunch")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var f: Face = BF.face(b, u, "ward_2")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"packed_lunch", ally.id)
	cmd.face_uids = PackedInt32Array([f.uid])
	BF.act(b, cmd)
	assert_eq(u.ward, 0, "the Ward is theirs, not the caster's")
	assert_eq(ally.ward, 0)
	# Ward fades at the Bell: open the lunch inside one Bell.
	var before_bell: int = _ticks_to_next_bell(b)
	assert_gt(before_bell, b.rules.seconds_to_ticks(4.0), "test needs the Fuse to end before the Bell")
	_run_seconds(b, 4.1)
	assert_eq(ally.ward, 6, "3 Ward per Ward when it opens")


func test_boil_over_needs_her_cauldron() -> void:
	var b: Battle = _battle([_card("boil_over")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"boil_over", m.id))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not that summon")


func test_boil_over_hits_the_ring_round_the_cauldron_then_butters_it() -> void:
	var b: Battle = _battle([_card("simmer"), _card("boil_over")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	u.hero.hand.clocks[1].remaining = 0
	BF.act(b, BattleCommand.play(0, u.id, &"boil_over", pot.id))
	assert_eq(m.hp, 30, "nothing until the Fuse ends")
	var my_hp: int = u.hp
	_run_seconds(b, 3.1)
	assert_eq(m.hp, 28, "2 damage to a monster beside the pot")
	assert_eq(u.hp, my_hp - 2, "allies beside the pot are hit too")
	assert_eq(pot.hp, pot.max_hp, "the pot itself is not in the ring")
	assert_true(b.board.butter.has(Vector2i(1, 1)), "the ring is buttered")
	assert_false(b.board.butter.has(Vector2i(1, 0)), "the pot's own hex is not")


func test_boil_over_open_ward_lulls_monsters_hit() -> void:
	var b: Battle = _battle([_card("simmer"), _card("boil_over")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(-1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(-1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-2, 0))
	u.hero.hand.clocks[1].remaining = 0
	var w: Face = BF.face(b, u, "ward_1")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"boil_over", pot.id)
	cmd.face_uids = PackedInt32Array([w.uid, -1])
	BF.act(b, cmd)
	var it: Intent = _lunge_intent_at(b, m, u)
	it.due_bell += 5
	var due: int = it.due_bell
	_run_seconds(b, 3.1)
	var lulled: bool = false
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.STATUS_APPLIED):
		if e.target == m.id and e.key == &"lulled":
			lulled = true
	assert_true(lulled, "a monster hit is Lulled")
	assert_eq(it.due_bell, due + 2, "2 Bells later per Ward")
	assert_eq(u.ward, 0, "the [W] gives no Ward of its own")


func test_second_helping_hands_the_face_on_one_bigger_and_fresh() -> void:
	var b: Battle = _battle([_card("second_helping")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var f: Face = BF.face(b, u, "force_1+hook_1")
	BF.act(b, BattleCommand.play(0, u.id, &"second_helping", ally.id))
	assert_false(u.hero.tray.has(f), "the face left her Tray")
	assert_eq(ally.hero.tray.size(), 1)
	var got: Face = ally.hero.tray[0]
	assert_eq(got.force(), 2, "force x1 arrives as force x2")
	assert_eq(got.count(Face.HOOK), 1, "the rare comes with it")
	assert_eq(u.ward, 0, "the Any socket gives her no Ward")


func test_second_helping_needs_a_face() -> void:
	var b: Battle = _battle([_card("second_helping")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"second_helping", u.id))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs socket 0")


func test_rennet_hits_three_touching_hexes_and_curdles_for_2_bells() -> void:
	var b: Battle = _battle([_card("rennet")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var c: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var d: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, -1))
	var out: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 1))
	BF.act(b, BattleCommand.play(0, u.id, &"rennet", -1, Vector2i(2, 0), 0))
	for m: Unit in [a, c, d]:
		assert_eq(m.hp, 29, "1 damage on each of the three hexes")
		assert_true(m.has_status(&"curdled"), "Curdled")
		assert_eq(m.statuses[&"curdled"].bells_left, 2, "Curdled 2")
	assert_eq(out.hp, 30, "a fourth hex is not hit")


func test_rennet_spring_adds_a_bell_of_curdled_up_to_3() -> void:
	var b: Battle = _battle([_card("rennet")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var s: Face = BF.face(b, u, "spring_2")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"rennet", -1, Vector2i(2, 0), 0)
	cmd.face_uids = PackedInt32Array([-1, s.uid])
	BF.act(b, cmd)
	assert_eq(m.statuses[&"curdled"].bells_left, 3, "2 + 2 Springs, capped at 3")


func test_rennet_hits_allies_too() -> void:
	var b: Battle = _battle([_card("rennet")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var hp: int = ally.hp
	BF.act(b, BattleCommand.play(0, u.id, &"rennet", -1, ally.hex, 0))
	assert_lt(ally.hp, hp, "allies included")
	assert_false(ally.has_status(&"curdled"), "statuses never land on heroes")


func _lunge_intent_at(b: Battle, m: Unit, hero: Unit) -> Intent:
	var data: IntentData = BF.intent([Vector2i(1, 0)], 3)
	b._declare(m, data, HexCoord.direction_between(m.hex, hero.hex), [], false)
	return b.live_intents_of(m)[0]


func test_bedtime_milk_delays_the_monsters_intents_a_bell() -> void:
	var b: Battle = _battle([_card("bedtime_milk")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var it: Intent = _lunge_intent_at(b, m, u)
	var due: int = it.due_bell
	BF.act(b, BattleCommand.play(0, u.id, &"bedtime_milk", m.id))
	assert_eq(it.due_bell, due + 1, "lands 1 Bell later")
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1, "on an intent covering a hero it is an Answer")


func test_bedtime_milk_ward_shields_every_hero_its_intents_cover() -> void:
	var b: Battle = _battle([_card("bedtime_milk")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-3, 0))
	_lunge_intent_at(b, m, ally)
	var w: Face = BF.face(b, u, "ward_2")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"bedtime_milk", m.id)
	cmd.face_uids = PackedInt32Array([w.uid, -1])
	BF.act(b, cmd)
	assert_eq(ally.ward, 6, "3 Ward per Ward on the covered hero")
	assert_eq(u.ward, 0, "not on her: she is not covered")


func test_butter_churn_butters_its_ring_and_thumps_with_force() -> void:
	var b: Battle = _battle([_card("butter_churn")])
	var u: Unit = b.heroes()[0]
	var f: Face = BF.face(b, u, "force_2")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"butter_churn", -1, Vector2i(1, 0))
	cmd.face_uids = PackedInt32Array([f.uid, -1])
	BF.act(b, cmd)
	var churn: Unit = b.board.unit_at(Vector2i(1, 0))
	assert_not_null(churn)
	assert_eq(churn.max_hp, 6)
	assert_eq(churn.bells_left, 3, "lasts 3 Bells")
	assert_true(b.board.butter.has(Vector2i(2, 0)), "empty hexes beside it are buttered as it lands")
	assert_false(b.board.butter.has(u.hex), "an occupied hex is not")
	var weak: Unit = b.spawn_monster(BF.enemy(10), Vector2i(2, 0))
	var strong: Unit = b.spawn_monster(BF.enemy(20), Vector2i(2, -1))
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(weak.hp, 8, "the dasher hits the weakest adjacent monster for 1 per Force")
	assert_eq(strong.hp, 20)
	assert_true(b.board.butter.has(Vector2i(1, 1)), "renewed at the Bell")


func test_butter_churn_spring_adds_a_bell_and_one_at_a_time() -> void:
	var b: Battle = _battle([_card("butter_churn"), _card("butter_churn")])
	var u: Unit = b.heroes()[0]
	var s: Face = BF.face(b, u, "spring_1")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"butter_churn", -1, Vector2i(1, 0))
	cmd.face_uids = PackedInt32Array([-1, s.uid])
	BF.act(b, cmd)
	assert_eq(b.board.unit_at(Vector2i(1, 0)).bells_left, 4)
	BF.act(b, BattleCommand.play(0, u.id, &"butter_churn", -1, Vector2i(-1, 0)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "summon cap")


func test_souffle_falls_back_then_bursts_on_its_area() -> void:
	var b: Battle = _battle([_card("souffle")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var n: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(5, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"souffle", -1, Vector2i(2, 0)))
	assert_eq(u.hex, Vector2i(-1, 0), "Fall Back 1, away from the dish")
	_run_seconds(b, 4.1)
	assert_eq(m.hp, 28, "2 damage on the centre hex")
	assert_eq(n.hp, 28, "and on the hexes around it")
	assert_eq(far.hp, 30)
	var curdled: int = 0
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.STATUS_APPLIED):
		if e.key == &"curdled" and (e.target == m.id or e.target == n.id):
			curdled += 1
	assert_eq(curdled, 2, "monsters are Curdled")


func test_fall_back_stays_put_when_the_hex_behind_is_taken() -> void:
	var b: Battle = _battle([_card("souffle")], 2)
	var u: Unit = b.heroes()[0]
	b.board.place(b.heroes()[1], Vector2i(-1, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"souffle", -1, Vector2i(2, 0)))
	assert_eq(u.hex, Vector2i(0, 0), "occupied landing: she stays")


# --- Stoker --------------------------------------------------------------------

func test_hot_coal_bursts_on_him_and_everyone_beside_him() -> void:
	var b: Battle = _battle([_card("hot_coal_in_the_pocket")], 1, true)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var hp: int = u.hp
	BF.act(b, BattleCommand.play(0, u.id, &"hot_coal_in_the_pocket", u.id))
	assert_eq(m.hp, 30, "nothing until the Fuse ends")
	# Carried: it goes where he goes.
	b.board.place(u, Vector2i(2, 0))
	_run_seconds(b, 3.1)
	assert_eq(far.hp, 28, "it burst where he stands now")
	assert_eq(m.hp, 28, "still within 1 of him")
	assert_eq(u.hp, hp - 2, "he takes his share")
	assert_eq(u.hero.gauge, 2, "his share feeds the Boiler")


func test_shovel_a_clinker_rolls_one_hex_per_step_and_hits_the_first_unit() -> void:
	var b: Battle = _battle([_card("shovel_a_clinker")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	var behind: Unit = b.spawn_monster(BF.enemy(30), Vector2i(5, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 0))
	assert_eq(b._projectiles.live.size(), 1, "a shot on the muzzle hex")
	assert_eq(b._projectiles.live[0].hex, Vector2i(1, 0))
	assert_eq(m.hp, 30)
	# Muzzle (1,0) -> (2,0) -> (3,0) -> hits (4,0): three steps, 2.5 s each at most.
	BF.advance_to(b, b.tick + b.bell_ticks * 2)
	assert_eq(m.hp, 27, "3 damage to the first unit in its way")
	assert_eq(behind.hp, 30, "only the first")
	var enraged: BattleEvent = BF.last_of(b, BattleEvent.Type.ENRAGED)
	assert_not_null(enraged, "Enrage lands on the monster it hits")
	if enraged != null:
		assert_eq(enraged.target, m.id)
		assert_eq(enraged.amount, 3)
	assert_true(b._projectiles.live.is_empty())


func test_shovel_a_clinker_hits_a_unit_on_the_muzzle_at_once_and_melts_butter() -> void:
	var b: Battle = _battle([_card("shovel_a_clinker"), _card("shovel_a_clinker")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 0))
	assert_eq(m.hp, 27, "a unit on the muzzle is hit as it is fired")
	b.lay_butter(u, [Vector2i(0, 1), Vector2i(0, 2)])
	BF.act(b, BattleCommand.play(0, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 5))
	BF.advance_to(b, b.tick + b.bell_ticks)
	assert_false(b.board.butter.has(Vector2i(0, 1)), "heat melts butter on the muzzle")
	assert_false(b.board.butter.has(Vector2i(0, 2)), "and on every hex it crosses")


func test_a_unit_walking_onto_a_clinker_is_hit() -> void:
	var b: Battle = _battle([_card("shovel_a_clinker")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 2))
	b._movement._move(m, Vector2i(1, 0))
	b.step()
	assert_eq(m.hp, 27, "entering the shot's hex is a hit")
	assert_true(b._projectiles.live.is_empty())


func test_shift_whistle_turns_an_aimed_intent_onto_him() -> void:
	var b: Battle = _battle([_card("shift_whistle")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, -1))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var it: Intent = _lunge_intent_at(b, m, ally)
	assert_true(b.intent_hexes(it).has(ally.hex))
	assert_false(b.intent_hexes(it).has(u.hex))
	BF.act(b, BattleCommand.play(0, u.id, &"shift_whistle", m.id))
	assert_true(b.intent_hexes(it).has(u.hex), "now it covers him")
	assert_false(b.intent_hexes(it).has(ally.hex), "and no longer his friend")
	assert_eq(BF.events_of(b, BattleEvent.Type.ANSWER).size(), 1, "taken off a hero: an Answer")


func test_shift_whistle_takes_a_second_monster_and_gives_ward() -> void:
	var b: Battle = _battle([_card("shift_whistle")], 2)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, -1))
	var m1: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var m2: Unit = b.spawn_monster(BF.enemy(30), Vector2i(0, -1))
	var it1: Intent = _lunge_intent_at(b, m1, ally)
	var it2: Intent = _lunge_intent_at(b, m2, ally)
	var w: Face = BF.face(b, u, "ward_1")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"shift_whistle", m1.id)
	cmd.face_uids = PackedInt32Array([w.uid, -1])
	BF.act(b, cmd)
	assert_true(b.intent_hexes(it1).has(u.hex))
	assert_true(b.intent_hexes(it2).has(u.hex), "up to 2 monsters")
	assert_eq(u.ward, 3, "3 Ward per Ward")


func test_tap_the_slag_hits_the_line_glows_and_falls_back() -> void:
	var b: Battle = _battle([_card("tap_the_slag")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var c: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"tap_the_slag", -1, Vector2i.ZERO, 0))
	assert_eq(a.hp, 28)
	assert_eq(c.hp, 28, "2 damage to every unit on the line of 3")
	assert_eq(a.statuses[&"corroded"].stacks, 1, "Corroded 1")
	assert_eq(u.hex, Vector2i(-1, 0), "then he Falls Back 1, straight back")
	assert_true(b.board.terrain.has(Vector2i(2, 0)), "the empty hex glows too")
	var walker: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 1))
	b._movement._move(walker, Vector2i(2, 0))
	assert_eq(walker.hp, 29, "entering the glow costs 1")
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_false(b.board.terrain.has(Vector2i(2, 0)), "it glows until the next Bell")


func test_tap_the_slag_spring_adds_corroded() -> void:
	var b: Battle = _battle([_card("tap_the_slag")])
	var u: Unit = b.heroes()[0]
	var a: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	var s: Face = BF.face(b, u, "spring_1")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"tap_the_slag", -1, Vector2i.ZERO, 0)
	cmd.face_uids = PackedInt32Array([-1, s.uid])
	BF.act(b, cmd)
	assert_eq(a.statuses[&"corroded"].stacks, 2, "+1 Corroded per Spring")


func test_bleed_the_line_turns_boiler_into_ward() -> void:
	var b: Battle = _battle([_card("bleed_the_line")], 2, true)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	u.hero.gauge = 6
	var w: Face = BF.face(b, u, "ward_1")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"bleed_the_line", ally.id)
	cmd.face_uids = PackedInt32Array([w.uid, -1])
	BF.act(b, cmd)
	assert_eq(u.hero.gauge, 2, "loses up to 4 Boiler")
	assert_eq(ally.ward, 8 + 3, "2 Ward per Boiler lost, and 3 per Ward")
	assert_eq(u.ward, 0)


func test_bleed_the_line_needs_boiler() -> void:
	var b: Battle = _battle([_card("bleed_the_line")], 1, true)
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"bleed_the_line", u.id))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "gauge")
	u.hero.gauge = 2
	BF.act(b, BattleCommand.play(0, u.id, &"bleed_the_line", u.id))
	assert_eq(u.hero.gauge, 0)
	assert_eq(u.ward, 4, "only what he had")


func test_coal_hook_drags_a_monster_in_a_straight_line_to_his_side() -> void:
	var b: Battle = _battle([_card("coal_hook")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.act(b, BattleCommand.play(0, u.id, &"coal_hook", m.id))
	assert_eq(m.hex, Vector2i(1, 0), "pulled to the hex next to him")
	assert_eq(m.hp, 29, "1 damage")
	assert_eq(m.statuses[&"corroded"].stacks, 1, "Corroded 1")


func test_coal_hook_refuses_a_unit_off_the_line_and_spares_allies() -> void:
	var b: Battle = _battle([_card("coal_hook")], 2)
	var u: Unit = b.heroes()[0]
	var off: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 1))
	BF.act(b, BattleCommand.play(0, u.id, &"coal_hook", off.id))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not in line")
	var ally: Unit = b.heroes()[1]
	var hp: int = ally.hp
	BF.act(b, BattleCommand.play(0, u.id, &"coal_hook", ally.id))
	assert_eq(ally.hex, Vector2i(-1, 0), "an ally comes")
	assert_eq(ally.hp, hp, "unharmed")


func test_riddle_the_grate_rerolls_waiting_blanks_and_hastens_the_firebox() -> void:
	var blanks: DiceGroupData = BF.dice_group([BF.die(["blank"]), BF.die(["force_2"])], 3.5)
	var c: ClassData = BF.hero_class([_card("riddle_the_grate")], [], 0, blanks, 30)
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	b._dice.roll_group(u, &"class_dice")
	var g: GroupState = u.hero.group(&"class_dice")
	assert_eq(g.waiting.size(), 1, "the Blank stays on its die")
	b._dice._spend_face(u, u.hero.tray[0])
	assert_gt(g.remaining, 0, "the roll is used: the Firebox cools down")
	var rolls: int = BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size()
	var left: int = g.remaining
	BF.act(b, BattleCommand.play(0, u.id, &"riddle_the_grate", u.id))
	# This die is all Blank, so it lands Blank again: the reroll is the roll event.
	assert_eq(BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size(), rolls + 1, "rerolled at once")
	assert_lt(g.remaining, left - b.rules.seconds_to_ticks(0.9) * GroupState.SCALE, "Hasten: 1 s off the Firebox")


## The bug the Night 1 smoke flagged: the reroll happened but nothing named
## Riddle as its cause. Now the waiting Blank leaves the queue, the forced roll
## carries the card as its source, and the hand query reads the queue.
func _riddle_with_waiting_blank() -> Battle:
	var dice: DiceGroupData = BF.dice_group([BF.die(["blank", "force_2"]), BF.die(["force_2"])], 3.5)
	var c: ClassData = BF.hero_class([_card("riddle_the_grate")], [], 0, dice, 30)
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var g: GroupState = u.hero.group(&"class_dice")
	# Roll until the two-faced die shows its Blank and waits.
	var guard: int = 0
	while g.waiting.is_empty() and guard < 50:
		g.holding = false
		g.remaining = 0
		b._dice.roll_group(u, &"class_dice")
		guard += 1
	return b


func test_riddle_the_grate_credits_its_reroll_and_empties_the_queue() -> void:
	var b: Battle = _riddle_with_waiting_blank()
	var u: Unit = b.heroes()[0]
	var g: GroupState = u.hero.group(&"class_dice")
	var card: CardData = _card("riddle_the_grate")
	assert_eq(g.waiting.size(), 1, "a Blank waits to reroll")
	assert_eq(b.blanks_to_reroll(u, card), 1, "the hand shows 1 Blank to reroll")
	assert_eq(b.blanks_to_reroll(u, _card("coal_hook")), -1, "a card that rerolls nothing shows no cue")
	var before: int = b.events.size()
	BF.act(b, BattleCommand.play(0, u.id, &"riddle_the_grate", u.id))
	var forced: Array[BattleEvent] = []
	for i: int in range(before, b.events.size()):
		var e: BattleEvent = b.events[i]
		if e.type == BattleEvent.Type.DICE_ROLLED and e.source_card == &"riddle_the_grate":
			forced.append(e)
	assert_eq(forced.size(), 1, "one roll credited to Riddle")
	assert_eq(forced[0].actor, u.id)
	assert_eq(forced[0].key, &"class_dice")
	assert_eq(forced[0].amount, 1, "only the waiting Blank rerolls")
	assert_true(g.waiting.size() <= 1, "the old Blank left the queue (a new Blank may have landed)")


func test_riddle_the_grate_with_no_blanks_waiting_shows_no_blanks_and_the_bot_holds_it() -> void:
	var c: ClassData = BF.hero_class([_card("riddle_the_grate")], [], 0, BF.dice_group([BF.die(["force_2"])], 3.5), 30)
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 2))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var card: CardData = _card("riddle_the_grate")
	assert_eq(b.blanks_to_reroll(u, card), 0)
	var slot: SlotView = SlotView.new()
	slot.card = card
	slot.set_blanks_waiting(0)
	assert_eq(slot.blanks_cue(), "No Blanks", "the slot shows the card has nothing to reroll")
	slot.set_blanks_waiting(2)
	assert_eq(slot.blanks_cue(), "Reroll 2 Blanks")
	slot.free()
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	for cmd: BattleCommand in bot.decide(b):
		assert_ne(cmd.card_id, &"riddle_the_grate", "the bot holds Riddle with no Blanks waiting")


func test_new_cards_are_in_the_class_decks_as_the_pages_say() -> void:
	var kw: ClassData = load("res://data/classes/kitchen_witch.tres") as ClassData
	var st: ClassData = load("res://data/classes/stoker.tres") as ClassData
	assert_eq(kw.deck.size(), 18, "9 drawn cards, two copies each")
	assert_eq(st.deck.size(), 16, "8 drawn cards, two copies each")
	for id: String in ["ladle_lob", "three_course_supper", "packed_lunch", "boil_over", "second_helping", "rennet", "bedtime_milk", "butter_churn", "souffle"]:
		assert_eq(_copies(kw, id), 2, id)
	for id: String in ["banked_coals", "hot_coal_in_the_pocket", "shovel_a_clinker", "shift_whistle", "tap_the_slag", "bleed_the_line", "coal_hook", "riddle_the_grate"]:
		assert_eq(_copies(st, id), 2, id)


func _copies(c: ClassData, id: String) -> int:
	var n: int = 0
	for card: CardData in c.deck:
		if card.id == StringName(id):
			n += 1
	return n


func test_shovel_a_clinker_motion_launches_from_where_he_lands() -> void:
	var c: ClassData = BF.hero_class([_card("shovel_a_clinker")], [], 0, null, 30)
	c.move = load("res://data/moves/steam_dash.tres") as MoveData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 2))
	var f: Face = BF.face(b, u, "motion_1")
	var cmd: BattleCommand = BattleCommand.play(b.tick, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 0)
	cmd.face_uids = PackedInt32Array([-1, f.uid])
	BF.act(b, cmd)
	assert_eq(u.hero.steps_ready, 1, "[M]: a free Steam Dash")
	assert_true(b._projectiles.live.is_empty(), "the clinker waits for the Dash")
	BF.act(b, BattleCommand.move(b.tick, u.id, Vector2i(0, 2)))
	assert_eq(u.hex, Vector2i(0, 2))
	assert_eq(b._projectiles.live.size(), 1, "launched as he lands")
	assert_eq(b._projectiles.live[0].hex, Vector2i(1, 2), "from the hex beside where he landed")
	BF.advance_to(b, b.tick + b.bell_ticks * 2)
	assert_eq(m.hp, 27, "it rolls down the new lane")


func test_a_held_clinker_launches_at_the_bell_without_a_dash() -> void:
	var c: ClassData = BF.hero_class([_card("shovel_a_clinker")], [], 0, null, 30)
	c.move = load("res://data/moves/steam_dash.tres") as MoveData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var f: Face = BF.face(b, u, "motion_1")
	var cmd: BattleCommand = BattleCommand.play(b.tick, u.id, &"shovel_a_clinker", -1, Vector2i.ZERO, 0)
	cmd.face_uids = PackedInt32Array([-1, f.uid])
	BF.act(b, cmd)
	assert_true(b._projectiles.live.is_empty())
	BF.advance_to(b, b.next_bell_tick + 1)
	assert_eq(b._projectiles.live.size(), 1, "the Bell launches it from where he stands")
	assert_eq(b._projectiles.live[0].hex, Vector2i(1, 0))
