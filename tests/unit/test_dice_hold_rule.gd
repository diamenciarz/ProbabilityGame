extends GutTest
## Dice rules 4.1: a rolled group (class dice or bag) holds its faces until
## every die is used or Blank, then starts its cooldown. Faces never expire
## and Blanks never reroll by themselves.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const CLASS: StringName = &"class_dice"
const BAG: StringName = &"satchel"


## A hero whose only dice group is `gid`, holding `dice` (class group 5 s).
func _fight(gid: StringName, dice: Array[DiceData]) -> Battle:
	var c: ClassData = BF.hero_class()
	c.class_dice = BF.dice_group(dice, 5.0) if gid == CLASS else BF.dice_group([BF.die(["blank"])], 5.0)
	c.satchel_dice = BF.dice_group(dice, 9.0) if gid == BAG else null
	var r: RulesData = BF.auto_rules()
	BF.neutral_difficulty(r)
	var b: Battle = BF.make([c], 1, null, r)
	b.spawn_monster(BF.enemy(500), Vector2i(3, 0))
	return b


func _cooldown_ticks(b: Battle, gid: StringName, dice: int) -> int:
	var secs: float = 5.0 if gid == CLASS else BagPrice.reload_seconds(b.rules, dice)
	return b.rules.seconds_to_ticks(secs) * GroupState.SCALE


func _rolls(b: Battle, gid: StringName) -> int:
	return BF.events_of(b, BattleEvent.Type.DICE_ROLLED).filter(func(e: BattleEvent) -> bool: return e.key == gid).size()


func _spend_group(b: Battle, u: Unit, gid: StringName) -> void:
	for f: Face in u.hero.tray.duplicate():
		if f.source_group == gid:
			b._dice._spend_face(u, f)


func _check_faces_stay(gid: StringName) -> void:
	var b: Battle = _fight(gid, [BF.die(["force_1"]), BF.die(["motion_1"])])
	var u: Unit = b.heroes()[0]
	b.step()
	var g: GroupState = u.hero.group(gid)
	var uids: Array[int] = []
	for f: Face in u.hero.tray:
		uids.append(f.uid)
	assert_eq(uids.size(), 2, "%s rolled two faces" % gid)
	BF.advance_to(b, 30 * 60)
	var after: Array[int] = []
	for f: Face in u.hero.tray:
		after.append(f.uid)
	assert_eq(after, uids, "%s: the same faces wait after 60 s" % gid)
	assert_eq(_rolls(b, gid), 1, "%s never rolled again" % gid)
	assert_true(g.holding, "%s holds" % gid)
	assert_eq(g.remaining, 0, "%s: no cooldown while faces wait" % gid)


func test_unused_faces_stay_indefinitely() -> void:
	_check_faces_stay(CLASS)
	_check_faces_stay(BAG)


func _check_last_face_starts_cooldown(gid: StringName) -> void:
	var b: Battle = _fight(gid, [BF.die(["force_1"]), BF.die(["ward_1"]), BF.die(["blank"])])
	var u: Unit = b.heroes()[0]
	b.step()
	var g: GroupState = u.hero.group(gid)
	assert_eq(u.hero.tray.size(), 2, "%s: the Blank stays off the Tray" % gid)
	assert_eq(g.waiting.size(), 1)
	BF.advance_to(b, 300)
	_spend_group(b, u, gid)
	assert_true(u.hero.tray.is_empty())
	assert_false(g.holding, "%s: the Blank does not hold the group" % gid)
	assert_eq(g.remaining, _cooldown_ticks(b, gid, 3), "%s: the full cooldown starts now" % gid)
	assert_eq(BF.last_of(b, BattleEvent.Type.COOLDOWN_STARTED).tick, b.tick)
	assert_eq(_rolls(b, gid), 1, "%s: the Blank never rerolled" % gid)


func test_cooldown_starts_when_the_last_non_blank_face_is_spent() -> void:
	_check_last_face_starts_cooldown(CLASS)
	_check_last_face_starts_cooldown(BAG)


func test_one_face_left_still_holds() -> void:
	for gid: StringName in [CLASS, BAG]:
		var b: Battle = _fight(gid, [BF.die(["force_1"]), BF.die(["ward_1"]), BF.die(["blank"])])
		var u: Unit = b.heroes()[0]
		b.step()
		BF.act(b, BattleCommand.tap(b.tick, u.id, u.hero.tray[0].uid))
		var g: GroupState = u.hero.group(gid)
		assert_eq(u.hero.tray.size(), 1)
		assert_true(g.holding, "%s waits for its last face" % gid)
		assert_eq(g.remaining, 0)
		BF.act(b, BattleCommand.tap(b.tick, u.id, u.hero.tray[0].uid))
		assert_false(g.holding, "%s: tapping the last face starts the cooldown" % gid)
		assert_gt(g.remaining, 0)


