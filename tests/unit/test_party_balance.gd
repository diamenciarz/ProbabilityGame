extends GutTest
## Old Gloam party scale, the Notary's self-hit redirect, and Adjust the Odds Backlash.
## Party tables are index 0 = 1 hero alive at fight start.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const T := BattleEvent.Type
const RINGS: Array[int] = [1, 2, 2, 3, 3, 4]
const HITS: Array[int] = [1, 1, 2, 2, 3, 3]
const SPAWNS: Array[int] = [1, 2, 4, 7, 8, 10]
const ADD_HP: Array[int] = [0, 0, 150, 300, 350, 400]
const SOONER: Array[int] = [0, 0, 1, 1, 2, 2]
const RING: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const CLUMP_WELLS: Array[Vector2i] = [Vector2i(4, -1), Vector2i(3, 2), Vector2i(-3, -1)]
const CLUMP_RING_CENTRE: Vector2i = Vector2i(0, 2)


func test_party_tables(players: int = use_parameters([1, 2, 3, 4, 5, 6])) -> void:
	var scale: PartyScaleData = load("res://data/party/old_gloam_party.tres") as PartyScaleData
	var index: int = players - 1
	assert_eq(scale.at(scale.toll_rings, players), RINGS[index], "rings at %d" % players)
	assert_eq(scale.at(scale.clapper_hits, players), HITS[index], "hits at %d" % players)
	assert_eq(scale.at(scale.toll_spawns, players), SPAWNS[index], "spawns at %d" % players)
	assert_eq(scale.at(scale.add_hp_percent, players), ADD_HP[index], "add HP at %d" % players)
	assert_eq(scale.at(scale.attention_bells_sooner, players), SOONER[index], "sooner at %d" % players)
	assert_eq(scale.add_cap_base + scale.add_cap_per_player * players, 4 + 4 * players)
	assert_eq(scale.clump_heroes, 2)
	assert_eq(scale.clump_adds, 1)
	assert_eq(scale.clump_add.id, &"spawnling")
	var rings_n: int = RINGS[index]
	assert_eq(HexCoord.rings(Vector2i.ZERO, rings_n).size(), 3 * rings_n * (rings_n + 1))
	if players == 1:
		var one: Array[Vector2i] = HexCoord.ring(Vector2i.ZERO, 1)
		assert_eq(one.size(), 6)
		for h: Vector2i in RING:
			assert_true(one.has(h), "ring 1 matches the authored Toll Ring")


func test_clapper_hits_and_toll_rings(players: int = use_parameters([1, 2, 3, 4, 5, 6])) -> void:
	var party: Array[ClassData] = []
	for _i: int in players:
		party.append(BF.hero_class([], [], 0, null, 400))
	var b: Battle = BF.make(party, 1, BF.arena(6))
	var hits: int = HITS[players - 1]
	for i: int in b.heroes().size():
		var spot: Vector2i = HexCoord.DIRECTIONS[i] if i < hits else Vector2i(0, 5)
		b.board.place(b.heroes()[i], spot)
	var gloam: Unit = b.spawn_monster(load("res://data/enemies/old_gloam.tres") as EnemyData, Vector2i(0, 0))
	gloam.move = 0
	BF.advance_to(b, 1)
	var swing: BattleEvent = BF.events_of(b, T.TELEGRAPH_STARTED)[0]
	assert_eq(swing.key, &"gloam_clapper_swing")
	var struck: int = 0
	for u: Unit in b.heroes():
		if swing.hexes.has(u.hex):
			struck += 1
	assert_eq(struck, hits, "clapper heroes at %d" % players)
	BF.advance_to(b, 2 * b.bell_ticks + 1)
	var ring: BattleEvent = _started(b, &"gloam_toll_ring")
	assert_not_null(ring, "toll ring at %d" % players)
	var rings_n: int = RINGS[players - 1]
	var count: int = 3 * rings_n * (rings_n + 1)
	assert_eq(ring.hexes.size(), count, "ring hexes at %d" % players)
	var centre: Vector2i = Vector2i.ZERO
	for h: Vector2i in ring.hexes:
		centre += h
	centre = centre / count
	assert_false(ring.hexes.has(centre), "the centre stays safe")


