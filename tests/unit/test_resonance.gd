extends GutTest
## Bellringer Resonance (classes/overview.md section 5, core rules 3 and 16.4).
## Each Bell removes the class's resonance_seconds from the Satchel cooldown.
## The half-Bell, the other clocks, and classes without the trait are unchanged.

const BF := preload("res://tests/helpers/battle_fixture.gd")


func _fight(classes: Array[ClassData]) -> Battle:
	var b: Battle = BF.make(classes, 1, BF.arena(6))
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	return b


## Drop across the tick `b` is about to process: one clock tick, plus `cut`.
## Spends every face in the Tray; Blanks waiting on a group reroll first, so
## the bags empty and reload whatever the seed rolled.
func _spend_tray(b: Battle, u: Unit) -> void:
	for guard: int in 20:
		var waiting: bool = false
		for gid: StringName in u.hero.dice_group_ids():
			var g: GroupState = u.hero.group(gid)
			if not g.waiting.is_empty():
				waiting = true
				b._dice._reroll_blanks(u, gid)
		var faces: Array[Face] = u.hero.tray.duplicate()
		for f: Face in faces:
			b._dice._spend_face(u, f)
		if not waiting:
			return


func _assert_bell_drop(before: int, after: int, cut: int) -> void:
	assert_gt(before, GroupState.SCALE, "the Bell's own tick does not finish the clock")
	assert_eq(after, maxi(before - GroupState.SCALE - cut, 0))


func test_only_the_bellringer_carries_resonance() -> void:
	var bell: ClassData = load("res://data/classes/bellringer.tres") as ClassData
	assert_eq(bell.resonance_seconds, 1.0, "core rules 16.4: Satchel cooldown −1.0 s")
	for id: String in ["kitchen_witch", "lamplighter", "lockkeeper", "notary_of_the_deep", "stoker", "affineur", "scrap_shepherd", "underwriter", "the_half_drowned"]:
		var c: ClassData = load("res://data/classes/%s.tres" % id) as ClassData
		assert_eq(c.resonance_seconds, 0.0, id)


func test_each_bell_cuts_one_second_from_the_satchel_only() -> void:
	var bellringer: ClassData = load("res://data/classes/bellringer.tres") as ClassData
	var b: Battle = _fight([bellringer, load("res://data/classes/stoker.tres") as ClassData])
	BF.advance_to(b, b.bell_ticks - 30)
	var hero: Unit = b.heroes()[0]
	var other: Unit = b.heroes()[1]
	assert_eq(hero.hero.class_data.id, &"bellringer")
	BF.roll(b, b.unit(hero.id), &"satchel")
	BF.roll(b, b.unit(other.id), &"satchel")
	BF.roll(b, b.unit(hero.id), &"class_dice")
	_spend_tray(b, hero)
	_spend_tray(b, other)
	var hand: GroupState = hero.hero.hand.clocks[0]
	hand.start(b.rules.seconds_to_ticks(8.0), b.tick)
	# The Stoker's roll can weld or land a Blank, which leaves its bag ready, so
	# its Satchel is set cooling directly.
	other.hero.group(&"satchel").start(b.rules.seconds_to_ticks(8.0), b.tick)
	BF.advance_to(b, b.bell_ticks)
	var cut: int = b.rules.seconds_to_ticks(bellringer.resonance_seconds) * GroupState.SCALE
	var satchel_before: int = hero.hero.group(&"satchel").remaining
	var dice_before: int = hero.hero.group(&"class_dice").remaining
	var hand_before: int = hand.remaining
	var other_before: int = other.hero.group(&"satchel").remaining
	var move_before: int = hero.hero.group(&"move").remaining
	var bells: int = b.bell_index
	b.step()
	assert_eq(b.bell_index, bells + 1, "this tick is a Bell")
	_assert_bell_drop(satchel_before, hero.hero.group(&"satchel").remaining, cut)
	assert_eq(hero.hero.group(&"class_dice").remaining, dice_before - GroupState.SCALE, "class dice keep their own clock")
	assert_eq(hand.remaining, hand_before - GroupState.SCALE, "hand slots keep their own clock")
	assert_eq(other.hero.group(&"satchel").remaining, other_before - GroupState.SCALE, "no Resonance on the Stoker")
	assert_eq(hero.hero.group(&"move").remaining, move_before, "a ready Move is not charged")


func test_a_ready_satchel_does_not_store_the_cut() -> void:
	var b: Battle = _fight([load("res://data/classes/bellringer.tres") as ClassData])
	BF.advance_to(b, b.bell_ticks + 1)
	var g: GroupState = b.heroes()[0].hero.group(&"satchel")
	assert_true(g.is_ready())
	assert_eq(g.uses, 0)
	assert_eq(g.remaining, 0)
	for ev: BattleEvent in BF.events_of(b, BattleEvent.Type.COOLDOWN_READY):
		assert_ne(ev.key, &"satchel")