func _check_all_blank(gid: StringName) -> void:
	var b: Battle = _fight(gid, [BF.die(["blank"]), BF.die(["blank"])])
	var u: Unit = b.heroes()[0]
	b.step()
	var g: GroupState = u.hero.group(gid)
	assert_true(u.hero.tray.is_empty())
	assert_false(g.holding, "%s: an all-Blank roll holds nothing" % gid)
	var full: int = _cooldown_ticks(b, gid, 2)
	assert_eq(BF.last_of(b, BattleEvent.Type.COOLDOWN_STARTED).tick, 0, "%s: cooldown starts on the roll's tick" % gid)
	assert_gt(g.remaining, full - 2 * GroupState.SCALE, "%s: the cooldown is running" % gid)
	var ready_at: int = full / GroupState.SCALE
	BF.advance_to(b, ready_at - 1)
	assert_eq(_rolls(b, gid), 1, "%s: no reroll before the cooldown ends" % gid)
	BF.advance_to(b, ready_at + 2)
	assert_eq(_rolls(b, gid), 2, "%s rolls again once ready" % gid)


func test_an_all_blank_roll_starts_cooldown_at_once() -> void:
	_check_all_blank(CLASS)
	_check_all_blank(BAG)


func test_bags_and_class_group_run_independently() -> void:
	var c: ClassData = BF.hero_class()
	c.class_dice = BF.dice_group([BF.die(["force_1"])], 5.0)
	c.satchel_dice = BF.dice_group([BF.die(["ward_1"])], 9.0)
	var second: DiceGroupData = BF.dice_group([BF.die(["motion_1"]), BF.die(["blank"])], 9.0)
	second.id = &"second"
	c.extra_bags = [second]
	var r: RulesData = BF.auto_rules()
	BF.neutral_difficulty(r)
	var b: Battle = BF.make([c], 1, null, r)
	b.spawn_monster(BF.enemy(500), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	b.step()
	var klass: GroupState = u.hero.group(CLASS)
	var bag: GroupState = u.hero.group(BAG)
	var other: GroupState = u.hero.group(&"bag_2")
	assert_true(klass.holding and bag.holding and other.holding, "every group rolled and holds")
	_spend_group(b, u, BAG)
	assert_false(bag.holding)
	assert_gt(bag.remaining, 0, "the spent bag reloads")
	assert_true(klass.holding, "the class group still holds")
	assert_true(other.holding, "the other bag still holds")
	var before: int = bag.remaining
	b.step()
	assert_lt(bag.remaining, before, "its clock runs alone")
	assert_eq(klass.remaining, 0)
	_spend_group(b, u, CLASS)
	assert_false(klass.holding)
	assert_gt(klass.remaining, 0)
	assert_true(other.holding, "the second bag waits on its Motion face")
	BF.advance_to(b, 30 * 30)
	assert_true(other.holding, "and keeps waiting")
	assert_eq(_rolls(b, &"bag_2"), 1)
	assert_gt(_rolls(b, CLASS), 1, "the class group rolled again meanwhile")
	assert_gt(_rolls(b, BAG), 1, "and so did the first bag")


func test_riddle_rerolls_blanks_only_when_played() -> void:
	var c: ClassData = BF.hero_class()
	c.class_dice = BF.dice_group([BF.die(["force_1"]), BF.die(["blank", "ward_1"])], 5.0)
	c.satchel_dice = null
	c.blank_interest = true
	var r: RulesData = BF.auto_rules()
	BF.neutral_difficulty(r)
	var b: Battle = BF.make([c], 1, null, r)
	b.spawn_monster(BF.enemy(500), Vector2i(3, 0))
	var u: Unit = b.heroes()[0]
	var g: GroupState = u.hero.group(CLASS)
	for _n: int in 3000:
		b.step()
		if not g.waiting.is_empty():
			break
		_spend_group(b, u, CLASS)
	if g.waiting.is_empty():
		pass_test("no Blank landed")
		return
	var rolls: int = _rolls(b, CLASS)
	BF.advance_to(b, b.tick + 90)
	assert_eq(_rolls(b, CLASS), rolls, "the Blank waits; nothing rerolls it")
	b._dice._reroll_blanks(u, CLASS, &"riddle_the_grate")
	assert_eq(_rolls(b, CLASS), rolls + 1)
	if g.waiting.is_empty():
		var landed: Array[Face] = u.hero.tray.filter(func(f: Face) -> bool: return f.has(Face.WARD))
		assert_eq(landed.size(), 1)
		assert_eq(landed[0].count(Face.WARD), 2, "Interest adds 1 to a rerolled Blank")
