extends GutTest
## Class Moves (core rules 3.1 and 16.9): one test per Move, each loading the
## real class from data and checking its cost, its range and its effect.
## Butter Glide is covered in test_kitchen_witch.gd.

const BF := preload("res://tests/helpers/battle_fixture.gd")


## The real `class_id` hero at (0, 0) on an empty radius-6 board at tick 1,
## with an empty Tray and a far monster keeping the fight running.
func _hero(class_id: String) -> Battle:
	var c: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	b.heroes()[0].hero.tray.clear()
	return b


func _summon(id: String) -> SummonData:
	return load("res://data/summons/%s.tres" % id) as SummonData


func _rejected(b: Battle) -> String:
	var e: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	return e.detail if e != null else ""


func _move(b: Battle, to: Vector2i, cost_face: int = -1) -> void:
	BF.act(b, BattleCommand.move(0, b.heroes()[0].id, to, cost_face))


func _ready_move(b: Battle) -> void:
	b.heroes()[0].hero.group(&"move").reset(b.tick)


func test_every_class_has_its_own_move() -> void:
	var ids: Dictionary[String, StringName] = {
		"kitchen_witch": &"butter_glide", "lamplighter": &"wick_jump", "lockkeeper": &"lock_swim",
		"notary_of_the_deep": &"substitution", "bellringer": &"carry_on_the_peal", "stoker": &"steam_dash",
		"affineur": &"ride_the_wheel", "scrap_shepherd": &"shepherds_crook", "underwriter": &"hedged_leap",
		"the_half_drowned": &"drag_under",
	}
	for class_id: String in ids:
		var c: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
		assert_not_null(c.move, class_id)
		if c.move != null:
			assert_eq(c.move.id, ids[class_id], class_id)
			assert_between(c.move.cooldown_seconds, 2.5, 4.0, "%s cooldown" % class_id)


func test_steam_dash() -> void:
	var b: Battle = _hero("stoker")
	var u: Unit = b.heroes()[0]
	u.hero.gauge = 5
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b.lay_butter(u, [Vector2i(2, 0)] as Array[Vector2i])
	_move(b, Vector2i(4, 0))
	assert_eq(_rejected(b), "out of range", "3 hexes without [M]")
	_move(b, Vector2i(3, 0))
	assert_eq(u.hex, Vector2i(3, 0), "dashes through the monster")
	assert_eq(m.hp, 28, "2 damage to each unit passed")
	assert_eq(m.stacks(&"pressure"), 1, "and 1 Pressure")
	assert_false(b.board.butter.has(Vector2i(2, 0)), "the dash melts butter")
	assert_eq(u.hero.gauge, 3, "costs 2 Boiler")
	assert_eq(u.hero.group(&"move").remaining, 120 * GroupState.SCALE, "4 s cooldown")
	# Boiler below 2: 2 HP instead, which feeds the Boiler.
	u.hero.gauge = 1
	_ready_move(b)
	BF.face(b, u, "force_1")
	_move(b, Vector2i(0, 0))
	assert_eq(u.hex, Vector2i(0, 0))
	assert_eq(u.hp, u.max_hp - 2, "2 HP")
	assert_eq(u.hero.gauge, 3, "the lost HP feeds the Boiler")
	assert_eq(m.hp, 26)
	assert_eq(m.stacks(&"pressure"), 3, "a face in the Steam socket: +1 Pressure")