func test_the_cut_readies_the_satchel_and_reports_it() -> void:
	var b: Battle = _fight([load("res://data/classes/bellringer.tres") as ClassData])
	BF.advance_to(b, b.bell_ticks)
	var g: GroupState = b.heroes()[0].hero.group(&"satchel")
	g.start(b.rules.seconds_to_ticks(0.5), b.tick)
	b.step()
	assert_true(g.is_ready())
	assert_eq(g.ready_since, b.bell_ticks)
	var ready: BattleEvent = BF.last_of(b, BattleEvent.Type.COOLDOWN_READY)
	assert_eq(ready.key, &"satchel")
	assert_eq(ready.tick, b.bell_ticks)


func test_every_bell_cuts_again_while_the_satchel_is_cooling() -> void:
	var c: ClassData = load("res://data/classes/bellringer.tres") as ClassData
	var b: Battle = _fight([c])
	BF.advance_to(b, 1)
	var g: GroupState = b.heroes()[0].hero.group(&"satchel")
	g.start(b.rules.seconds_to_ticks(12.0), b.tick)
	var cut: int = b.rules.seconds_to_ticks(c.resonance_seconds) * GroupState.SCALE
	for bell_tick: int in [b.bell_ticks, 2 * b.bell_ticks]:
		BF.advance_to(b, bell_tick)
		var before: int = g.remaining
		b.step()
		assert_eq(b.tick, bell_tick + 1)
		_assert_bell_drop(before, g.remaining, cut)


func test_the_half_bell_does_not_cut() -> void:
	var b: Battle = _fight([load("res://data/classes/bellringer.tres") as ClassData])
	BF.advance_to(b, 1)
	var g: GroupState = b.heroes()[0].hero.group(&"satchel")
	g.start(b.rules.seconds_to_ticks(10.0), b.tick)
	BF.advance_to(b, b.half_ticks)
	var before: int = g.remaining
	b.step()
	assert_eq(b.tick, b.half_ticks + 1)
	assert_eq(g.remaining, before - GroupState.SCALE, "the half-Bell resolves Snaps only")


func test_the_cut_is_the_class_value() -> void:
	var c: ClassData = BF.hero_class()
	c.resonance_seconds = 2.5
	var b: Battle = _fight([c])
	BF.advance_to(b, b.bell_ticks - 30)
	var u: Unit = b.heroes()[0]
	BF.roll(b, b.unit(u.id), &"satchel")
	_spend_tray(b, u)
	BF.advance_to(b, b.bell_ticks)
	var before: int = u.hero.group(&"satchel").remaining
	b.step()
	var cut: int = b.rules.seconds_to_ticks(2.5) * GroupState.SCALE
	_assert_bell_drop(before, u.hero.group(&"satchel").remaining, cut)
	assert_eq(u.hero.group(&"class_dice").remaining, 0, "a group that was not rolled stays ready")


func test_carry_on_the_peal_winds_back_at_the_next_bell() -> void:
	# The bag reload is its own rule (bag_reload_seconds), not the Bell. Pin it
	# to one Bell so a 2-die bag (x0.93) reloads in just under a Bell: a
	# cooldown opened on tick 1 would already be ready before the next Bell,
	# while one opened on tick 20, still inside the 1 s beat, is not.
	var r: RulesData = BF.rules()
	r.bag_reload_seconds = r.bell_seconds
	var b: Battle = BF.make([load("res://data/classes/bellringer.tres") as ClassData], 1, BF.arena(6), r)
	b.spawn_monster(BF.enemy(99), Vector2i(-1, 5))
	BF.advance_to(b, 20)
	var u: Unit = b.heroes()[0]
	u.hero.tray.clear()
	BF.act(b, BattleCommand.move(0, u.id, Vector2i(3, 0)))
	assert_eq(u.hex, Vector2i(3, 0), "3 hexes on the beat")
	var g: GroupState = u.hero.group(&"satchel")
	assert_false(g.is_ready(), "the Satchel goes on cooldown without rolling")
	assert_eq(BF.events_of(b, BattleEvent.Type.DICE_ROLLED).size(), 0)
	BF.advance_to(b, b.bell_ticks)
	assert_false(g.is_ready(), "still cooling just before the next Bell")
	var before: int = g.remaining
	b.step()
	assert_true(g.is_ready(), "Resonance finishes the Satchel reload on that Bell")
	assert_gt(before, GroupState.SCALE)
	assert_eq(u.hero.group(&"class_dice").remaining, 0)


func test_codex_states_the_bellringers_resonance() -> void:
	var index: CodexIndex = CodexIndex.build(UnlockState.new())
	var found: bool = false
	for line: String in index.get_entry("class/bellringer").rules:
		if line == "Resonance: Satchel cooldown drops 1 s at every Bell.":
			found = true
	assert_true(found)
	var stoker: PackedStringArray = index.get_entry("class/stoker").rules
	for line: String in stoker:
		assert_false(line.begins_with("Resonance:"))