func test_each_toll_spawns_the_party_batch(players: int = use_parameters([1, 2, 3, 4, 5, 6])) -> void:
	var party: Array[ClassData] = []
	for _i: int in players:
		party.append(BF.hero_class([], [], 0, null, 400))
	var s: BattleSetup = BF.setup(party)
	s.encounter = load("res://data/encounters/old_gloam.tres") as EncounterData
	var b: Battle = Battle.new(s)
	assert_eq(b.party_at_start, players)
	assert_eq(b.add_alive_cap(), 4 + 4 * players)
	var batch: int = SPAWNS[players - 1]
	BF.advance_to(b, 3 * b.bell_ticks + 1)
	assert_eq(_surfaced(b, &"spawnling"), batch, "first toll at %d" % players)
	assert_lte(_adds(b), b.add_alive_cap())


func test_add_attention_wait_is_sooner(players: int = use_parameters([1, 2, 3, 4, 5, 6])) -> void:
	var rules: RulesData = BF.rules()
	rules.attention_live = 1
	var b: Battle = BF.make([BF.hero_class([], [], 0, null, 400)], 1, BF.arena(6), rules)
	b.party_at_start = players
	var boss_data: EnemyData = BF.enemy(40, BF.intent([Vector2i(1, 0)], 1), 0)
	boss_data.boss = true
	boss_data.id = &"scale_boss"
	boss_data.party_scale = load("res://data/party/old_gloam_party.tres") as PartyScaleData
	var far: Unit = b.spawn_monster(boss_data, Vector2i(6, 0))
	far.move = 0
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(0, 0))
	var bite: IntentData = BF.intent([Vector2i(1, 0)], 3)
	b.spawn_monster(BF.enemy(10, bite, 0), Vector2i(1, 0))
	var step_a: RoutineStepData = RoutineStepData.new()
	step_a.intent = bite
	var step_b: RoutineStepData = RoutineStepData.new()
	step_b.intent = bite
	step_b.rooted = true
	step_b.same_facing = true
	var routine: RoutineData = RoutineData.new()
	routine.id = &"capped_add"
	routine.display_name = "Capped"
	routine.weight = 1
	routine.steps = [step_a, step_b]
	var add_data: EnemyData = BF.enemy(10, bite, 1)
	add_data.routines = [routine]
	var add: Unit = b.spawn_monster(add_data, Vector2i(-2, 0))
	var start: Vector2i = add.hex
	var limit: int = maxi(0, b.rules.routine_wait_bells - SOONER[players - 1])
	assert_eq(b._spawning.attention_wait_limit(add), limit, "wait limit at %d" % players)
	BF.advance_to(b, 1)
	var ended: BattleEvent = BF.last_of(b, T.ROUTINE_ENDED)
	if limit >= 2:
		assert_not_null(add.routine, "patience remains at %d" % players)
		assert_ne(add.hex, start, "a waiting add still steps")
		assert_null(ended)
		BF.advance_to(b, b.bell_ticks + 1)
		assert_null(add.routine)
		assert_eq(BF.last_of(b, T.ROUTINE_ENDED).detail, "waited")
	elif limit == 1:
		assert_null(add.routine, "one bell sooner ends on the first cap")
		assert_ne(add.hex, start, "it still takes the approach step")
		assert_eq(ended.detail, "waited")
	else:
		assert_null(add.routine, "no patience left")
		assert_eq(add.hex, start, "it does not step")
		assert_eq(ended.detail, "waited")


