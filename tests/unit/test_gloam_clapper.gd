extends GutTest
## Old Gloam's clapper: a pendulum from rim to rim, a straight line when the
## rim speed ratio is 1, strikes on the hit, and an icon only while the boss
## is alive and off the screen.

const BF := preload("res://tests/helpers/battle_fixture.gd")
const MAX_ANGLE: float = 35.0
const RATIO: float = 0.75


func test_rims_are_exact_and_the_middle_hangs_down() -> void:
	assert_almost_eq(_angle(0.0, 0), -MAX_ANGLE, 0.000001, "swing 0 starts on the negative rim")
	assert_almost_eq(_angle(1.0, 0), MAX_ANGLE, 0.000001, "swing 0 ends on the positive rim")
	assert_almost_eq(_angle(0.5, 0), 0.0, 0.000001, "halfway hangs straight down")
	assert_almost_eq(_angle(0.0, 1), MAX_ANGLE, 0.000001, "the next ring is the other rim")
	assert_almost_eq(_angle(1.0, 1), -MAX_ANGLE, 0.000001, "that swing ends where the first began")
	assert_almost_eq(_angle(0.5, 1), 0.0, 0.000001)


func test_rim_speed_is_the_ratio_of_peak_speed() -> void:
	var rim: float = absf(_speed(0.0, 0, RATIO))
	var peak: float = absf(_speed(0.5, 0, RATIO))
	assert_gt(peak, 0.0)
	assert_almost_eq(rim / peak, RATIO, 0.001, "rim speed / peak speed")


func test_ratio_one_is_the_straight_swing() -> void:
	for swing: int in 2:
		var dir: float = GloamClapper.swing_dir(swing)
		for step: int in 5:
			var u: float = float(step) / 4.0
			var got: float = GloamClapper.clapper_angle(u, swing, MAX_ANGLE, 1.0)
			var line: float = dir * MAX_ANGLE * (2.0 * u - 1.0)
			assert_almost_eq(got, line, 0.000001, "u %s swing %d" % [str(u), swing])


func test_each_swing_is_monotonic_and_reverses() -> void:
	var up: float = _angle(0.0, 0)
	var down: float = _angle(0.0, 1)
	for step: int in 32:
		var u: float = float(step + 1) / 32.0
		var next_up: float = _angle(u, 0)
		var next_down: float = _angle(u, 1)
		assert_gt(next_up, up, "swing 0 advances")
		assert_lt(next_down, down, "swing 1 goes the other way")
		up = next_up
		down = next_down


func test_strike_side_follows_the_ball_across_the_pivot() -> void:
	var previous: StringName = &""
	for swing: int in 4:
		var rim: float = _angle(0.0, swing)
		var ball: Vector2 = GloamClapper.ball_offset(rim, GloamClapper.ROD_LENGTH)
		var anim: StringName = GloamClapper.strike_anim(swing, MAX_ANGLE, RATIO)
		assert_eq(anim, GloamClapper.strike_for_x(ball.x, 0.0), "side comes from the ball's x")
		if ball.x > 0.0:
			assert_lt(rim, 0.0, "a ball on the right is a negative angle")
			assert_eq(anim, GloamClapper.STRIKE_RIGHT, "right of the pivot")
		else:
			assert_lt(ball.x, 0.0, "a ring is off the centre line")
			assert_gt(rim, 0.0, "a ball on the left is a positive angle")
			assert_eq(anim, GloamClapper.STRIKE_LEFT, "left of the pivot")
		if swing > 0:
			assert_ne(anim, previous, "the side changes each ring")
		previous = anim