func test_wick_jump() -> void:
	var b: Battle = _hero("lamplighter")
	var u: Unit = b.heroes()[0]
	var lamp: Unit = b.spawn_summon(u, _summon("lamp"), Vector2i(3, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_move(b, Vector2i(0, 2))
	assert_eq(_rejected(b), "out of range", "only beside a lamp")
	_move(b, Vector2i(2, 0))
	assert_eq(u.hex, Vector2i(2, 0), "jumps beside the lamp")
	assert_eq(m.hp, 29, "the flame flashes along the line crossed")
	assert_eq(lamp.hp, 2, "the lamp loses 2 HP")
	assert_eq(u.hp, u.max_hp, "no Recoil with a lamp")
	_ready_move(b)
	BF.face(b, u, "ward_1")
	_move(b, Vector2i(2, 1))
	assert_eq(u.hex, Vector2i(2, 1))
	assert_eq(lamp.hp, 2, "[W]: the lamp loses nothing")
	# With no lamp within 6: 1 hex and Recoil 1.
	lamp.hp = 1
	_ready_move(b)
	_move(b, Vector2i(3, 1))
	assert_eq(u.hex, Vector2i(3, 1))
	assert_false(lamp.alive, "a lamp at 1 HP burns out carrying you")
	_ready_move(b)
	_move(b, Vector2i(3, 3))
	assert_eq(_rejected(b), "out of range")
	_move(b, Vector2i(3, 2))
	assert_eq(u.hex, Vector2i(3, 2))
	assert_eq(u.hp, u.max_hp - 1, "Recoil 1")


func test_lock_swim() -> void:
	var b: Battle = _hero("lockkeeper")
	var u: Unit = b.heroes()[0]
	for q: int in range(0, 6):
		b.board.set_cell(Vector2i(q, 0), Board.Cell.CANAL)
	var eel: Unit = b.spawn_monster(BF.enemy(30, null, 0, true), Vector2i(2, 0))
	_move(b, Vector2i(5, 0))
	assert_eq(_rejected(b), "out of range", "4 canal hexes")
	_move(b, Vector2i(4, 0))
	assert_eq(u.hex, Vector2i(4, 0), "swims through the canal")
	assert_eq(eel.hex, Vector2i(3, -1), "the Canal-born unit is shouldered 1 aside")
	assert_true(u.hero.hand.clocks[0].is_ready(), "a swim locks no slot")
	assert_eq(u.hp, u.max_hp, "a canal swim costs nothing")
	assert_eq(u.hero.group(&"move").remaining, 75 * GroupState.SCALE, "2.5 s cooldown")
	# Out of the canal: 1 hex, and the wade costs Recoil 1.
	_ready_move(b)
	_move(b, Vector2i(4, 1))
	assert_eq(u.hex, Vector2i(4, 1))
	assert_true(u.hero.hand.clocks[0].is_ready(), "no slot locks")
	assert_eq(u.hp, u.max_hp - 1, "the street wade costs Recoil 1")
	_ready_move(b)
	_move(b, Vector2i(4, 3))
	assert_eq(_rejected(b), "out of range", "1 hex on the street")


func test_substitution() -> void:
	var b: Battle = _hero("notary_of_the_deep")
	var u: Unit = b.heroes()[0]
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(0, 3))
	var ink: Face = BF.face(b, u, "motion_1")
	_move(b, Vector2i(0, 3))
	assert_eq(_rejected(b), "out of range", "monsters within 2")
	_move(b, Vector2i(2, 0))
	assert_eq(u.hex, Vector2i(2, 0), "swapped with the monster")
	assert_eq(near.hex, Vector2i(0, 0))
	assert_null(u.hero.find_face(ink.uid), "a Motion face pays")
	assert_eq(u.hp, u.max_hp)
	assert_eq(BF.last_of(b, BattleEvent.Type.SWAPPED).target, near.id)
	# A summon or object within 4, without a Motion face: Recoil 2.
	var lamb: Unit = b.spawn_summon(u, _summon("tin_lamb"), Vector2i(2, 4))
	_ready_move(b)
	_move(b, Vector2i(2, 4))
	assert_eq(u.hex, Vector2i(2, 4))
	assert_eq(lamb.hex, Vector2i(2, 0))
	assert_eq(u.hp, u.max_hp - 2, "Recoil 2")



## Proposal: an ally is a Substitution target only when a face pays, so a
## Recoil-paid swap never drops a friend into the Notary's telegraph.
func test_substitution_ally_needs_a_face() -> void:
	var c: ClassData = load("res://data/classes/notary_of_the_deep.tres") as ClassData
	var b: Battle = BF.make([c, c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	u.hero.tray.clear()
	var start: Vector2i = u.hex
	var ally_hex: Vector2i = ally.hex
	assert_false(b.move_option(u).destinations.has(ally_hex), "no face: the ally is not offered")
	_move(b, ally_hex)
	assert_eq(_rejected(b), "ally needs a paid swap")
	assert_eq(u.hex, start)
	assert_eq(u.hp, u.max_hp, "a refused swap costs nothing")
	BF.face(b, u, "motion_1")
	assert_true(b.move_option(u).destinations.has(ally_hex), "a Motion face: the ally is offered")
	_move(b, ally_hex)
	assert_eq(u.hex, ally_hex, "swapped with the ally")
	assert_eq(ally.hex, start)
	assert_eq(u.hp, u.max_hp)


func test_carry_on_the_peal() -> void:
	var b: Battle = _hero("bellringer")
	var u: Unit = b.heroes()[0]
	_move(b, Vector2i(3, 0))
	assert_eq(u.hex, Vector2i(3, 0), "3 hexes in the second after a Bell")
	assert_false(u.hero.group(&"satchel").is_ready(), "the Satchel goes on its reload")
	var reload: float = BagPrice.reload_seconds(b.rules, u.hero.class_data.satchel_dice.dice.size())
	assert_eq(u.hero.group(&"satchel").remaining, b.rules.seconds_to_ticks(reload) * GroupState.SCALE, "a full reload")
	BF.advance_to(b, 60)
	_ready_move(b)
	_move(b, Vector2i(1, 0))
	assert_eq(_rejected(b), "out of range", "off the beat: 1 hex")
	_move(b, Vector2i(2, 0))
	assert_eq(u.hex, Vector2i(2, 0))


func test_ride_the_wheel() -> void:
	var b: Battle = _hero("affineur")
	var u: Unit = b.heroes()[0]
	var wheel: Unit = b.spawn_summon(u, _summon("cheese_wheel"), Vector2i(1, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(5, 0))
	_move(b, Vector2i(4, 0))
	assert_eq(_rejected(b), "out of range", "you end behind the wheel")
	_move(b, Vector2i(3, 0))
	assert_eq(wheel.hex, Vector2i(4, 0), "the wheel rolls 3 hexes into the monster")
	assert_eq(u.hex, Vector2i(3, 0))
	assert_eq(m.hp, 27, "half Bowl damage: (4 + 3) / 2")
	assert_true(m.has_status(&"curdled"))
	assert_eq(wheel.hp, wheel.max_hp - 3, "the wheel loses 3 HP")
	assert_eq(u.hp, u.max_hp, "no Recoil with a wheel")
	# No adjacent wheel: 1 hex and Recoil 1.
	wheel.alive = false
	b.board.remove(wheel)
	_ready_move(b)
	_move(b, Vector2i(1, 0))
	assert_eq(_rejected(b), "out of range")
	_move(b, Vector2i(2, 0))
	assert_eq(u.hex, Vector2i(2, 0))
	assert_eq(u.hp, u.max_hp - 1, "Recoil 1")


func test_ride_falls_back_when_the_wheel_cannot_roll() -> void:
	var b: Battle = _hero("affineur")
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, _summon("cheese_wheel"), Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	_move(b, Vector2i(0, 1))
	assert_eq(u.hex, Vector2i(0, 1), "a wheel that cannot roll is a 1-hex walk")
	assert_eq(u.hp, u.max_hp - 1, "Recoil 1")


func test_shepherds_crook() -> void:
	var b: Battle = _hero("scrap_shepherd")
	var u: Unit = b.heroes()[0]
	var far: Unit = b.spawn_summon(u, _summon("tin_lamb"), Vector2i(6, 0))
	var lamb: Unit = b.spawn_summon(u, _summon("tin_lamb"), Vector2i(0, 5))
	var bells: int = lamb.bells_left
	_move(b, Vector2i(6, 0))
	assert_eq(_rejected(b), "out of range", "lambs within 5")
	_move(b, Vector2i(0, 5))
	assert_eq(u.hex, Vector2i(0, 5), "swapped with the lamb")
	assert_eq(lamb.hex, Vector2i(0, 0))
	assert_eq(lamb.bells_left, bells - 1, "the lamb loses 1 Bell")
	# No lamb in reach: a 1-hex step.
	lamb.alive = false
	b.board.remove(lamb)
	far.alive = false
	b.board.remove(far)
	BF.face(b, u, "force_3")
	_ready_move(b)
	_move(b, Vector2i(0, 3))
	assert_eq(_rejected(b), "out of range")
	_move(b, Vector2i(0, 4))
	assert_eq(u.hex, Vector2i(0, 4))


func test_hedged_leap() -> void:
	var b: Battle = _hero("underwriter")
	var u: Unit = b.heroes()[0]
	_move(b, Vector2i(3, 0))
	assert_eq(_rejected(b), "no face to pay", "costs a face")
	var motion: Face = BF.face(b, u, "motion_1")
	_move(b, Vector2i(4, 0), motion.uid)
	assert_eq(_rejected(b), "out of range", "3 hexes without [M]")
	_move(b, Vector2i(3, 0), motion.uid)
	assert_eq(u.hex, Vector2i(3, 0), "a Motion face lands exactly")
	assert_null(u.hero.find_face(motion.uid))
	assert_eq(BF.events_of(b, BattleEvent.Type.COIN_TOSSED).size(), 0, "and skips the toss")
	var force: Face = BF.face(b, u, "force_1")
	_ready_move(b)
	_move(b, Vector2i(3, -3))
	assert_null(u.hero.find_face(force.uid), "any face pays")
	var toss: BattleEvent = BF.last_of(b, BattleEvent.Type.COIN_TOSSED)
	assert_not_null(toss, "any other face tosses the coin")
	if toss != null and toss.amount == 1:
		assert_eq(u.hex, Vector2i(3, -3), "heads: lands there")
	else:
		assert_eq(HexCoord.distance_v(u.hex, Vector2i(3, -3)), 1, "tails: beside it")


func test_drag_under() -> void:
	var b: Battle = _hero("the_half_drowned")
	var u: Unit = b.heroes()[0]
	b.board.set_cell(Vector2i(4, 0), Board.Cell.CANAL)
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-1, 1))
	b._apply_status(m, b.rules.status(&"proving"), 1, null)
	_move(b, Vector2i(0, -2))
	assert_eq(_rejected(b), "out of range", "only by the canal or a Proving unit")
	_move(b, Vector2i(3, 0))
	assert_eq(u.hex, Vector2i(3, 0), "surfaces beside the canal")
	assert_eq(u.hero.gauge, 1, "Corruption +1")
	assert_eq(m.stacks(&"proving"), 1)
	_ready_move(b)
	_move(b, Vector2i(-1, 2))
	assert_eq(u.hex, Vector2i(-1, 2), "surfaces beside a Proving unit")
	assert_eq(m.stacks(&"proving"), 2, "which gains 1 Proving")
	assert_eq(u.hero.gauge, 2)