## Solo Notary against one boss. Amend finds no other monster, so the hit
## lands on the attacker. Damage is base 4 + amend 2 + Enrage 3 = 9, then
## 50% with Brace rounding (`damage * percent / 100` = 4). Rounding half-up
## (`(damage * percent + 50) / 100`) would be 5.
func test_solo_notary_vs_lone_boss_redirect_lands_on_the_attacker() -> void:
	var notary: ClassData = load("res://data/classes/notary_of_the_deep.tres") as ClassData
	assert_eq(notary.max_hp, 22)
	assert_eq(notary.redirect_self_percent, 50)
	var b: Battle = BF.make([notary], 1, BF.arena(5))
	var boss_data: EnemyData = BF.enemy(30, BF.intent([Vector2i(1, 0)], 4), 0)
	boss_data.boss = true
	boss_data.id = &"lone_boss"
	var hero: Unit = b.heroes()[0]
	b.board.place(hero, Vector2i(0, 0))
	var boss: Unit = b.spawn_monster(boss_data, Vector2i(1, 0))
	assert_eq(b.heroes().size(), 1)
	assert_eq(b.monsters().size(), 1)
	assert_true(boss.enemy.boss)
	BF.advance_to(b, 1)
	assert_false(b.live_intents_of(boss).is_empty(), "the boss has telegraphed")
	_play(b, hero, &"amend_the_clause", boss.id)
	assert_null(BF.last_of(b, T.COMMAND_REJECTED), "Amend resolves")
	var it: Intent = b.live_intents_of(boss)[0]
	assert_eq(it.self_hit_percent, 50)
	assert_eq(b.intent_hexes(it), [boss.hex] as Array[Vector2i])
	assert_false(b.intent_hexes(it).has(hero.hex))
	var full: int = it.damage + it.bonus_vs_monsters + boss.enrage
	assert_eq(full, 9, "4 + amend 2 + Enrage 3")
	var brace: int = full * notary.redirect_self_percent / 100
	var half_up: int = (full * notary.redirect_self_percent + 50) / 100
	assert_eq(brace, 4)
	assert_eq(half_up, 5)
	BF.advance_to(b, b.bell_ticks + 1)
	assert_eq(boss.max_hp - boss.hp, brace, "Brace rounding, not half-up")
	assert_eq(hero.hp, hero.max_hp, "the Notary is not hit")
	assert_eq(boss.enrage, 0)


func test_adjust_the_odds_backlash_is_capped_at_2_hp_per_bell() -> void:
	var card: CardData = load("res://data/cards/adjust_the_odds.tres") as CardData
	var per: int = 0
	var cap: int = 0
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.FLIP_FACE:
			per = e.backlash
			cap = e.backlash_cap_per_bell
	assert_eq(per, 1, "one Backlash HP per Crack flipped")
	assert_eq(cap, 2, "at most 2 HP per Bell")
	var b: Battle = BF.make([BF.hero_class([card])], 1, BF.arena(6))
	var m: Unit = b.spawn_monster(BF.enemy(40), Vector2i(2, 0))
	BF.advance_to(b, 1)
	var u: Unit = b.heroes()[0]
	var before: int = u.hp
	for _n: int in 3:
		b.give_face(u, Face.Kind.CRACK)
		_play(b, u, &"adjust_the_odds", u.id, 0)
	assert_eq(before - u.hp, cap, "the third Crack deals no further Backlash this Bell")
	assert_eq(m.hp, 40 - 9, "each flip still collects the debt of 3")
	u.hero.tray.clear()
	var pips_hp: int = u.hp
	b.give_face(u, Face.Kind.PIPS, 2)
	_play(b, u, &"adjust_the_odds", u.id, 0)
	assert_eq(u.hp, pips_hp, "a flip that is not a Crack deals no Backlash")
	BF.advance_to(b, b.bell_ticks + 1)
	u.hero.tray.clear()
	b.give_face(u, Face.Kind.CRACK)
	_play(b, u, &"adjust_the_odds", u.id, 0)
	assert_eq(pips_hp - u.hp, per, "the next Bell allows Backlash again")


## One Toll Ring or Clapper Swing. 1 hero: no add. 2 heroes: one Spawnling
## on the first free wellspring, then the next wellspring on the next hit.
## A full add cap spawns nothing. The Last Peal ring uses the same rule.
func test_clump_one_hero_spawns_no_add(which: String = use_parameters(["swing", "ring", "peal"])) -> void:
	var hit: ClumpHit = _clump_resolve(which, 1)
	assert_eq(hit.adds, 0, "%s, 1 hero" % which)
	assert_eq(hit.spawnlings, 0, "%s, 1 hero" % which)


