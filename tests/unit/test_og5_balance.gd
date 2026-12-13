extends GutTest
## Lock Swim's every-second canal cost, a lamp's placement damage, Old
## Gloam's party-scale adds.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const SPAWNS: Array[int] = [1, 2, 4, 7, 8, 10]
const ADD_HP: Array[int] = [0, 0, 150, 300, 350, 400]


func _canal(b: Battle) -> void:
	for q: int in range(0, 7):
		b.board.set_cell(Vector2i(q, 0), Board.Cell.CANAL)


func _move(b: Battle, to: Vector2i) -> void:
	b.heroes()[0].hero.group(&"move").reset(b.tick)
	BF.act(b, BattleCommand.move(0, b.heroes()[0].id, to))


func _quiet() -> IntentData:
	return BF.intent([] as Array[Vector2i], 0)


func _marked(id: StringName, damage: int) -> IntentData:
	var data: IntentData = BF.intent([] as Array[Vector2i], damage, IntentData.Speed.STANDARD, IntentData.Anchor.MARKED)
	data.id = id
	return data


## Caster with a quiet intent, so its own telegraph hits nobody.
func _caster(b: Battle, at: Vector2i) -> Unit:
	return b.spawn_monster(BF.enemy(40, _quiet(), 0), at)


func _declare(b: Battle, owner: Unit, data: IntentData, hexes: Array[Vector2i]) -> int:
	b._declare(owner, data, 0, hexes, false)
	return b.intents[b.intents.size() - 1].uid


