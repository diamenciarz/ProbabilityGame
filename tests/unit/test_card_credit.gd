extends GutTest
## Support cards leave a source on the event log: damage prevented, Keen Eye's
## bonus, cooldown time refunded, heals, and Flocking's lamb damage and
## avoided Bumps. The batch bot plays Flocking when a lamb or ally is telegraphed.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _card(id: String) -> CardData:
	return load("res://data/cards/%s.tres" % id) as CardData


func _battle(cards: Array[CardData]) -> Battle:
	var b: Battle = BF.make([BF.hero_class(cards)], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func _play(b: Battle, u: Unit, id: StringName, target: int = -1) -> void:
	for i: int in u.hero.hand.slots.size():
		var k: CardData = u.hero.hand.keepsake_of[i]
		if k != null and k.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	u.hero.volley_count = 0
	BF.act(b, BattleCommand.play(0, u.id, id, target))


func _hit(b: Battle, target: Unit) -> BattleEvent:
	var out: BattleEvent = null
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.DAMAGE):
		if e.target == target.id:
			out = e
	return out


func test_banked_coals_logs_damage_prevented() -> void:
	var b: Battle = _battle([_card("banked_coals")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"banked_coals")
	assert_true(u.has_status(&"banked_coals"))
	var hp: int = u.hp
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	b._deal_damage(m, u, 5, m.id, false, &"hit")
	assert_eq(u.hp, hp - 4, "1 less damage")
	var ev: BattleEvent = _hit(b, u)
	assert_eq(ev.amount, 4)
	assert_eq(ev.prevented.size(), 1)
	assert_eq(ev.prevented[0]["card"], "banked_coals")
	assert_eq(ev.prevented[0]["amount"], 1)
	assert_eq(ev.prevented[0]["hero"], u.id)
	assert_true(ev.dealt_bonus.is_empty())


func test_banked_coals_does_not_reduce_self_damage() -> void:
	var b: Battle = _battle([_card("banked_coals")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"banked_coals")
	var hp: int = u.hp
	b._deal_damage(u, u, 5, u.id, false, &"overheat")
	assert_eq(u.hp, hp - 5, "Overheat is not reduced")
	b._deal_damage(null, u, 3, -1, false, &"recoil")
	assert_eq(u.hp, hp - 8, "Recoil is not reduced")


func _guard_battle() -> Battle:
	var coals: CardData = _card("banked_coals")
	var stoker: ClassData = BF.hero_class([coals], [], 0, null, 32)
	var gauge: GaugeData = GaugeData.new()
	gauge.id = &"boiler"
	gauge.per_damage_taken = 1
	stoker.gauge = gauge
	var ally_cls: ClassData = BF.hero_class([], [], 1, null, 20)
	var b: Battle = BF.make([stoker, ally_cls], 1, BF.arena(6))
	# A monster keeps the fight from ending before the rite is played.
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	return b


func test_banked_coals_guards_an_adjacent_hero() -> void:
	var b: Battle = _guard_battle()
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	_play(b, u, &"banked_coals")
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var ally_hp: int = ally.hp
	var own_hp: int = u.hp
	b._deal_damage(m, ally, 5, m.id, false, &"hit")
	assert_eq(ally.hp, ally_hp - 4, "the ally takes 1 less")
	assert_eq(u.hp, own_hp - 1, "the Stoker takes that 1")
	assert_eq(u.hero.gauge, 2, "1 per HP lost and 1 extra per hit")
	var ev: BattleEvent = _hit(b, ally)
	assert_eq(ev.prevented.size(), 1)
	assert_eq(ev.prevented[0]["card"], "banked_coals")
	assert_eq(ev.prevented[0]["hero"], u.id)
	assert_eq(ev.prevented[0]["amount"], 1)


func test_banked_coals_does_not_guard_at_range_2() -> void:
	var b: Battle = _guard_battle()
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(2, 0))
	_play(b, u, &"banked_coals")
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	var ally_hp: int = ally.hp
	var own_hp: int = u.hp
	b._deal_damage(m, ally, 5, m.id, false, &"hit")
	assert_eq(ally.hp, ally_hp - 5)
	assert_eq(u.hp, own_hp)


func test_banked_coals_downed_does_not_guard() -> void:
	var b: Battle = _guard_battle()
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	_play(b, u, &"banked_coals")
	u.hero.downed = true
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var ally_hp: int = ally.hp
	var own_hp: int = u.hp
	b._deal_damage(m, ally, 5, m.id, false, &"hit")
	assert_eq(ally.hp, ally_hp - 5)
	assert_eq(u.hp, own_hp)


func test_banked_coals_ward_absorbs_the_redirect() -> void:
	var b: Battle = _guard_battle()
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	_play(b, u, &"banked_coals")
	u.ward = 2
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var own_hp: int = u.hp
	b._deal_damage(m, ally, 5, m.id, false, &"hit")
	assert_eq(u.hp, own_hp, "Ward absorbs the redirected 1")
	assert_eq(u.ward, 1)
	assert_eq(u.hero.gauge, 1, "the extra Boiler still ticks on a hit that dealt no HP")


func test_banked_coals_rust_corrodes_the_attacker() -> void:
	var b: Battle = _guard_battle()
	var u: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	var face: Face = b.give_face(u, Face.Kind.ESSENCE, 0, &"rust")
	var cmd: BattleCommand = BattleCommand.play(0, u.id, &"banked_coals", u.id)
	cmd.face_uids = PackedInt32Array([face.uid])
	for i: int in u.hero.hand.slots.size():
		var k: CardData = u.hero.hand.keepsake_of[i]
		if k != null and k.id == &"banked_coals":
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	BF.act(b, cmd)
	assert_true(u.has_status(&"banked_coals_rust"))
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	b._deal_damage(m, ally, 5, m.id, false, &"hit")
	assert_true(m.has_status(&"corroded"), "the redirected hit still rusts the attacker")


func test_keen_eye_bonus_is_its_own_field() -> void:
	var b: Battle = _battle([_card("keen_eye"), BF.strike(&"strike", 2)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(1, 0))
	_play(b, u, &"keen_eye")
	_play(b, u, &"strike", m.id)
	assert_eq(m.hp, 27, "2 plus Keen Eye's 1")
	assert_eq(u.hero.damage_dealt, 3)
	var ev: BattleEvent = _hit(b, m)
	assert_eq(ev.amount, 3)
	assert_eq(ev.source_card, &"strike")
	assert_eq(ev.dealt_bonus.size(), 1)
	assert_eq(ev.dealt_bonus[0]["card"], "keen_eye")
	assert_eq(ev.dealt_bonus[0]["amount"], 1)
	assert_eq(ev.dealt_bonus[0]["hero"], u.id)


func test_change_ringing_logs_refunded_cooldown() -> void:
	var b: Battle = _battle([_card("change_ringing")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"change_ringing")
	assert_true(u.has_status(&"change_ringing"))
	var start: int = b.tick
	BF.advance_to(b, start + 4)
	var refund: int = 0
	var cards: int = 0
	for e: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_REFUND):
		assert_eq(e.source_card, &"change_ringing")
		assert_eq(e.source_hero, u.id)
		refund += e.amount
		cards += 1
	assert_eq(cards, 4, "one refund event per tick the clock ran fast")
	assert_eq(refund, 100, "25 hundredths of a tick, four ticks, one clock")


func test_heal_names_its_source_card() -> void:
	var b: Battle = _battle([_card("second_wind")])
	var u: Unit = b.heroes()[0]
	u.hp = 10
	_play(b, u, &"second_wind")
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(u.hp, 11)
	var heal: BattleEvent = BF.last_of(b, BattleEvent.Type.HEAL)
	assert_eq(heal.source_card, &"second_wind")
	assert_eq(heal.source_hero, u.id)
	assert_eq(heal.amount, 1)


func test_flocking_logs_lamb_damage_and_bumps_avoided() -> void:
	var b: Battle = _battle([_card("flocking")])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"flocking")
	b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(1, 0))
	b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(0, 1))
	var lamb: Unit = b.board.unit_at(Vector2i(1, 0))
	b._bump(lamb, null, 2, u.id, &"bump")
	assert_eq(lamb.hp, 5, "no Bump damage")
	var avoided: BattleEvent = BF.last_of(b, BattleEvent.Type.BUMP_AVOIDED)
	assert_eq(avoided.amount, 2)
	assert_eq(avoided.source_card, &"flocking")
	assert_eq(avoided.source_hero, u.id)
	var m: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	b._deal_damage(m, lamb, 1, m.id, false, &"bite")
	assert_eq(lamb.hp, 4)
	var bite: BattleEvent = _hit(b, lamb)
	assert_eq(bite.flock_taken, 1)
	assert_eq(bite.flock_card, &"flocking")
	assert_eq(bite.flock_hero, u.id)