func test_clump_two_heroes_spawn_one_add(which: String = use_parameters(["swing", "ring", "peal"])) -> void:
	var hit: ClumpHit = _clump_resolve(which, 2)
	assert_eq(hit.spawnlings, 1, "%s, one add for the hit" % which)
	assert_eq(hit.hexes[0], CLUMP_WELLS[0], "%s lands on the first wellspring" % which)
	var again: ClumpHit = _clump_resolve(which, 2, true)
	assert_eq(again.spawnlings, 2, "%s, the next hit spawns one more" % which)
	assert_eq(again.hexes[0], CLUMP_WELLS[0], "%s first wellspring" % which)
	assert_eq(again.hexes[1], CLUMP_WELLS[1], "%s second wellspring" % which)


func test_clump_full_cap_spawns_no_add(which: String = use_parameters(["swing", "ring"])) -> void:
	var hit: ClumpHit = _clump_resolve(which, 2, false, true)
	assert_eq(hit.spawnlings, 0, "%s, a full cap spawns nothing" % which)
	assert_eq(hit.adds, hit.cap, "%s stays at the cap" % which)


func test_backswing_does_not_spawn_a_clump_add() -> void:
	var hit: ClumpHit = _clump_resolve("back", 2)
	assert_eq(hit.spawnlings, 0, "Backswing is not a Clapper Swing")


class ClumpHit:
	extends RefCounted
	var spawnlings: int = 0
	var adds: int = 0
	var cap: int = 0
	var hexes: Array[Vector2i] = []


func _clump_resolve(which: String, heroes_caught: int, second: bool = false, fill_cap: bool = false) -> ClumpHit:
	var party: Array[ClassData] = []
	for _i: int in heroes_caught:
		party.append(BF.hero_class([], [], 0, null, 400))
	var b: Battle = BF.make(party, 1, _clump_arena())
	var boss: Unit = b.spawn_monster(load("res://data/enemies/old_gloam.tres") as EnemyData, Vector2i(0, 0))
	boss.move = 0
	assert_eq(boss.hex, Vector2i.ZERO, "the bell stays on its canal hex")
	var data: IntentData = _gloam_intent(_clump_id(which))
	var stand: Array[Vector2i] = _clump_hexes(data, heroes_caught)
	for i: int in heroes_caught:
		b.board.place(b.heroes()[i], stand[i])
	if fill_cap:
		var filler: EnemyData = BF.enemy(40)
		filler.id = &"cap_filler"
		var used: Dictionary[Vector2i, bool] = {boss.hex: true}
		for h: Vector2i in stand:
			used[h] = true
		var probe: Unit = Unit.new()
		var parked: int = 0
		for h: Vector2i in b.board.hexes():
			if parked >= b.add_alive_cap():
				break
			if used.has(h) or not b.board.is_free(probe, h):
				continue
			b.spawn_monster(filler, h)
			parked += 1
		assert_eq(parked, b.add_alive_cap(), "the board holds the cap")
	_declare_and_resolve(b, boss, data)
	if second:
		for i: int in heroes_caught:
			b.board.place(b.heroes()[i], stand[i])
		_declare_and_resolve(b, boss, data)
	var hit: ClumpHit = ClumpHit.new()
	hit.adds = _adds(b)
	hit.cap = b.add_alive_cap()
	for e: BattleEvent in BF.events_of(b, T.SURFACED):
		if e.detail != "clump":
			continue
		hit.spawnlings += 1
		hit.hexes.append(e.hex)
	return hit


func _declare_and_resolve(b: Battle, boss: Unit, data: IntentData) -> void:
	var marked: Array[Vector2i] = []
	if data.anchor == IntentData.Anchor.MARKED:
		for o: Vector2i in data.offsets:
			marked.append(CLUMP_RING_CENTRE + o)
	b._declare(boss, data, 0, marked, false)
	b._intents._resolve_intent(b.intents[b.intents.size() - 1])


func _clump_id(which: String) -> StringName:
	match which:
		"swing":
			return &"gloam_clapper_swing"
		"peal":
			return &"gloam_toll_ring_peal"
		"back":
			return &"gloam_backswing"
		_:
			return &"gloam_toll_ring"


