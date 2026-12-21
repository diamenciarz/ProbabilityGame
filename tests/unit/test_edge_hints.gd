extends GutTest
## Night 1 edge hints (first-night.md 2): the HintData rows, HintDirector's
## triggers, conditions, retire rules, max_shows, one hint per Bell, the
## Hints setting, solo and party gating, and HintView's edge placement.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const FLOWER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const TABLE: Array[StringName] = [&"read_telegraph", &"bell_dial", &"answer_preview", &"keep_one", &"bloat_grows", &"move_cost", &"turnabout", &"friendly_fire", &"self_fire", &"butter_lane", &"boiler_bait", &"heavy"]
const REACTIVE: Array[StringName] = [&"riposte", &"barnacle", &"recoil_paid", &"deny", &"downbeat"]
const TIDES: PackedStringArray = ["1a", "1b", "2a", "2b", "3a", "3b", "boss"]


func _flower(speed: IntentData.Speed = IntentData.Speed.STANDARD) -> IntentData:
	var i: IntentData = BF.intent(FLOWER, 3, speed, IntentData.Anchor.MARKED, 3)
	i.id = &"test_flower"
	i.centre_on_hero = true
	return i


## A fight whose one monster declares a flower on the hero at tick 1.
func _fight(heroes: int = 1, speed: IntentData.Speed = IntentData.Speed.STANDARD) -> Battle:
	var classes: Array[ClassData] = []
	for i: int in heroes:
		classes.append(BF.hero_class([BF.strike(StringName("strike%d" % i), 2, 3.0, 3)]))
	var b: Battle = BF.make(classes, 1, BF.arena(6), BF.rules())
	b.spawn_monster(BF.enemy(40, _flower(speed)), Vector2i(0, 2))
	return b


func _director(b: Battle, mode: String = HintDirector.MODE_NEW, tide: StringName = &"1a", profile: UnlockState = null) -> HintDirector:
	var d: HintDirector = HintDirector.new(HintDirector.load_all(), profile if profile != null else UnlockState.new(), mode, b.heroes()[0].id)
	d.lessons = true
	d.tide_order = TIDES
	d.tide = tide
	return d


## Steps the fight to tick `t`, feeding every event and updating like the screen.
func _run(b: Battle, d: HintDirector, t: int) -> void:
	var seen: int = b.events.size()
	while b.tick < t and not b.ended:
		b.step()
		for i: int in range(seen, b.events.size()):
			d.on_event(b.events[i], b)
		seen = b.events.size()
		d.update(b)


func _event(type: BattleEvent.Type, actor: int = -1, target: int = -1, amount: int = 0, key: StringName = &"") -> BattleEvent:
	var e: BattleEvent = BattleEvent.new()
	e.type = type
	e.actor = actor
	e.target = target
	e.amount = amount
	e.key = key
	return e


func _feed(d: HintDirector, b: Battle, e: BattleEvent) -> void:
	e.tick = b.tick
	d.on_event(e, b)
	d.update(b)


func _current(d: HintDirector) -> StringName:
	return d.current.data.id if d.current != null else &""


# --- Data -------------------------------------------------------------------


func test_every_table_and_reactive_row_is_data() -> void:
	var all: Array[HintData] = HintDirector.load_all()
	var ids: Array[StringName] = []
	for h: HintData in all:
		ids.append(h.id)
	for id: StringName in TABLE + REACTIVE:
		assert_has(ids, id, "hint %s exists" % id)
	assert_eq(all.size(), TABLE.size() + REACTIVE.size())


