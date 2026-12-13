extends GutTest
## Criterion 3: telegraph then execute, 2.5/5/10 s delays from data, area
## targeting on hexes, friendly fire and monster-on-monster hits (core rules 6, 7).

const BF := preload("res://tests/helpers/battle_fixture.gd")
const K := EffectData.Kind


func _resolved_ticks(b: Battle, owner: Unit) -> Array[int]:
	var out: Array[int] = []
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.TELEGRAPH_RESOLVED):
		if e.actor == owner.id:
			out.append(e.tick)
	return out


func test_standard_intent_resolves_five_seconds_later() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 2)), Vector2i(1, 0))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(_resolved_ticks(b, m), [b.bell_ticks, 2 * b.bell_ticks])
	var started: BattleEvent = BF.events_of(b, BattleEvent.Type.TELEGRAPH_STARTED)[0]
	assert_eq(started.tick, 0)
	assert_eq(started.hexes, [Vector2i(0, 0)] as Array[Vector2i], "aimed at the hero's hex")


func test_slow_intent_resolves_ten_seconds_later_and_blocks_new_ones() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 2, IntentData.Speed.SLOW)), Vector2i(1, 0))
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(_resolved_ticks(b, m), [2 * b.bell_ticks])
	var declared: int = 0
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.TELEGRAPH_STARTED):
		if e.actor == m.id and e.tick < 2 * b.bell_ticks:
			declared += 1
	assert_eq(declared, 1, "a Slow intent declares nothing else meanwhile")


func test_snap_intent_resolves_on_the_half_bell_and_respects_its_limit() -> void:
	var e: EnemyData = BF.enemy(30, BF.intent([Vector2i(1, 0)], 6, IntentData.Speed.SLOW))
	e.elite = true
	e.snap_intent = BF.intent([Vector2i(1, 0)], 3, IntentData.Speed.SNAP)
	var b: Battle = BF.make([BF.hero_class()])
	var m: Unit = b.spawn_monster(e, Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, b.half_ticks + 1)
	assert_eq(_resolved_ticks(b, m), [b.half_ticks])
	assert_eq(hero.hp, hero.max_hp - 3)
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	var snaps: int = 0
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.TELEGRAPH_STARTED):
		if ev.actor == m.id and ev.detail == "snap" and ev.tick < 3 * b.bell_ticks:
			snaps += 1
	assert_eq(snaps, 1, "at most one Snap per 3 Bells")


func test_delays_are_data_driven() -> void:
	var r: RulesData = BF.rules()
	r.slow_delay_bells = 3
	var b: Battle = BF.make([BF.hero_class()], 1, null, r)
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 2, IntentData.Speed.SLOW)), Vector2i(1, 0))
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_eq(_resolved_ticks(b, m), [3 * b.bell_ticks])


func test_aimed_intent_hits_whatever_is_there_including_monsters() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var line3: IntentData = BF.intent([Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], 4)
	var lamprey: Unit = b.spawn_monster(BF.enemy(30, line3), Vector2i(3, 0))
	var bystander: Unit = b.spawn_monster(BF.enemy(10), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.hp, hero.max_hp - 4)
	assert_eq(bystander.hp, 6, "monster-on-monster damage is full damage")
	assert_eq(BF.events_of(b, BattleEvent.Type.TURNABOUT).size(), 1)
	var turnabout: int = 0
	for f: Face in hero.hero.tray:
		if f.label() == "force_2" and f.die == null:
			turnabout += 1
	assert_eq(turnabout, 1, "Turnabout gives every hero a force x2 face")
	assert_true(lamprey.alive)


func test_moving_out_of_the_hexes_dodges_the_attack() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 30)
	BF.act(b, BattleCommand.step_to(0, hero.id, Vector2i(-1, 0)))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.hp, hero.max_hp)


func test_marked_area_hits_fixed_hexes_even_if_the_monster_moves() -> void:
	var cluster: IntentData = BF.intent([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], 3, IntentData.Speed.STANDARD, IntentData.Anchor.MARKED, 4)
	var b: Battle = BF.make([BF.hero_class(), BF.hero_class()])
	var singer: Unit = b.spawn_monster(BF.enemy(20, cluster), Vector2i(3, 0))
	b.step()
	var marked: Array[Vector2i] = BF.events_of(b, BattleEvent.Type.TELEGRAPH_STARTED)[0].hexes
	assert_eq(marked.size(), 3)
	assert_true(marked.has(b.heroes()[0].hex) or marked.has(b.heroes()[1].hex))
	b.board.place(singer, Vector2i(3, -3))
	var hit_before: int = 0
	for h: Unit in b.heroes():
		if marked.has(h.hex):
			hit_before += 1
	BF.advance_to(b, b.bell_ticks + 1)
	var hurt: int = 0
	for h: Unit in b.heroes():
		if h.hp < h.max_hp:
			hurt += 1
	assert_eq(hurt, hit_before)