func test_flash_side_for_plus_and_minus_35() -> void:
	var angles: PackedFloat32Array = PackedFloat32Array([-35.0, 35.0])
	for angle: float in angles:
		var node: Node2D = Node2D.new()
		node.rotation_degrees = angle
		var ball: Vector2 = node.transform * Vector2(0.0, GloamClapper.ROD_LENGTH)
		var anim: StringName = GloamClapper.strike_for_x(ball.x, node.position.x)
		assert_eq(anim, GloamClapper.strike_for_x(GloamClapper.ball_offset(angle, GloamClapper.ROD_LENGTH).x, 0.0))
		if angle < 0.0:
			assert_gt(ball.x, 0.0, "−35° is screen right")
			assert_eq(anim, GloamClapper.STRIKE_RIGHT)
			assert_eq(GloamClapper.strike_anim(0, 35.0, 1.0), GloamClapper.STRIKE_RIGHT)
		else:
			assert_lt(ball.x, 0.0, "+35° is screen left")
			assert_eq(anim, GloamClapper.STRIKE_LEFT)
			assert_eq(GloamClapper.strike_anim(1, 35.0, 1.0), GloamClapper.STRIKE_LEFT)
		node.free()


func test_flipped_parent_uses_the_ball_screen_side() -> void:
	var root: Node2D = Node2D.new()
	root.scale = Vector2(-1.0, 1.0)
	var view: GloamClapperView = GloamClapperView.new()
	root.add_child(view)
	add_child_autofree(root)
	# Swing 0 starts at −35°, which is locally to the right. The flipped parent puts that ball on screen left.
	view.apply_phase(_phase(0.0, 0))
	assert_eq(view.strike_name, GloamClapper.STRIKE_LEFT, "screen x, not the angle sign")


func test_hinge_comes_from_each_phase_and_the_canvas_stays() -> void:
	var expected: Dictionary[StringName, Vector2] = {
		&"muffled": Vector2(256, 160),
		&"cracked": Vector2(256, 148),
		&"last_peal": Vector2(256, 100),
	}
	for id: StringName in expected:
		var art: Dictionary = NightArt.phase_art(id)
		var hinge_v: Variant = art.get("clapper_hinge", null)
		assert_true(hinge_v is Vector2, String(id))
		var hinge: Vector2 = hinge_v
		assert_eq(hinge, expected[id], String(id))
		var frames: SpriteFrames = NightArt.find("frames", String(art["frames"])) as SpriteFrames
		assert_eq(frames.get_frame_texture(&"idle", 0).get_size(), GloamClapper.BOSS_CANVAS, "%s canvas" % id)
		assert_eq(GloamClapper.pivot_for_phase(id), hinge - GloamClapper.TEXTURE_FEET, String(id))
	assert_eq(GloamClapper.pivot_on_sprite(), Vector2(0, -88), "hard-coded mouth")
	assert_eq(GloamClapper.pivot_for_phase(&"no_such_phase"), GloamClapper.pivot_on_sprite(), "no art keeps the offset")


func test_clapper_on_the_boss_tracks_the_phase_hinge() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	var gloam: EnemyData = load("res://data/enemies/old_gloam.tres") as EnemyData
	var u: Unit = b.spawn_monster(gloam, Vector2i(2, 0))
	var frames: SpriteFrames = NightArt.find("frames", String(NightArt.phase_art(&"muffled")["frames"])) as SpriteFrames
	var view: UnitView = UnitView.new()
	add_child_autofree(view)
	view.setup(u, frames)
	assert_eq(view.clapper.position, GloamClapper.pivot_for_phase(&"muffled"))
	u.phase_index = 1
	view.sync(u)
	assert_eq(view.clapper.position, GloamClapper.pivot_for_phase(&"cracked"))
	u.phase_index = 2
	view.sync(u)
	assert_eq(view.clapper.position, GloamClapper.pivot_for_phase(&"last_peal"))
	var shape: UnitView = UnitView.new()
	shape.setup(u, null)
	assert_eq(shape.clapper.position, Vector2(0, -70), "no sprite keeps the shape offset")
	shape.free()