func test_hint_data_names_only_known_rules() -> void:
	var codex: CodexIndex = CodexIndex.build(UnlockState.new())
	for h: HintData in HintDirector.load_all():
		assert_between(h.word_count(), 1, 8, "%s: at most 8 words" % h.id)
		assert_has(HintDirector.TRIGGERS, h.trigger, "%s trigger" % h.id)
		assert_has(HintDirector.RETIRES, h.retire, "%s retire" % h.id)
		assert_has(HintDirector.POINTERS, h.points_at, "%s points at" % h.id)
		for c: StringName in h.conditions:
			assert_has(HintDirector.CONDITIONS, c, "%s condition %s" % [h.id, c])
		assert_gt(h.max_shows, 0, "%s max_shows" % h.id)
		assert_not_null(codex.get_entry(h.codex_key), "%s Codex entry %s" % [h.id, h.codex_key])
		if h.reactive:
			assert_eq(h.max_shows, 1, "%s reactive hints show once" % h.id)
			assert_eq(h.lesson, &"", "%s reactive" % h.id)
		else:
			assert_has(TIDES, String(h.from_tide), "%s tide" % h.id)
			assert_ne(h.lesson, &"", "%s lesson id" % h.id)
		if h.retire == &"with_hint":
			assert_not_null(HintDirector.new(HintDirector.load_all(), null, "All", 0).find(h.retire_with), "%s retire_with" % h.id)


# --- Trigger and condition -----------------------------------------------------


func test_read_telegraph_shows_on_first_telegraph_covering_you() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	_run(b, d, 2)
	assert_eq(_current(d), &"read_telegraph")
	assert_eq(d.current.data.points_at, &"intent_badge")
	assert_true(d.current.has_hex, "points at the intent")
	assert_eq(d.profile.hint_shows_of("read_telegraph"), 1)


func test_hint_reads_the_fight_and_changes_nothing() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	var plain: Battle = _fight()
	_run(b, d, 200)
	BF.advance_to(plain, 200)
	assert_eq(BattleStateHash.of(b), BattleStateHash.of(plain), "same state with and without hints")
	assert_true(d.shown_log.has(&"read_telegraph"))


func test_lesson_hint_waits_for_its_tide() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1a")
	var h: HintData = d.find(&"move_cost")
	d.tide = &"1b"
	assert_false(d._tide_ok(h), "move_cost is a 2b lesson")
	d.tide = &"3a"
	assert_true(d._tide_ok(h), "and stays on in later tides")
	d.lessons = false
	assert_false(d._tide_ok(h), "no lesson hints outside Night 1 lessons")


func test_heavy_declared_points_at_order_badge() -> void:
	var b: Battle = _fight(1, IntentData.Speed.SLOW)
	var profile: UnlockState = UnlockState.new()
	profile.retire_hint("read_telegraph", "read_telegraph")
	profile.retire_hint("move_cost", "move_cost")
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"boss", profile)
	_run(b, d, 2)
	assert_eq(_current(d), &"heavy")


func test_no_lesson_hints_outside_night_one() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	d.lessons = false
	_run(b, d, 2)
	assert_null(d.current)


# --- Hints setting ---------------------------------------------------------------


func test_hints_off_shows_nothing() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b, HintDirector.MODE_OFF)
	_run(b, d, 2)
	_feed(d, b, _event(BattleEvent.Type.PARRIED, 99, b.heroes()[0].id, 2))
	assert_null(d.current)
	assert_eq(d.shown_log.size(), 0)


func test_new_only_skips_retired_hints_and_done_lessons() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	profile.mark_lesson("read_telegraph")
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1a", profile)
	_run(b, d, 2)
	assert_null(d.current, "a lesson the road taught shows no hint")
	var b2: Battle = _fight()
	var p2: UnlockState = UnlockState.new()
	p2.retire_hint("read_telegraph")
	var d2: HintDirector = _director(b2, HintDirector.MODE_NEW, &"1a", p2)
	_run(b2, d2, 2)
	assert_null(d2.current, "a retired hint stays retired")


func test_all_shows_retired_hints() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	profile.retire_hint("read_telegraph", "read_telegraph")
	profile.hint_shows["read_telegraph"] = 3
	var d: HintDirector = _director(b, HintDirector.MODE_ALL, &"1a", profile)
	_run(b, d, 2)
	assert_eq(_current(d), &"read_telegraph")