func test_hero_cards_hit_allies_for_full_damage() -> void:
	var blast: CardData = BF.card(&"blast", CardData.Group.ARTS, 4.0, CardData.Target.RADIUS, 0, [BF.effect(K.DAMAGE, 4)])
	blast.area = 2
	var b: Battle = BF.make([BF.hero_class([blast]), BF.hero_class()])
	var m: Unit = b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	var a: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	BF.act(b, BattleCommand.play(0, a.id, &"blast"))
	assert_eq(m.hp, 16)
	assert_eq(ally.hp, ally.max_hp - 4, "friendly fire is full damage")


func test_gentle_fire_halves_friendly_damage() -> void:
	var blast: CardData = BF.card(&"blast", CardData.Group.ARTS, 4.0, CardData.Target.RADIUS, 0, [BF.effect(K.DAMAGE, 4)])
	blast.area = 2
	var s: BattleSetup = BF.setup([BF.hero_class([blast]), BF.hero_class()])
	s.modifiers.append(load("res://data/modifiers/gentle_fire.tres") as ModifierData)
	var b: Battle = Battle.new(s)
	b.spawn_monster(BF.enemy(20), Vector2i(1, 0))
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"blast"))
	assert_eq(b.heroes()[1].hp, b.heroes()[1].max_hp - 2)


func test_killing_the_monster_cancels_its_intent() -> void:
	var b: Battle = BF.make([BF.hero_class([BF.strike(&"kill", 50, 3.0, 1)])])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, &"kill", m.id))
	assert_eq(BF.events_of(b, BattleEvent.Type.TELEGRAPH_CANCELLED).size(), 1)
	assert_true(b.intents.is_empty())


func test_lulled_delays_each_intent_once() -> void:
	var lull: CardData = BF.card(&"lull", CardData.Group.ARTS, 2.5, CardData.Target.UNIT, 3, [])
	var e: EffectData = BF.effect(K.APPLY_ELEMENT, 1)
	e.element = &"milk"
	lull.effects = [e]
	var b: Battle = BF.make([BF.hero_class([lull])])
	var m: Unit = b.spawn_monster(BF.enemy(20, BF.intent([Vector2i(1, 0)], 3)), Vector2i(1, 0))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 10)
	BF.act(b, BattleCommand.play(0, hero.id, &"lull", m.id))
	BF.advance_to(b, 100)
	BF.act(b, BattleCommand.play(0, hero.id, &"lull", m.id))
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(hero.hp, hero.max_hp, "delayed past Bell 1")
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	assert_eq(hero.hp, hero.max_hp - 3, "a second Lull cannot delay it again")


func test_push_into_canal_drowns_small_monsters_and_bumps_into_walls() -> void:
	var a: ArenaData = BF.arena()
	a.canal = [Vector2i(3, 0)]
	a.walls = [Vector2i(0, 3)]
	var shove: CardData = BF.card(&"shove", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.PUSH, 2)])
	var b: Battle = BF.make([BF.hero_class([shove, BF.card(&"shove2", CardData.Group.ARTS, 3.0, CardData.Target.UNIT, 2, [BF.effect(K.PUSH, 3)])])], 1, a)
	var small: Unit = b.spawn_monster(BF.enemy(5), Vector2i(1, 0))
	var big: Unit = b.spawn_monster(BF.enemy(20), Vector2i(0, 1))
	var hero: Unit = b.heroes()[0]
	BF.advance_to(b, 1)
	BF.act(b, BattleCommand.play(0, hero.id, &"shove", small.id))
	assert_false(small.alive, "max HP 6 or less drowns")
	assert_eq(BF.events_of(b, BattleEvent.Type.DROWNED).size(), 1)
	assert_eq(hero.hero.damage_dealt, 5, "the drowned monster's HP is credited")
	BF.act(b, BattleCommand.play(0, hero.id, &"shove2", big.id))
	assert_eq(big.hex, Vector2i(0, 2), "stopped by the wall")
	assert_eq(big.hp, 18, "Bump: 1 per hex of push remaining")