func test_second_canal_swim_costs_one_hp() -> void:
	var c: ClassData = load("res://data/classes/lockkeeper.tres") as ClassData
	var b: Battle = BF.make([c], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	_canal(b)
	_move(b, Vector2i(4, 0))
	assert_eq(u.hex, Vector2i(4, 0))
	assert_eq(u.hero.canal_swims, 1)
	assert_eq(u.hp, u.max_hp, "the first canal swim is free")
	_move(b, Vector2i(4, 1))
	assert_eq(u.hex, Vector2i(4, 1))
	assert_eq(u.hero.canal_swims, 1, "a street step does not count")
	assert_eq(u.hp, u.max_hp - 1, "the wade out of the canal costs Recoil 1")
	_move(b, Vector2i(4, 0))
	assert_eq(u.hex, Vector2i(4, 0))
	assert_eq(u.hero.canal_swims, 2)
	assert_eq(u.hp, u.max_hp - 3, "the wade in costs Recoil 1, and the second canal swim 1 HP")
	var paid: int = 0
	for e: BattleEvent in BF.events_of(b, T.DAMAGE):
		if e.key == &"canal_swim":
			paid += 1
			assert_eq(e.amount, 1)
			assert_eq(e.target, u.id)
	assert_eq(paid, 1)
	_move(b, Vector2i(6, 0))
	assert_eq(u.hex, Vector2i(6, 0))
	assert_eq(u.hero.canal_swims, 3)
	assert_eq(u.hp, u.max_hp - 3, "the third canal swim is free")


func test_lamp_deals_one_to_each_adjacent_monster() -> void:
	var lamp: CardData = load("res://data/cards/light_a_lamp.tres") as CardData
	var b: Battle = BF.make([BF.hero_class([lamp])], 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 1)
	var near: Unit = b.spawn_monster(BF.enemy(30), Vector2i(3, 0))
	var far: Unit = b.spawn_monster(BF.enemy(30), Vector2i(4, 0))
	BF.act(b, BattleCommand.play(0, b.heroes()[0].id, lamp.id, -1, Vector2i(2, 0)))
	assert_eq(near.hp, 29, "adjacent to the lamp")
	assert_eq(far.hp, 30, "two hexes away")
	var hit: BattleEvent = BF.last_of(b, T.DAMAGE)
	assert_eq(hit.target, near.id)
	assert_eq(hit.amount, 1)
	assert_eq(hit.key, &"lamp")
	assert_eq(hit.source_card, lamp.id)


func test_old_gloam_add_hp_spawns_and_cap(players: int = use_parameters([1, 4, 6])) -> void:
	var party: Array[ClassData] = []
	for _i: int in players:
		party.append(BF.hero_class([], [], 0, null, 400))
	var s: BattleSetup = BF.setup(party)
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var b: Battle = Battle.new(s)
	var index: int = players - 1
	assert_eq(b.add_alive_cap(), 4 + 4 * players, "cap at %d" % players)
	var boss: Unit = b.monsters()[0]
	assert_eq(boss.max_hp, 45 * (players + 1), "the boss is not on the add HP table")
	var hp: int = roundi(5.0 * (1.0 + float(ADD_HP[index]) / 100.0))
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	var spawned: int = 0
	for e: BattleEvent in BF.events_of(b, T.SURFACED):
		if e.key != &"spawnling" or e.detail == "clump":
			continue
		spawned += 1
		assert_eq(e.amount, hp, "spawnling HP at %d players" % players)
	assert_eq(spawned, SPAWNS[index], "toll batch at %d players" % players)


func _answer_rules() -> RulesData:
	var r: RulesData = BF.rules()
	r.answer_main_bonus = 1
	return r


func test_another_heros_answer_spares_everyone_in_the_telegraph() -> void:
	var card: CardData = BF.strike(&"strike", 2, 3.0, 3)
	var b: Battle = BF.make([BF.hero_class([card]), BF.hero_class()], 1, BF.arena(6), _answer_rules())
	var answerer: Unit = b.heroes()[0]
	var bystander: Unit = b.heroes()[1]
	b.board.place(bystander, Vector2i(0, 1))
	var dummy: Unit = b.spawn_monster(BF.enemy(30, _quiet(), 0), Vector2i(1, 0))
	var caster: Unit = _caster(b, Vector2i(3, 0))
	BF.advance_to(b, 1)
	var cover: Array[Vector2i] = [answerer.hex, bystander.hex, dummy.hex] as Array[Vector2i]
	_declare(b, caster, _marked(&"shared_blast", 4), cover)
	BF.act(b, BattleCommand.play(0, answerer.id, card.id, dummy.id))
	var notices: Array[BattleEvent] = BF.events_of(b, T.TELEGRAPH_ANSWERED)
	assert_eq(notices.size(), 1)
	assert_eq(notices[0].actor, answerer.id)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(bystander.hp, bystander.max_hp - 4, "the bystander was hit")


func test_telegraph_answered_is_not_in_the_hash() -> void:
	var strike: CardData = BF.strike(&"strike", 2, 3.0, 3)
	var jab: CardData = BF.strike(&"jab", 1, 3.0, 3)
	var b: Battle = BF.make([BF.hero_class([strike, jab])], 1, BF.arena(6), _answer_rules())
	var hero: Unit = b.heroes()[0]
	var dummy: Unit = b.spawn_monster(BF.enemy(30, _quiet(), 0), Vector2i(1, 0))
	var caster: Unit = _caster(b, Vector2i(3, 0))
	BF.advance_to(b, 1)
	var uid: int = _declare(b, caster, _marked(&"answered_blast", 2), [dummy.hex] as Array[Vector2i])
	BF.act(b, BattleCommand.play(0, hero.id, strike.id, dummy.id))
	BF.act(b, BattleCommand.play(0, hero.id, jab.id, dummy.id))
	var answered: Array[BattleEvent] = BF.events_of(b, T.TELEGRAPH_ANSWERED)
	assert_eq(answered.size(), 1, "once, the first time it becomes answered")
	assert_eq(answered[0].actor, hero.id)
	assert_eq(answered[0].amount, uid)
	assert_eq(answered[0].key, &"answered_blast")
	var with_events: String = BattleStateHash.of(b)
	var kept: Array[BattleEvent] = []
	for e: BattleEvent in b.events:
		if e.type != T.TELEGRAPH_ANSWERED:
			kept.append(e)
	b.events = kept
	assert_eq(BattleStateHash.of(b), with_events, "the notice is not in the state hash")