func test_default_hints_setting_is_new_only() -> void:
	assert_eq(GameSettings.new().get_string("gameplay", "hints"), HintDirector.MODE_NEW)
	assert_eq(Array(GameSettings.HINT_MODES), [HintDirector.MODE_ALL, HintDirector.MODE_NEW, HintDirector.MODE_OFF])


# --- max_shows and one per Bell --------------------------------------------------


func test_max_shows_per_profile_in_new_only() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	profile.hint_shows["read_telegraph"] = 3
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1a", profile)
	_run(b, d, 2)
	assert_null(d.current, "read_telegraph has shown its 3 times")


func test_max_shows_per_fight_in_all() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b, HintDirector.MODE_ALL, &"1a")
	var hero: int = b.heroes()[0].id
	_feed(d, b, _event(BattleEvent.Type.PARRIED, 99, hero, 2))
	assert_eq(_current(d), &"riposte")
	d.dismiss()
	b.bell_index += 5
	_feed(d, b, _event(BattleEvent.Type.PARRIED, 99, hero, 2))
	assert_null(d.current, "riposte has max_shows 1")


func test_one_hint_per_bell_and_one_on_screen() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	var hero: int = b.heroes()[0].id
	_feed(d, b, _event(BattleEvent.Type.PARRIED, 99, hero, 2))
	assert_eq(_current(d), &"riposte")
	var recoil: BattleEvent = _event(BattleEvent.Type.DAMAGE, -1, hero, 2, &"recoil")
	_feed(d, b, recoil)
	assert_eq(_current(d), &"riposte", "one hint on screen")
	assert_eq(d.pending.size(), 1, "the newer hint waits")
	d.dismiss()
	d.update(b)
	assert_null(d.current, "never a second hint in the same Bell")
	b.bell_index += 1
	d.update(b)
	assert_eq(_current(d), &"recoil_paid", "it shows in the next Bell")


func test_hint_fades_after_six_seconds() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	_run(b, d, 2)
	assert_not_null(d.current)
	var shown_at: int = d.current.tick
	_run(b, d, shown_at + int(HintDirector.SHOW_SECONDS * b.clock.tick_rate))
	assert_true(d.current == null or d.current.tick != shown_at, "the first hint has faded")


func test_waiting_hint_is_dropped_after_a_bell() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	var hero: int = b.heroes()[0].id
	_feed(d, b, _event(BattleEvent.Type.PARRIED, 99, hero, 2))
	_feed(d, b, _event(BattleEvent.Type.DAMAGE, -1, hero, 2, &"recoil"))
	b.bell_index += 2
	d.update(b)
	assert_eq(d.pending.size(), 0)


# --- Retire --------------------------------------------------------------------


func test_escaping_twice_retires_read_telegraph_and_bell_dial() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1a", profile)
	_run(b, d, 2)
	var tr: HintDirector.Tracked = d._tracked.values()[0]
	for i: int in 2:
		tr.resolved = true
		tr.hit = false
		d._tracked[tr.uid] = tr
		d.update(b)
	assert_true(profile.hint_retired("read_telegraph"))
	assert_true(profile.hint_retired("bell_dial"), "bell_dial retires with read_telegraph")
	assert_true(profile.lesson_done("read_telegraph"))
	assert_true(profile.lesson_done("bell"))
	assert_null(d.current, "a retired hint leaves the screen")