func test_strike_fires_on_the_hit_tick() -> void:
	var view: GloamClapperView = GloamClapperView.new()
	var hits: Array[StringName] = []
	view.rim_hit.connect(func(anim: StringName) -> void: hits.append(anim))
	view.apply_phase(_phase(0.4, 0))
	assert_eq(hits.size(), 0, "mid-swing is not a hit")
	view.apply_phase(_phase(0.0, 1))
	assert_eq(hits.size(), 1, "the new swing's ring strikes at once")
	# Swing 1 starts at +35°, so the ball is on the left of the pivot.
	assert_eq(hits[0], GloamClapper.STRIKE_LEFT)
	assert_eq(view.strike_name, GloamClapper.STRIKE_LEFT)
	assert_almost_eq(view.strike_left, GloamClapper.STRIKE_SECONDS, 0.000001)
	view.free()


func test_icon_shows_only_off_screen_while_old_gloam_lives() -> void:
	var icon: GloamClapperIcon = GloamClapperIcon.new()
	var phase: GloamPhase = _phase(0.25, 0)
	assert_false(GloamClapper.icon_visible(true, true, true))
	assert_true(GloamClapper.icon_visible(true, false, true))
	assert_false(GloamClapper.icon_visible(false, false, true))
	assert_false(GloamClapper.icon_visible(true, false, false))
	icon.apply(true, false, phase)
	assert_true(icon.visible, "alive and off-screen")
	icon.apply(true, true, phase)
	assert_false(icon.visible, "on-screen")
	icon.apply(false, false, phase)
	assert_false(icon.visible, "dead")
	icon.apply(true, false, null)
	assert_false(icon.visible, "no phase")
	icon.free()


func test_no_gloam_timer_keeps_the_clapper_hidden() -> void:
	var b: Battle = BF.make([BF.hero_class()])
	assert_null(GloamClapper.read_phase(b))
	var gloam: EnemyData = load("res://data/enemies/old_gloam.tres") as EnemyData
	b.spawn_monster(gloam, Vector2i(2, 0))
	assert_null(GloamClapper.read_phase(b), "Old Gloam has no timer in core")
	var view: GloamClapperView = GloamClapperView.new()
	view.apply_phase(null)
	assert_false(view.visible)
	view.free()


func test_period_and_rim_ratio_come_from_data() -> void:
	var cfg: GloamClapperConfig = GloamClapperConfig.load_default()
	assert_almost_eq(cfg.rim_speed_ratio, 0.75, 0.000001)
	assert_almost_eq(GloamClapper.rim_speed_ratio(null), cfg.rim_speed_ratio, 0.000001)
	var rules: RulesData = BF.rules()
	rules.bell_seconds = 5.0
	var clock: SimClock = SimClock.new(rules.tick_rate)
	var long: int = GloamClapper.period_ticks(Vector2i(8, 3), rules, clock)
	assert_eq(long, clock.seconds_to_ticks(rules.bell_seconds * 8.0 / 3.0))
	rules.bell_seconds = 4.0
	var short: int = GloamClapper.period_ticks(Vector2i(8, 3), rules, clock)
	assert_eq(short, clock.seconds_to_ticks(4.0 * 8.0 / 3.0))
	assert_ne(long, short, "a 4 s Bell and a 5 s Bell are different periods")
	var ring: GloamPhase = GloamClapper.from_elapsed(long, long)
	assert_eq(ring.swing_index, 1)
	assert_almost_eq(ring.phase, 0.0, 0.000001, "one swing ends on the next ring")


func _angle(u: float, swing: int) -> float:
	return GloamClapper.clapper_angle(u, swing, MAX_ANGLE, RATIO)


func _speed(u: float, swing: int, ratio: float) -> float:
	var du: float = 0.00001
	if u <= du:
		return (GloamClapper.clapper_angle(u + du, swing, MAX_ANGLE, ratio) - GloamClapper.clapper_angle(u, swing, MAX_ANGLE, ratio)) / du
	return (GloamClapper.clapper_angle(u + du, swing, MAX_ANGLE, ratio) - GloamClapper.clapper_angle(u - du, swing, MAX_ANGLE, ratio)) / (2.0 * du)


func _phase(u: float, swing: int) -> GloamPhase:
	var phase: GloamPhase = GloamPhase.new()
	phase.phase = u
	phase.swing_index = swing
	phase.rim_speed_ratio = RATIO
	phase.has_ratio = true
	return phase
