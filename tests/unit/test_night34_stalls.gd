extends GutTest
## Night 3 and Night 4 smoke stalls: a hero whose Move does not shorten the
## gap (Substitution swaps, Ride the Wheel rolls the wrong way) stood still
## while the last foe would not walk into card range. No fight here may go
## 30 s with no progress, and the foe must actually be reached.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const QUIET_LIMIT: float = 30.0
const DRIVE_SECONDS: float = 45.0


func _fight(class_id: String, enemy_path: String, gap: int) -> Dictionary:
	var rules: RulesData = BF.auto_rules()
	BF.neutral_difficulty(rules)
	var cls: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
	var b: Battle = BF.make([cls], 1, BF.arena(8), rules)
	var u: Unit = b.heroes()[0]
	b.board.place(u, Vector2i.ZERO)
	var foe: Unit = b.spawn_monster(load(enemy_path) as EnemyData, Vector2i(gap, 0))
	return {"b": b, "u": u, "foe": foe}


## Longest stretch, in seconds, with none of the smoke harness's progress events.
func _quiet_seconds(b: Battle) -> float:
	var bot: BotPolicy = BotPolicy.new(b.rules, "batch")
	var quiet_from: int = b.tick
	var worst: float = 0.0
	var limit: int = int(DRIVE_SECONDS * float(b.rules.tick_rate))
	while not b.ended and b.tick < limit:
		for c: BattleCommand in bot.decide(b):
			b.submit(c)
		var mark: int = b.events.size()
		b.step()
		var moved: bool = false
		for i: int in range(mark, b.events.size()):
			if _progress(b.events[i]):
				moved = true
		var gap_s: float = float(b.tick - quiet_from) / float(b.rules.tick_rate)
		worst = maxf(worst, gap_s)
		if moved:
			quiet_from = b.tick
	return worst


func _progress(e: BattleEvent) -> bool:
	if e.type == BattleEvent.Type.DAMAGE:
		return e.amount > 0
	return e.type == BattleEvent.Type.HEAL or e.type == BattleEvent.Type.UNIT_DIED \
		or e.type == BattleEvent.Type.SURFACED or e.type == BattleEvent.Type.WAVE_ADVANCED \
		or e.type == BattleEvent.Type.PHASE_CHANGED or e.type == BattleEvent.Type.SUMMONED \
		or e.type == BattleEvent.Type.BUILDING_DAMAGED or e.type == BattleEvent.Type.DOWNED \
		or e.type == BattleEvent.Type.REVIVED or e.type == BattleEvent.Type.BATTLE_ENDED


func _reaches(class_id: String, enemy_path: String, gap: int, label: String) -> void:
	var w: Dictionary = _fight(class_id, enemy_path, gap)
	var b: Battle = w["b"]
	var foe: Unit = w["foe"]
	var before: int = foe.hp
	var quiet: float = _quiet_seconds(b)
	assert_lt(quiet, QUIET_LIMIT, "%s quiet %.1f s" % [label, quiet])
	assert_true(foe.hp < before or not foe.alive, "%s was reached (hp %d -> %d)" % [label, before, foe.hp])


func test_notary_reaches_a_lone_witness_outside_card_range() -> void:
	# Counting Row, seed 1: Witness at 6 HP, six hexes out, and it would not walk.
	_reaches("notary_of_the_deep", "res://data/enemies/witness.tres", 6, "lone witness")


func test_notary_reaches_an_immovable_galley_press() -> void:
	# Exchange Steps: the press does not move and a swap does not close 7 hexes.
	_reaches("notary_of_the_deep", "res://data/enemies/galley_press.tres", 7, "galley press")


func test_notary_reaches_a_slag_hauler_and_a_toll_taker() -> void:
	_reaches("notary_of_the_deep", "res://data/enemies/slag_hauler.tres", 6, "slag hauler")
	_reaches("notary_of_the_deep", "res://data/enemies/toll_taker.tres", 6, "toll-taker")


func test_affineur_reaches_the_unrung_once_the_mould_is_open() -> void:
	# Boss stall at 48 HP: the bell does not walk, and a ride that misses
	# used to leave the Affineur standing.
	var w: Dictionary = _fight("affineur", "res://data/enemies/the_unrung.tres", 6)
	var foe: Unit = w["foe"]
	foe.hp = 48
	foe.shell = 0
	foe.shell_guard = null
	var before: int = foe.hp
	var quiet: float = _quiet_seconds(w["b"])
	assert_lt(quiet, QUIET_LIMIT, "unrung quiet %.1f s" % quiet)
	assert_true(foe.hp < before or not foe.alive, "the unrung was reached (hp %d -> %d)" % [before, foe.hp])