func test_retired_hints_persist_in_the_profile() -> void:
	var path: String = "user://test_edge_hints_unlocks.tres"
	var profile: UnlockState = UnlockState.new()
	var b: Battle = _fight()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3a", profile)
	_feed(d, b, _event(BattleEvent.Type.TURNABOUT, -1, b.heroes()[0].id, 1))
	assert_true(d.take_dirty())
	assert_eq(profile.save_to(path), OK)
	var loaded: UnlockState = UnlockState.load_or_new(path)
	assert_true(loaded.hint_retired("turnabout"))
	assert_true(loaded.lesson_done("turnabout"))
	assert_eq(loaded.hint_shows_of("turnabout"), 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_old_unlocks_file_loads_with_no_lessons() -> void:
	var u: UnlockState = UnlockState.new()
	assert_eq(u.lessons_done.size(), 0)
	assert_false(u.hint_retired("read_telegraph"))


func test_two_answers_retire_answer_preview() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1b", profile)
	var hero: int = b.heroes()[0].id
	_feed(d, b, _event(BattleEvent.Type.TELEGRAPH_ANSWERED, hero, -1, 1))
	assert_false(profile.hint_retired("answer_preview"))
	_feed(d, b, _event(BattleEvent.Type.TELEGRAPH_ANSWERED, 12345, -1, 2))
	assert_false(profile.hint_retired("answer_preview"), "another hero's Answer is theirs")
	_feed(d, b, _event(BattleEvent.Type.TELEGRAPH_ANSWERED, hero, -1, 3))
	assert_true(profile.hint_retired("answer_preview"))
	assert_true(profile.lesson_done("answers"))


func test_skid_collision_retires_butter_lane() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3b", profile)
	_feed(d, b, _event(BattleEvent.Type.SKIDDED, 77, b.heroes()[0].id, 2))
	d.on_event(_event(BattleEvent.Type.BUMPED, 77, 78, 0, &"skid"), b)
	assert_true(profile.hint_retired("butter_lane"))


func test_valve_hitting_two_monsters_retires_boiler_bait() -> void:
	var b: Battle = _fight()
	var m2: Unit = b.spawn_monster(BF.enemy(40), Vector2i(2, 0))
	var m1: Unit = b.monsters()[0]
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3b", profile)
	for m: Unit in [m1]:
		var e: BattleEvent = _event(BattleEvent.Type.DAMAGE, -1, m.id, 3, &"blow_the_valve")
		e.source_hero = b.heroes()[0].id
		e.source_card = &"blow_the_valve"
		_feed(d, b, e)
	assert_false(profile.hint_retired("boiler_bait"), "one monster is not enough")
	for m: Unit in [m1, m2]:
		var e2: BattleEvent = _event(BattleEvent.Type.DAMAGE, -1, m.id, 3, &"blow_the_valve")
		e2.source_hero = b.heroes()[0].id
		e2.source_card = &"blow_the_valve"
		e2.tick = b.tick
		d.on_event(e2, b)
	d.update(b)
	assert_true(profile.hint_retired("boiler_bait"))


func test_cards_ready_three_bells_in_a_row_retire_keep_one() -> void:
	var b: Battle = _fight()
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"1b", profile)
	for i: int in 3:
		assert_false(profile.hint_retired("keep_one"))
		_feed(d, b, _event(BattleEvent.Type.BELL))
	assert_true(profile.hint_retired("keep_one"))


# --- Solo and party --------------------------------------------------------------


func _aim_at(d: HintDirector, b: Battle, hexes: Array[Vector2i]) -> void:
	var p: AimPreview = AimPreview.new()
	p.slot = 0
	p.hex = b.heroes()[0].hex
	p.friendly_hexes = hexes
	d.note_aim(b, p)
	d.update(b)


func test_friendly_fire_needs_a_party() -> void:
	var b: Battle = _fight(2)
	var ally: Unit = b.heroes()[1]
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3a")
	_aim_at(d, b, [ally.hex])
	assert_eq(_current(d), &"friendly_fire")
	assert_eq(d.current.unit_id, ally.id, "points at the ally")


func test_self_fire_is_solo_only() -> void:
	var solo: Battle = _fight(1)
	var d: HintDirector = _director(solo, HintDirector.MODE_NEW, &"3a")
	_aim_at(d, solo, [solo.heroes()[0].hex])
	assert_eq(_current(d), &"self_fire")
	var party: Battle = _fight(2)
	var d2: HintDirector = _director(party, HintDirector.MODE_NEW, &"3a")
	_aim_at(d2, party, [party.heroes()[0].hex])
	assert_null(d2.current, "a party learns friendly fire instead")