func test_batch_plays_flocking_when_a_lamb_or_ally_is_telegraphed() -> void:
	var flock: CardData = _card("flocking")
	var b: Battle = _battle([flock])
	var u: Unit = b.heroes()[0]
	b.spawn_summon(u, load("res://data/summons/tin_lamb.tres") as SummonData, Vector2i(1, 0))
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	assert_false(_played(bot.decide(b), &"flocking"), "Jam holds Flocking while nothing is telegraphed")
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(2, 0))
	b._declare(m, m.enemy.intent, 3, [], false)
	assert_true(_played(bot.decide(b), &"flocking"))
	var ally_b: Battle = BF.make([BF.hero_class([flock]), BF.hero_class([])], 1, BF.arena(6))
	ally_b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(ally_b, 1)
	var shepherd: Unit = ally_b.heroes()[0]
	var ally: Unit = ally_b.heroes()[1]
	ally_b.board.place(ally, Vector2i(1, 0))
	var foe: Unit = ally_b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 3)), Vector2i(2, 0))
	ally_b._declare(foe, foe.enemy.intent, 3, [], false)
	var ally_cmds: Array[BattleCommand] = BotPolicy.new(ally_b.rules, "batch").decide(ally_b)
	assert_true(_played(ally_cmds, &"flocking"))
	for c: BattleCommand in ally_cmds:
		if c.card_id == &"flocking":
			assert_eq(c.actor_id, shepherd.id)


func _played(cmds: Array[BattleCommand], id: StringName) -> bool:
	for c: BattleCommand in cmds:
		if c.type == BattleCommand.Type.PLAY_CARD and c.card_id == id:
			return true
	return false
