extends GutTest
## Fuse N (core rules 5.9): the countdown, the tick it resolves, friendly
## fire against whoever is standing there, and a Downed caster.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _wick(id: StringName, damage: int = 4, seconds: float = 2.5) -> CardData:
	var c: CardData = BF.card(id, CardData.Group.ARTS, 4.0, CardData.Target.UNIT, 3, [BF.effect(EffectData.Kind.DAMAGE, damage)])
	c.fuse_seconds = seconds
	return c


func _line(id: StringName, damage: int, seconds: float = 2.5) -> CardData:
	var c: CardData = BF.card(id, CardData.Group.ARTS, 4.0, CardData.Target.LINE, 0, [BF.effect(EffectData.Kind.DAMAGE, damage)])
	c.area = 3
	c.fuse_seconds = seconds
	return c


func _kick(amount: int) -> DrawbackData:
	var d: DrawbackData = DrawbackData.new()
	d.kind = DrawbackData.Kind.KICK
	d.amount = amount
	return d


## One hero at tick 1, plus `allies` more with empty hands. A monster is
## already on the board, so the first tick does not end the fight.
func _battle(cards: Array[CardData], allies: int = 0, at: Vector2i = Vector2i(2, 0), hp: int = 30) -> Battle:
	var classes: Array[ClassData] = [BF.hero_class(cards)]
	for i: int in allies:
		classes.append(BF.hero_class())
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(hp), at)
	BF.advance_to(b, 1)
	return b


func _play(b: Battle, u: Unit, card: StringName, target: int = -1, dir: int = 0) -> void:
	BF.act(b, BattleCommand.play(0, u.id, card, target, Vector2i.ZERO, dir))


func _resolve_at(b: Battle, lit_tick: int, seconds: float) -> int:
	return lit_tick + b.rules.seconds_to_ticks(seconds)


func test_countdown_ticks_down_and_pause_freezes_it() -> void:
	var b: Battle = _battle([_wick(&"wick")])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, u, &"wick", m.id)
	assert_eq(m.hp, hp, "a Fuse deals nothing when it is lit")
	var shown: Array[FuseTelegraph] = b.fuse_telegraphs()
	assert_eq(shown.size(), 1)
	var delay: int = b.rules.seconds_to_ticks(2.5)
	assert_eq(shown[0].countdown_ticks, delay - 1, "the play step has already advanced the clock")
	assert_eq(shown[0].player_slot, 1)
	assert_eq(shown[0].colour, AssetLookup.fuse_colour(1))
	assert_eq(shown[0].caster_id, u.id)
	b.step()
	assert_eq(b.fuse_telegraphs()[0].countdown_ticks, delay - 2)
	var frozen: int = b.fuse_telegraphs()[0].countdown_ticks
	var tick: int = b.tick
	b.submit(BattleCommand.pause_by(0))
	for _n: int in 4:
		b.step()
		assert_eq(b.tick, tick)
	assert_true(b.clock.paused)
	assert_eq(b.fuse_telegraphs()[0].countdown_ticks, frozen, "pause freezes the countdown")