func test_clean_aims_retire_friendly_fire() -> void:
	var b: Battle = _fight(2)
	var profile: UnlockState = UnlockState.new()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3a", profile)
	for i: int in 3:
		_aim_at(d, b, [b.heroes()[1].hex])
		_aim_at(d, b, [])
		d.end_aim(b, true)
	assert_true(profile.hint_retired("friendly_fire"))


func test_hints_are_per_player() -> void:
	var b: Battle = _fight(2)
	var p1: UnlockState = UnlockState.new()
	var p2: UnlockState = UnlockState.new()
	var d1: HintDirector = HintDirector.new(HintDirector.load_all(), p1, HintDirector.MODE_NEW, b.heroes()[0].id)
	var d2: HintDirector = HintDirector.new(HintDirector.load_all(), p2, HintDirector.MODE_NEW, b.heroes()[1].id)
	_feed(d1, b, _event(BattleEvent.Type.PARRIED, 99, b.heroes()[0].id, 2))
	_feed(d2, b, _event(BattleEvent.Type.PARRIED, 99, b.heroes()[0].id, 2))
	assert_eq(_current(d1), &"riposte")
	assert_null(d2.current, "the other player was not parried")
	assert_eq(p2.hint_shows_of("riposte"), 0)


func test_class_lesson_only_for_its_class() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b, HintDirector.MODE_NEW, &"3b")
	assert_false(d._can_show(d.find(&"boiler_bait"), b), "the test hero is no Stoker")
	b.heroes()[0].hero.class_data.id = &"stoker"
	assert_true(d._can_show(d.find(&"boiler_bait"), b))
	assert_false(d._can_show(d.find(&"butter_lane"), b))


# --- Reactive -----------------------------------------------------------------


func test_reactive_hints_show_in_any_fight() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	d.lessons = false
	var hero: int = b.heroes()[0].id
	var shell: BattleEvent = _event(BattleEvent.Type.DAMAGE, 99, hero, 1, &"barnacle")
	_feed(d, b, shell)
	assert_eq(_current(d), &"barnacle")
	assert_eq(d.current.data.points_at, &"shell_number")


func test_recoil_behind_ward_shows_nothing() -> void:
	var b: Battle = _fight()
	var d: HintDirector = _director(b)
	var e: BattleEvent = _event(BattleEvent.Type.DAMAGE, -1, b.heroes()[0].id, 1, &"recoil")
	e.detail = "absorbed=1"
	_feed(d, b, e)
	assert_null(d.current)


# --- View --------------------------------------------------------------------


func test_edge_spot_never_covers_a_telegraph() -> void:
	var view: Vector2 = Vector2(1920, 1080)
	var aim: Vector2 = Vector2(960, 300)
	var free: Vector2 = HintView.pick_spot(view, HintView.BOX_SIZE, aim, [])
	var blocked: Array[Rect2] = [Rect2(free, HintView.BOX_SIZE)]
	var moved: Vector2 = HintView.pick_spot(view, HintView.BOX_SIZE, aim, blocked)
	assert_false(Rect2(moved, HintView.BOX_SIZE).intersects(blocked[0]), "the hint moves off the telegraph")
	assert_true(moved.y < view.y - HintView.BOTTOM_RESERVE, "and stays above the table")


func test_view_tap_dismisses_and_f1_asks_for_codex() -> void:
	var v: HintView = HintView.new()
	add_child_autofree(v)
	var s: HintDirector.Shown = HintDirector.Shown.new()
	s.data = HintDirector.load_all()[0]
	v.present(s, Vector2(100, 100), true, [])
	assert_true(v.box.visible)
	assert_eq(v.label.text, s.data.text)
	watch_signals(v)
	assert_true(v.request_codex())
	assert_signal_emitted_with_parameters(v, "codex_requested", [s.data.codex_key])
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	v._on_box_input(click)
	assert_signal_emitted(v, "dismissed")
	v.present(null, Vector2.ZERO, false, [])
	assert_false(v.box.visible)
