extends GutTest
## Kitchen Witch (docs/classes/overview.md section 1): Larder, Ladle Lob,
## Simmer's cauldron, Three-Course Supper, drawbacks, Butter Glide and butter
## (core rules 3.1, 5.8 and 8.1).

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


## One hero holding `cards`, at tick 1, with a monster far away to keep the fight running.
func _battle(cards: Array[CardData], hp: int = 22) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards, [], 0, null, hp)], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _events_for(b: Battle, type: BattleEvent.Type, key: StringName, after_tick: int = -1) -> int:
	var n: int = 0
	for e: BattleEvent in BF.events_of(b, type):
		if e.key == key and e.tick > after_tick:
			n += 1
	return n


func test_larder_gives_an_eight_face_tray() -> void:
	var c: ClassData = load("res://data/classes/kitchen_witch.tres") as ClassData
	var b: Battle = BF.make([c])
	assert_eq(b.heroes()[0].hero.tray_size, 8)


func test_ladle_lob_fires_a_combo_in_socket_order() -> void:
	var b: Battle = _battle([_card("ladle_lob")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var steam: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"steam")
	var milk: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"ladle_lob", m.id)
	cmd.face_uids = PackedInt32Array([steam.uid, milk.uid])
	BF.act(b, cmd)
	assert_eq(_events_for(b, BattleEvent.Type.COMBO, &"froth"), 1, "Steam (primer) then Milk (detonator): Froth")
	assert_eq(m.hp, 30 - 2 - 2 - 4, "2 card damage, 2 detonation, 4 vent")


func test_ladle_lob_detonator_first_fizzles() -> void:
	var b: Battle = _battle([_card("ladle_lob")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var milk: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	var steam: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"steam")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"ladle_lob", m.id)
	cmd.face_uids = PackedInt32Array([milk.uid, steam.uid])
	BF.act(b, cmd)
	assert_eq(_events_for(b, BattleEvent.Type.COMBO, &"froth"), 0)
	assert_eq(_events_for(b, BattleEvent.Type.COMBO_FIZZLED, &"froth"), 1, "Milk then Steam fizzles")
	assert_eq(m.hp, 28)
	assert_true(m.has_status(&"pressure"), "Steam still applies its status")


func test_ladle_lob_milk_or_cheese_butters_the_target_hex() -> void:
	var b: Battle = _battle([_card("ladle_lob")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.give_face(u, Face.Kind.ESSENCE, 0, &"rust")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", m.id))
	assert_false(b.board.butter.has(m.hex), "Rust lays no butter")
	u.hero.hand.clocks[0].reset(b.tick)
	u.hero.hand.fill(0, b.rng)
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", m.id))
	assert_true(b.board.butter.has(m.hex), "Cheese butters the target's hex")
	assert_eq(b.board.butter_owner[m.hex], u.id)
	assert_eq(m.hex, Vector2i(2, 0), "a unit already there does not skid")


func test_ladle_lob_does_not_damage_an_ally() -> void:
	var b: Battle = BF.make([BF.hero_class([_card("ladle_lob")]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	ally.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", ally.id))
	assert_eq(ally.hp, 12, "no damage; Milk on an ally heals 2")


func test_simmer_needs_an_essence() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs socket 0")


func test_simmer_cauldron_heals_and_feeds_adjacent_allies_each_bell() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	u.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(1, 0))
	assert_not_null(pot)
	assert_eq(pot.max_hp, 6)
	assert_eq(pot.team, u.team)
	assert_eq(u.hero.rites.size(), 1, "Simmer counts as a running Rite")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, 12, "heal 2 at the Bell")
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:cheese", 1), 1, "one Essence of the socketed element")
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_eq(u.hp, 16, "three Bells of cooking")
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:cheese", 1), 3)
	assert_false(pot.alive, "the cauldron is gone after 3 Bells")
	assert_eq(u.hero.rites.size(), 0, "and the Rite has ended")


func test_simmer_skips_allies_not_adjacent_to_the_cauldron() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	u.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	b.board.place(u, Vector2i(-2, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, 10)
	assert_eq(_events_for(b, BattleEvent.Type.FACE_ADDED, &"essence:milk", 1), 0)


func test_destroying_the_cauldron_ends_simmer() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"ferment")
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	var pot: Unit = b.board.unit_at(Vector2i(1, 0))
	b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 9)), Vector2i(2, 0))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_false(pot.alive)
	assert_eq(u.hero.rites.size(), 0)