func test_resolves_on_the_countdown_tick() -> void:
	var b: Battle = _battle([_wick(&"wick", 4)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var hp: int = m.hp
	_play(b, u, &"wick", m.id)
	var at: int = _resolve_at(b, 1, 2.5)
	assert_eq(at, 76)
	BF.advance_to(b, at)
	assert_eq(b.tick, at)
	assert_eq(m.hp, hp, "still waiting on the tick it is due")
	b.step()
	assert_eq(m.hp, hp - 4)
	var hit: BattleEvent = BF.last_of(b, BattleEvent.Type.DAMAGE)
	assert_eq(hit.tick, at)
	assert_eq(hit.key, &"wick")
	assert_eq(b.fuse_telegraphs().size(), 0)


func test_bell_tick_resolves_before_monster_intents() -> void:
	var card: CardData = _wick(&"wick", 1)
	var b: Battle = BF.make([BF.hero_class([card])], 1, BF.arena(6))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.spawn_monster(BF.enemy(30, BF.intent([Vector2i(1, 0)], 1)), Vector2i(2, 0))
	BF.advance_to(b, b.half_ticks)
	_play(b, u, &"wick", m.id)
	assert_eq(_resolve_at(b, b.half_ticks, 2.5), b.bell_ticks)
	BF.advance_to(b, b.bell_ticks)
	assert_eq(m.hp, 30)
	var start: int = b.events.size()
	b.step()
	var damage_i: int = -1
	var bell_i: int = -1
	var intent_i: int = -1
	for i: int in range(start, b.events.size()):
		var e: BattleEvent = b.events[i]
		if e.type == BattleEvent.Type.DAMAGE and e.key == &"wick":
			damage_i = i
			assert_eq(e.tick, b.bell_ticks)
		elif e.type == BattleEvent.Type.BELL and bell_i < 0:
			bell_i = i
		elif e.type == BattleEvent.Type.TELEGRAPH_RESOLVED and intent_i < 0:
			intent_i = i
	assert_gt(damage_i, -1, "the Fuse hits")
	assert_gt(bell_i, damage_i, "before the Bell")
	assert_gt(intent_i, damage_i, "before the monster intent")
	assert_eq(m.hp, 29, "the monster survives to resolve its intent")


func test_same_tick_fuses_resolve_in_lighting_order() -> void:
	var b: Battle = _battle([_wick(&"wick_a", 1), _wick(&"wick_b", 3)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	var t: int = b.tick
	b.submit(BattleCommand.play(t, u.id, &"wick_a", m.id))
	b.submit(BattleCommand.play(t, u.id, &"wick_b", m.id))
	b.step()
	assert_eq(m.hp, 30)
	assert_eq(b.fuse_telegraphs().size(), 2)
	var at: int = _resolve_at(b, t, 2.5)
	BF.advance_to(b, at)
	var start: int = b.events.size()
	b.step()
	var keys: Array[StringName] = []
	for i: int in range(start, b.events.size()):
		var e: BattleEvent = b.events[i]
		if e.type == BattleEvent.Type.DAMAGE and (e.key == &"wick_a" or e.key == &"wick_b"):
			keys.append(e.key)
	assert_eq(keys, [&"wick_a", &"wick_b"] as Array[StringName])
	assert_lt(m.hp, 30, "both hits land; a Volley may raise the second")


func test_friendly_fire_hits_whoever_is_there() -> void:
	var b: Battle = _battle([_line(&"blast", 4)], 1)
	var caster: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var m: Unit = b.monsters()[0]
	var caster_hp: int = caster.hp
	var ally_hp: int = ally.hp
	_play(b, caster, &"blast", -1, 0)
	assert_eq(m.hp, 30, "not at the play")
	assert_eq(ally.hp, ally_hp)
	var shown: Array[FuseTelegraph] = b.fuse_telegraphs()
	assert_eq(shown.size(), 1)
	assert_true(shown[0].hexes.has(Vector2i(1, 0)))
	assert_true(shown[0].hexes.has(Vector2i(2, 0)))
	assert_true(shown[0].hexes.has(Vector2i(3, 0)))
	b.board.place(ally, Vector2i(1, 0))
	b.board.place(m, Vector2i(0, 1))
	BF.advance_to(b, _resolve_at(b, 1, 2.5))
	b.step()
	assert_eq(ally.hp, ally_hp - 4, "the ally walked into the line")
	assert_eq(m.hp, 30, "the monster left it")
	assert_eq(caster.hp, caster_hp, "the caster was never on the line")


func test_friendly_fire_uses_the_percent() -> void:
	var b: Battle = _battle([_line(&"blast", 4)], 1)
	var caster: Unit = b.heroes()[0]
	var ally: Unit = b.heroes()[1]
	var ally_hp: int = ally.hp
	_play(b, caster, &"blast", -1, 0)
	b.friendly_percent = 50
	b.board.place(ally, Vector2i(1, 0))
	BF.advance_to(b, _resolve_at(b, 1, 2.5))
	b.step()
	assert_eq(ally.hp, ally_hp - 2)


func test_downed_caster_snuffs_the_fuse() -> void:
	var card: CardData = _wick(&"wick", 4)
	card.drawbacks = [_kick(1)]
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	u.hero.last_breath = false
	var m: Unit = b.monsters()[0]
	_play(b, u, &"wick", m.id)
	assert_eq(b.fuse_telegraphs().size(), 1)
	b._deal_damage(null, u, u.hp, -1, false, &"test")
	assert_true(u.hero.downed)
	var snuff: BattleEvent = BF.last_of(b, BattleEvent.Type.FUSE_SNUFFED)
	assert_not_null(snuff)
	assert_eq(snuff.detail, "downed")
	assert_eq(b.fuse_telegraphs().size(), 0)
	var hp: int = m.hp
	BF.advance_to(b, _resolve_at(b, 1, 2.5) + 1)
	assert_eq(m.hp, hp, "a snuffed Fuse does not hit")
	assert_eq(BF.events_of(b, BattleEvent.Type.KICKED).size(), 0, "its Kick is not paid")


func test_a_hit_that_does_not_down_leaves_the_fuse() -> void:
	var b: Battle = _battle([_wick(&"wick", 4)])
	var u: Unit = b.heroes()[0]
	u.hero.last_breath = false
	var m: Unit = b.monsters()[0]
	_play(b, u, &"wick", m.id)
	b._deal_damage(null, u, 1, -1, false, &"test")
	assert_false(u.hero.downed)
	assert_eq(b.fuse_telegraphs().size(), 1)
	BF.advance_to(b, _resolve_at(b, 1, 2.5))
	b.step()
	assert_eq(m.hp, 26)


func test_third_fuse_is_refused() -> void:
	var cards: Array[CardData] = [_wick(&"a", 1), _wick(&"b", 1), _wick(&"c", 1)]
	var b: Battle = _battle(cards)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_play(b, u, &"a", m.id)
	_play(b, u, &"b", m.id)
	assert_eq(b.fuse_telegraphs().size(), 2)
	_play(b, u, &"c", m.id)
	var rejected: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_eq(rejected.detail, "too many fuses")
	assert_eq(b.fuse_telegraphs().size(), 2)


func test_attention_refuses_a_fuse_on_a_full_ally() -> void:
	var b: Battle = _battle([_line(&"blast", 4)], 1)
	b.rules.attention_live = 0
	var ally: Unit = b.heroes()[1]
	b.board.place(ally, Vector2i(1, 0))
	_play(b, b.heroes()[0], &"blast", -1, 0)
	var rejected: BattleEvent = BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED)
	assert_eq(rejected.detail, "attention %d" % ally.id)
	assert_eq(b.fuse_telegraphs().size(), 0)


func test_clung_follows_the_unit() -> void:
	var b: Battle = _battle([_wick(&"wick", 4)])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_play(b, u, &"wick", m.id)
	b.board.place(m, Vector2i(3, -1))
	BF.advance_to(b, _resolve_at(b, 1, 2.5))
	b.step()
	assert_eq(m.hp, 26)
	assert_eq(m.hex, Vector2i(3, -1))


func test_clung_fizzles_when_the_unit_dies() -> void:
	var b: Battle = _battle([_wick(&"wick", 4)], 0, Vector2i(2, 0), 4)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_play(b, u, &"wick", m.id)
	b._deal_damage(null, m, m.hp, -1, false, &"test")
	b.step()
	var fizzled: BattleEvent = BF.last_of(b, BattleEvent.Type.FUSE_FIZZLED)
	assert_not_null(fizzled)
	assert_eq(fizzled.detail, "anchor")
	assert_eq(b.fuse_telegraphs().size(), 0)
	assert_eq(BF.events_of(b, BattleEvent.Type.FUSE_RESOLVED).size(), 0)


func test_carried_moves_with_the_caster_and_canal_snuffs_it() -> void:
	var card: CardData = BF.card(&"ring", CardData.Group.ARTS, 4.0, CardData.Target.ADJACENT, 0, [BF.effect(EffectData.Kind.DAMAGE, 1)])
	card.fuse_seconds = 2.5
	card.fuse_anchor = CardData.FuseAnchor.CARRIED
	var b: Battle = _battle([card], 0, Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_play(b, u, &"ring")
	assert_eq(m.hp, 30)
	b.board.place(u, Vector2i(2, 0))
	BF.advance_to(b, _resolve_at(b, 1, 2.5))
	b.step()
	assert_eq(m.hp, 29, "the ring moved with the caster")
	var wet: Battle = _battle([card])
	var hero: Unit = wet.heroes()[0]
	_play(wet, hero, &"ring")
	wet.board.set_cell(hero.hex, Board.Cell.CANAL)
	wet.step()
	var snuff: BattleEvent = BF.last_of(wet, BattleEvent.Type.FUSE_SNUFFED)
	assert_eq(snuff.detail, "canal")
	assert_eq(wet.fuse_telegraphs().size(), 0)


func test_sealed_carried_resolves_in_the_canal() -> void:
	var card: CardData = BF.card(&"sealed", CardData.Group.ARTS, 4.0, CardData.Target.ADJACENT, 0, [BF.effect(EffectData.Kind.DAMAGE, 1)])
	card.fuse_seconds = 2.5
	card.fuse_anchor = CardData.FuseAnchor.CARRIED
	card.fuse_sealed = true
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	_play(b, u, &"sealed")
	var lit: int = 1
	b.board.set_cell(u.hex, Board.Cell.CANAL)
	b.step()
	assert_eq(b.fuse_telegraphs().size(), 1)
	BF.advance_to(b, _resolve_at(b, lit, 2.5))
	b.step()
	assert_not_null(BF.last_of(b, BattleEvent.Type.FUSE_RESOLVED))
	assert_eq(BF.events_of(b, BattleEvent.Type.FUSE_SNUFFED).size(), 0)


func test_empty_charge_socket_gutters() -> void:
	var card: CardData = _wick(&"wick", 4)
	card.cooldown_seconds = 4.0
	var socket: SocketData = SocketData.new()
	socket.kind = SocketData.Kind.PIPS
	socket.charge = true
	card.sockets = [socket]
	var b: Battle = _battle([card])
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_play(b, u, &"wick", m.id)
	BF.advance_to(b, 46)
	assert_eq(m.hp, 30)
	b.step()
	assert_eq(m.hp, 30)
	assert_not_null(BF.last_of(b, BattleEvent.Type.FUSE_GUTTERED))
	assert_eq(b.fuse_telegraphs().size(), 0)
	assert_eq(BF.events_of(b, BattleEvent.Type.FUSE_RESOLVED).size(), 0)
	assert_eq(u.hero.hand.clocks[0].remaining, 15 * GroupState.SCALE)