func _clump_hexes(data: IntentData, n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var origin: Vector2i = Vector2i.ZERO if data.anchor == IntentData.Anchor.AIMED else CLUMP_RING_CENTRE
	for i: int in n:
		out.append(origin + data.offsets[i])
	return out


func _gloam_intent(id: StringName) -> IntentData:
	var gloam: EnemyData = load("res://data/enemies/old_gloam.tres") as EnemyData
	for data: IntentData in gloam.listed_intents():
		if data.id == id:
			return data
	return null


func _clump_arena() -> ArenaData:
	var a: ArenaData = BF.arena(5)
	a.canal = [Vector2i(0, 0)]
	a.hero_spawns = [Vector2i(0, 4), Vector2i(0, -4), Vector2i(4, 2), Vector2i(-4, 2), Vector2i(-4, -2), Vector2i(4, -3)]
	var wells: Array[Vector2i] = []
	for h: Vector2i in CLUMP_WELLS:
		wells.append(h)
	a.wellsprings = wells
	return a


## FightRunner is the path tools/sim_runner.gd uses. party_at_start comes from
## the heroes alive when the battle is built, not from a test assigning it.
func test_sim_runner_reports_old_gloam_party_scale(players: int = use_parameters([4, 6])) -> void:
	var index: int = players - 1
	var batch: Dictionary = FightRunner.run_batch(1, 42, {
		"players": players,
		"encounter": "old_gloam",
		"bot": "batch",
		"max_seconds": 16.0,
		# A mixed party (no class twice in a campaign): six Stokers can burn
		# each other down before the first toll rings.
		"classes": ["stoker", "kitchen_witch"],
	})
	var results: Array = batch["results"]
	var fight: Dictionary = results[0]
	assert_eq(int(fight["party_at_start"]), players, "sim sets party_at_start at %d" % players)
	assert_eq(int(fight["add_cap"]), 4 + 4 * players, "add cap at %d" % players)
	var rules: RulesData = load("res://data/rules/core_rules.tres") as RulesData
	assert_eq(int(fight["attention_wait"]), maxi(0, rules.routine_wait_bells - SOONER[index]), "attention wait at %d" % players)
	var rings: Array = fight["toll_rings"]
	assert_gt(rings.size(), 0, "a toll rang at %d" % players)
	for n: Variant in rings:
		assert_eq(int(n), RINGS[index], "ring count at %d" % players)
	var swings: Array = fight["clapper_hits"]
	assert_gt(swings.size(), 0, "a clapper swing at %d" % players)
	var spawned: Array = fight["toll_spawns"]
	assert_gt(spawned.size(), 0, "a toll spawned adds at %d" % players)
	assert_eq(int(spawned[0]), SPAWNS[index], "first toll batch at %d" % players)


func test_standard_sim_omits_party_scale_fields() -> void:
	var plain: Dictionary = FightRunner.run_batch(1, 42, {"max_seconds": 1.0})
	var results: Array = plain["results"]
	var fight: Dictionary = results[0]
	assert_false(fight.has("party_at_start"))
	assert_false(fight.has("add_cap"))
	assert_false(fight.has("attention_wait"))
	assert_false(fight.has("toll_rings"))
	assert_false(fight.has("clapper_hits"))
	assert_false(fight.has("toll_spawns"))


func _play(b: Battle, u: Unit, id: StringName, target: int, option: int = -1) -> void:
	for i: int in u.hero.hand.slots.size():
		var keep: CardData = u.hero.hand.keepsake_of[i]
		if keep != null and keep.id == id:
			u.hero.hand.clocks[i].reset(b.tick)
			u.hero.hand.fill(i, b.rng)
	var cmd: BattleCommand = BattleCommand.play(0, u.id, id, target)
	if option >= 0:
		cmd.option = option
	BF.act(b, cmd)


func _started(b: Battle, key: StringName) -> BattleEvent:
	var found: BattleEvent = null
	for e: BattleEvent in BF.events_of(b, T.TELEGRAPH_STARTED):
		if e.key == key:
			found = e
	return found


func _surfaced(b: Battle, key: StringName) -> int:
	var n: int = 0
	for e: BattleEvent in BF.events_of(b, T.SURFACED):
		if e.key == key and e.detail != "clump":
			n += 1
	return n


func _adds(b: Battle) -> int:
	var n: int = 0
	for m: Unit in b.monsters():
		if m.enemy == null or not m.enemy.boss:
			n += 1
	return n