func test_three_course_supper() -> void:
	var supper: CardData = _card("three_course_supper")
	var b: Battle = BF.make([BF.hero_class([supper]), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(0, 2))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	u.hp = 10
	ally.hp = 10
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.play(0, u.id, &"three_course_supper"))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "needs socket 2", "all three ingredients needed")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"ferment")
	BF.act(b, BattleCommand.play(0, u.id, &"three_course_supper"))
	assert_eq(u.hp, 14, "the Witch heals 4")
	assert_eq(u.rind, 3)
	assert_eq(ally.hp, 14, "allies within 2 heal 4")
	assert_eq(ally.rind, 3)
	assert_eq(m.hp, 26, "monsters within 2 take 4")
	assert_true(m.has_status(&"curdled"))
	assert_eq(m.stacks(&"proving"), 2)
	assert_eq(far.hp, 30, "radius 2 only")


# --- Drawbacks ----------------------------------------------------------------

func test_simmer_spoils_the_oldest_face() -> void:
	var b: Battle = _battle([_card("simmer")])
	var u: Unit = b.heroes()[0]
	var old: Face = b.give_face(u, Face.Kind.PIPS, 2)
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	var young: Face = b.give_face(u, Face.Kind.PIPS, 5)
	BF.act(b, BattleCommand.play(0, u.id, &"simmer", -1, Vector2i(1, 0)))
	assert_eq(u.hero.tray.size(), 1, "Cheese fills the socket, Spoil 1 takes the oldest face left")
	assert_eq(u.hero.tray[0], young)
	assert_null(u.hero.find_face(old.uid))
	assert_eq(BF.last_of(b, BattleEvent.Type.FACE_DISCARDED).key, &"spoil")


func test_supper_spoils_two_faces() -> void:
	var b: Battle = _battle([_card("three_course_supper")])
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.PIPS, 1)
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	b.give_face(u, Face.Kind.ESSENCE, 0, &"ferment")
	b.give_face(u, Face.Kind.PIPS, 2)
	var kept: Face = b.give_face(u, Face.Kind.PIPS, 3)
	BF.act(b, BattleCommand.play(0, u.id, &"three_course_supper"))
	assert_eq(u.hero.tray, [kept] as Array[Face], "three ingredients spent, then the two oldest faces spoiled")
	assert_eq(u.hero.spoiled, 2)


# --- Butter Glide (core rules 3.1) --------------------------------------------

## The real Kitchen Witch at (0, 0) on an empty board, at tick 1.
func _witch() -> Battle:
	var c: ClassData = load("res://data/classes/kitchen_witch.tres") as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	b.heroes()[0].hero.tray.clear()
	return b


func test_butter_glide_lays_three_hexes_and_glides() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	var milk: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(2, 0)))
	assert_eq(u.hex, Vector2i(2, 0))
	for h: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]:
		assert_true(b.board.butter.has(h), "butter on %s" % h)
	assert_eq(b.board.butter.size(), 3)
	assert_null(u.hero.find_face(milk.uid), "a Milk face pays")
	assert_true(u.hero.hand.clocks[0].is_ready(), "no Jam when a face pays")
	assert_eq(u.hero.group(&"move").remaining, 90 * GroupState.SCALE, "3 s cooldown")
	assert_eq(u.hero.moves, 1)


func test_butter_glide_without_a_face_jams_the_first_slot() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	var star: Face = b.give_face(u, Face.Kind.STAR)
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(0, 3)))
	assert_eq(u.hex, Vector2i(0, 3))
	assert_not_null(u.hero.find_face(star.uid), "a Star is only spent when chosen")
	assert_eq(u.hero.hand.clocks[0].remaining, 60 * GroupState.SCALE, "Jam 2")
	assert_eq(BF.last_of(b, BattleEvent.Type.SLOT_JAMMED).amount, 0)


func test_butter_glide_star_pays_when_chosen() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	var star: Face = b.give_face(u, Face.Kind.STAR)
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(-1, 0), star.uid))
	assert_eq(u.hex, Vector2i(-1, 0))
	assert_null(u.hero.find_face(star.uid))
	assert_true(u.hero.hand.clocks[0].is_ready())


func test_butter_glide_rejections() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(2, 1)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "not in a line")
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(4, 0)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "out of range")
	b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(2, 0)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "blocked")
	BF.act(b, BattleCommand.step_to(0, u.id, Vector2i(0, 1)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "class has its own Move")
	assert_eq(u.hex, Vector2i(0, 0))
	assert_true(b.board.butter.is_empty())


func test_motion_socket_lengthens_the_line() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.MOTION)
	b.give_face(u, Face.Kind.ESSENCE, 0, &"cheese")
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(5, 0)))
	assert_eq(u.hex, Vector2i(5, 0), "[M]: 5 hexes")
	assert_eq(b.board.butter.size(), 5)
	assert_true(u.hero.tray.is_empty())


func test_motion_tap_moves_at_once_and_pays() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(1, 0)))
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(1, 2)))
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "cooldown")
	var milk: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"milk")
	var motion: Face = b.give_face(u, Face.Kind.MOTION)
	BF.act(b, BattleCommand.tap(0, u.id, motion.uid, Vector2i(1, 2), Face.Kind.MOTION))
	assert_eq(u.hex, Vector2i(1, 2), "a Motion tap ignores the cooldown")
	assert_null(u.hero.find_face(motion.uid))
	assert_not_null(u.hero.find_face(milk.uid), "the Motion face pays instead of Milk")
	assert_true(u.hero.hand.clocks[0].is_ready())
	assert_eq(b.board.butter.size(), 6)


# --- Butter (core rules 8.1) --------------------------------------------------

func _shove() -> CardData:
	return BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 3, [BF.effect(EffectData.Kind.PUSH, 1)])


func test_pushed_monster_skids_collides_and_turns() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()])], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-2, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0), Vector2i(2, 0)], 3)), Vector2i(0, 0))
	var wall: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.advance_to(b, b.bell_ticks + 1)
	var it: Intent = b.live_intents_of(m)[0]
	assert_eq(it.facing, 3, "aimed west at the hero")
	b.lay_butter(u, [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i])
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(m.hex, Vector2i(3, 0), "enters butter at (1, 0) and skids to the next unit")
	assert_eq(m.hp, 28, "collision 2")
	assert_eq(wall.hp, 28, "what it hit takes 2")
	assert_eq(it.facing, 0, "its aimed intent turns with the skid")
	assert_eq(BF.last_of(b, BattleEvent.Type.SKIDDED).amount, 2, "skidded 2 hexes past the butter it entered")


func test_skid_stops_after_five_hexes_without_collision() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()])], 1, BF.arena(8))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 7))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i(-2, 0))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(-1, 0))
	b.lay_butter(u, [Vector2i(0, 0)] as Array[Vector2i])
	BF.act(b, BattleCommand.play(0, u.id, &"shove", m.id))
	assert_eq(m.hex, Vector2i(5, 0), "1 pushed onto butter, then 5 skidded")
	assert_eq(m.hp, 30)


## Two heroes on a radius-`radius` arena at tick 1: the first holds Shove and
## stands at (-2, 0), the second stands at `target_hex`. Butter on `butter`.
func _ally_shove(radius: int, target_hex: Vector2i, butter: Array[Vector2i]) -> Battle:
	var b: Battle = BF.make([BF.hero_class([_shove()]), BF.hero_class()], 1, BF.arena(radius))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, radius))
	BF.advance_to(b, 1)
	var pusher: Unit = b.heroes()[0]
	var target: Unit = b.heroes()[1]
	b.board.place(pusher, target_hex - Vector2i(1, 0))
	b.board.place(target, target_hex)
	b.lay_butter(pusher, butter)
	return b


func test_pushed_hero_skids_along_the_push_direction() -> void:
	var b: Battle = _ally_shove(8, Vector2i(-1, 0), [Vector2i(0, 0)] as Array[Vector2i])
	var pusher: Unit = b.heroes()[0]
	var target: Unit = b.heroes()[1]
	BF.act(b, BattleCommand.play(0, pusher.id, &"shove", target.id))
	assert_eq(target.hex, Vector2i(5, 0), "1 pushed onto butter, then 5 skidded east like a monster")
	assert_eq(target.hp, target.max_hp, "no collision, no damage")
	var e: BattleEvent = BF.last_of(b, BattleEvent.Type.SKIDDED)
	assert_eq(e.actor, target.id)
	assert_eq(e.amount, 5)
	assert_eq(BF.events_of(b, BattleEvent.Type.GLIDED).size(), 0, "a pushed hero does not choose a glide")


func test_pushed_hero_skids_into_a_wall() -> void:
	var b: Battle = _ally_shove(4, Vector2i(1, 0), [Vector2i(2, 0)] as Array[Vector2i])
	var pusher: Unit = b.heroes()[0]
	var target: Unit = b.heroes()[1]
	BF.act(b, BattleCommand.play(0, pusher.id, &"shove", target.id))
	assert_eq(target.hex, Vector2i(4, 0), "skids to the arena's edge")
	assert_eq(target.hp, target.max_hp - 2, "collision 2")
	var bump: BattleEvent = BF.last_of(b, BattleEvent.Type.BUMPED)
	assert_eq(bump.key, &"skid")
	assert_eq(bump.target, -1, "hit a wall, not a unit")
	assert_eq(b.skid_collisions, 0, "the skid counters count monsters only")


func test_pushed_hero_skids_into_units_with_friendly_fire() -> void:
	var b: Battle = BF.make([BF.hero_class([_shove()]), BF.hero_class(), BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 6))
	BF.advance_to(b, 1)
	var pusher: Unit = b.heroes()[0]
	var target: Unit = b.heroes()[1]
	var ally: Unit = b.heroes()[2]
	b.board.place(pusher, Vector2i(-2, 0))
	b.board.place(target, Vector2i(-1, 0))
	b.board.place(ally, Vector2i(3, 0))
	b.lay_butter(pusher, [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i])
	BF.act(b, BattleCommand.play(0, pusher.id, &"shove", target.id))
	assert_eq(target.hex, Vector2i(2, 0), "skids until the next hex holds a unit")
	assert_eq(target.hp, target.max_hp - 2, "collision 2")
	assert_eq(ally.hp, ally.max_hp - 2, "the ally it hit takes 2 too")
	assert_eq(BF.last_of(b, BattleEvent.Type.BUMPED).target, ally.id)


func test_pushed_hero_skids_into_a_monster() -> void:
	var b: Battle = _ally_shove(6, Vector2i(-1, 0), [Vector2i(0, 0)] as Array[Vector2i])
	var pusher: Unit = b.heroes()[0]
	var target: Unit = b.heroes()[1]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	BF.act(b, BattleCommand.play(0, pusher.id, &"shove", target.id))
	assert_eq(target.hex, Vector2i(2, 0), "skids until the next hex holds the monster")
	assert_eq(target.hp, target.max_hp - 2, "collision 2")
	assert_eq(m.hp, 28, "the monster it hit takes 2")


func test_monsters_avoid_butter_unless_it_is_the_only_way() -> void:
	var b: Battle = BF.make([BF.hero_class()], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var line: IntentData = BF.intent([Vector2i(1, 0), Vector2i(2, 0)], 3)
	var walker: Unit = b.spawn_monster(BF.enemy(30, line, 2), Vector2i(3, -3))
	var stuck: Unit = b.spawn_monster(BF.enemy(30, line, 1), Vector2i(3, 0))
	b.lay_butter(u, [Vector2i(2, -2), Vector2i(2, -1), Vector2i(2, 0)] as Array[Vector2i])
	BF.advance_to(b, b.bell_ticks + 1)
	assert_false(b.board.butter.has(walker.hex), "a monster with another way round avoids butter")
	assert_lt(HexCoord.distance_v(walker.hex, u.hex), 3)
	assert_eq(stuck.hex, Vector2i(1, 0), "the only way closer is butter: it skids west into the hero")
	assert_eq(stuck.hp, 28)
	assert_eq(u.hp, u.max_hp - 2)


func test_butter_melts_after_three_bells() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	b.lay_butter(u, [Vector2i(2, 2)] as Array[Vector2i])
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_true(b.board.butter.has(Vector2i(2, 2)))
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_false(b.board.butter.has(Vector2i(2, 2)))


func test_steam_melts_butter_at_once() -> void:
	var b: Battle = _battle([_card("ladle_lob")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(2, 0))
	b.lay_butter(u, [Vector2i(2, 0), Vector2i(3, 0)] as Array[Vector2i])
	b.give_face(u, Face.Kind.ESSENCE, 0, &"steam")
	BF.act(b, BattleCommand.play(0, u.id, &"ladle_lob", m.id))
	assert_false(b.board.butter.has(Vector2i(2, 0)), "the Steam hit melts its hex")
	assert_true(b.board.butter.has(Vector2i(3, 0)))


func test_at_most_eight_butter_hexes_per_witch() -> void:
	var b: Battle = _witch()
	var u: Unit = b.heroes()[0]
	var hexes: Array[Vector2i] = []
	for q: int in range(-5, 5):
		hexes.append(Vector2i(q, 2))
	b.lay_butter(u, hexes)
	assert_eq(b.board.butter.size(), 8)
	assert_false(b.board.butter.has(Vector2i(-5, 2)), "the oldest melt first")
	assert_false(b.board.butter.has(Vector2i(-4, 2)))
	assert_true(b.board.butter.has(Vector2i(4, 2)))
