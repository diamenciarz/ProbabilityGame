extends GutTest
## The GameFeel layer: its tuning resource holds exactly the numbers in
## docs/campaign/first-night.md section 1, and its rules (hit-stop caps, shake
## rate limit, number merging, pop chains and caps, sound rules) behave as written.

var feel: GameFeel


func before_each() -> void:
	feel = GameFeel.new()
	feel.muted = true
	feel.clock_ms = 10000
	add_child_autofree(feel)


func test_hitstop_table_matches_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	var ms: Dictionary = {&"hit_light": 0, &"hit_medium": 30, &"hit_heavy": 50, &"combo": 60, &"volley_late": 60,
		&"kill_standard": 40, &"kill_elite": 80, &"jackpot": 80, &"dread_hit": 80, &"boss_phase": 80}
	for k: StringName in ms:
		assert_eq(t.hitstop_ms.get(k, -1), ms[k], String(k))
	assert_eq(t.hitstop_cap_ms, 80)
	assert_eq(t.hitstop_window_ms, 500)
	assert_eq(t.hitstop_window_max_ms, 120)


func test_shake_table_matches_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	assert_eq(Array(t.shake_amplitude_px), [0.0, 2.0, 5.0, 8.0])
	assert_eq(Array(t.shake_duration_ms), [0, 80, 150, 250])
	assert_eq(t.shake_max_px, 10.0)
	assert_eq(t.shake_max_ms, 300)
	assert_eq(t.shake_heavy_window_ms, 500)
	assert_almost_eq(t.punch_zoom, 1.04, 0.0001)
	assert_eq(t.punch_ms, 120)


func test_number_table_matches_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	var sizes: Dictionary = {&"plain": 28, &"element": 28, &"boosted": 36, &"heal": 26, &"absorbed": 22,
		&"reflected": 28, &"hurt_self": 34, &"hurt_ally": 24}
	for k: StringName in sizes:
		assert_eq(t.number_sizes.get(k, -1), sizes[k], String(k))
	assert_true(t.number_colours[&"plain"].is_equal_approx(FightPalette.BONE))
	assert_true(t.number_colours[&"boosted"].is_equal_approx(FightPalette.BRASS))
	assert_true(t.number_colours[&"heal"].is_equal_approx(Color("FAF6E9")))
	assert_true(t.number_colours[&"absorbed"].is_equal_approx(Color("8F897C")))
	assert_almost_eq(t.number_pop_from, 0.6, 0.001)
	assert_almost_eq(t.number_pop_peak, 1.15, 0.001)
	assert_eq(t.number_pop_ms, 120)
	assert_eq(t.number_rise_px, 40.0)
	assert_eq(t.number_rise_ms, 700)
	assert_eq(t.number_merge_ms, 250)
	assert_eq(t.max_numbers, 12)


func test_pop_table_matches_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	var sizes: Dictionary = {&"answer": 48, &"duet": 30, &"volley_x2": 40, &"volley_x3": 52, &"combo": 48,
		&"turnabout": 40, &"doubles": 30, &"jackpot": 56, &"overheat": 52, &"tide_turned": 44}
	for k: StringName in sizes:
		assert_eq(t.pop_sizes.get(k, -1), sizes[k], String(k))
	assert_eq(t.chain_window_ms, 1500)
	assert_eq(t.pops_own_max, 3)
	assert_eq(t.pops_others_max, 2)


func test_card_dice_kill_and_cap_tables_match_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	assert_eq(t.card_commit_ms, 60)
	assert_eq(t.card_land_ms, 180)
	assert_eq(t.name_glance_ms, 600)
	assert_eq(t.ready_click_semitones_per_slot, 2)
	assert_eq(t.dice_stagger_ms, 40)
	assert_eq(t.dice_tumble_ms, 400)
	assert_eq(t.fodder_sink_ms, 300)
	assert_almost_eq(t.room_clear_slowmo, 0.5, 0.001)
	assert_almost_eq(t.room_clear_zoom, 1.08, 0.001)
	assert_eq(t.max_particles, 600)
	assert_almost_eq(t.others_scale, 0.7, 0.001)
	assert_almost_eq(t.others_opacity, 0.8, 0.001)
	assert_almost_eq(t.over_telegraph_opacity, 0.6, 0.001)
	assert_eq(t.flashes_per_second_below, 3)


func test_sound_table_matches_doc() -> void:
	var t: GameFeelTuning = feel.tuning
	assert_eq(Array(t.voice_limits), [0, 8, 6, 8, 4])
	assert_eq(t.party_db, -6.0)
	assert_eq(t.transient_only_after, 6)
	assert_eq(t.repeat_block_ms, 50)
	assert_eq(t.repeat_window_ms, 250)
	assert_eq(t.sound_layers["bell_toll"], 1)
	assert_eq(t.sound_layers["dread_warn"], 1)


func test_hitstop_takes_the_longest_and_respects_the_window() -> void:
	assert_eq(feel.request_hitstop(1, 200), 80, "capped at 80")
	feel.clock_ms += 20
	assert_eq(feel.request_hitstop(1, 30), 0, "overlap inside a longer freeze adds nothing")
	feel.clock_ms += 100
	assert_eq(feel.request_hitstop(1, 50), 0, "80 + 50 would pass 120 ms in the window, so it is skipped")
	assert_eq(feel.request_hitstop(1, 30), 30, "80 + 30 fits")
	feel.clock_ms += 100
	assert_eq(feel.request_hitstop(1, 30), 0, "window used up")
	feel.clock_ms += 600
	assert_eq(feel.request_hitstop(1, 50), 50, "new window")


func test_reduced_motion_turns_hitstop_off() -> void:
	feel.reduced_motion = true
	assert_eq(feel.request_hitstop(1, 50), 0)


func test_second_heavy_shake_is_lowered() -> void:
	assert_eq(feel.request_shake(3), 3)
	feel.clock_ms += 200
	assert_eq(feel.request_shake(2), 1)
	feel.clock_ms += 400
	assert_eq(feel.request_shake(2), 2)


func test_shake_scale_zero_moves_nothing() -> void:
	feel.shake_scale = 0.0
	feel.request_shake(3, Vector2.RIGHT)
	feel.clock_ms += 10
	assert_eq(feel.shake_offset(), Vector2.ZERO)


func test_numbers_merge_and_cap() -> void:
	var d: Dictionary = feel.add_number(5, 3, &"plain")
	feel.clock_ms += 100
	feel.add_number(5, 4, &"boosted")
	assert_eq(int(d["total"]), 7)
	assert_eq(d["style"], &"boosted")
	assert_eq(feel.live_numbers(), 1)
	feel.clock_ms += 300
	feel.add_number(5, 2, &"plain")
	assert_eq(feel.live_numbers(), 2)
	for i: int in 20:
		feel.add_number(100 + i, 1, &"plain")
	assert_eq(feel.live_numbers(), 12)


func test_number_style_priority() -> void:
	assert_eq(feel.number_style({"heal": true, "on_me": true}), &"heal")
	assert_eq(feel.number_style({"on_me": true, "boosted": true}), &"hurt_self")
	assert_eq(feel.number_style({"amount": 0, "absorbed": 3}), &"absorbed")
	assert_eq(feel.number_style({"amount": 4, "boosted": true, "element": true}), &"boosted")
	assert_eq(feel.number_style({"amount": 4}), &"plain")


func test_pop_chain_grows_and_caps() -> void:
	assert_almost_eq(feel.push_pop(&"combo", "Combo", Vector2.ZERO)["scale"], 1.0, 0.001)
	feel.clock_ms += 500
	var second: Dictionary = feel.push_pop(&"volley_x2", "x2", Vector2.ZERO)
	assert_almost_eq(second["scale"], 1.1, 0.001)
	assert_eq(second["semitones"], 1)
	for i: int in 5:
		feel.clock_ms += 500
		feel.push_pop(&"duet", "Duet", Vector2.ZERO)
	var last: Dictionary = feel.push_pop(&"duet", "Duet", Vector2.ZERO)
	assert_almost_eq(last["scale"], 1.3, 0.001, "chain max +30%")
	assert_eq(last["semitones"], 3)
	assert_eq(feel.live_pops(true), 3)
	feel.clock_ms += 2000
	assert_almost_eq(feel.push_pop(&"combo", "Combo", Vector2.ZERO)["scale"], 1.0, 0.001, "chain reset")


func test_others_pops_are_smaller_and_capped() -> void:
	assert_almost_eq(feel.push_pop(&"combo", "Combo", Vector2.ZERO, false)["scale"], 0.7, 0.001)
	for i: int in 4:
		feel.push_pop(&"combo", "Combo", Vector2.ZERO, false)
	assert_eq(feel.live_pops(false), 2)


func test_repeat_rule_blocks_then_steps_down() -> void:
	assert_true(feel.play_sound("enemy_strike"))
	feel.clock_ms += 20
	assert_false(feel.play_sound("enemy_strike"), "inside 50 ms")
	feel.clock_ms += 60
	assert_true(feel.play_sound("enemy_strike"))
	assert_almost_eq(float(feel.sounds[-1]["volume_db"]), -1.5, 0.001)


func test_others_layer_two_moves_to_party_layer() -> void:
	feel.play_sound("card_play", false)
	assert_eq(int(feel.sounds[-1]["layer"]), 4)
	assert_almost_eq(float(feel.sounds[-1]["volume_db"]), -6.0, 0.001)


func test_critical_layer_ducks_lower_layers() -> void:
	feel.play_sound("dread_warn")
	assert_almost_eq(feel._duck_now(3), 4.0, 0.001)
	assert_almost_eq(feel._duck_now(5), 6.0, 0.001, "music ducks 6 dB on a Dread warning")
	feel.clock_ms += 600
	assert_almost_eq(feel._duck_now(3), 0.0, 0.001)


func test_seventh_hit_in_a_burst_is_transient_only() -> void:
	for i: int in 7:
		feel.play_sound("hit_light" if i % 2 == 0 else "hit_heavy")
		feel.clock_ms += 30
	assert_false(bool(feel.sounds[5]["transient"]))
	assert_true(bool(feel.sounds[6]["transient"]))


func test_ready_click_rises_by_slot() -> void:
	assert_eq(feel.ready_click_semitones(0), 0)
	assert_eq(feel.ready_click_semitones(3), 6)


## A rise tween queue_frees its label while the entry stays tracked. Styling
## that entry, or the next tick, must not cast the freed node.
func test_freed_tracked_label_ticks_without_error() -> void:
	var layer: Node2D = Node2D.new()
	add_child_autofree(layer)
	feel._world_layer = layer
	var label: Label = Label.new()
	label.name = "Number"
	layer.add_child(label)
	var entry: Dictionary = {
		"label": label,
		"unit": 7,
		"total": 4,
		"style": &"plain",
		"last": feel.now_ms(),
		"born": feel.now_ms(),
	}
	feel._numbers.append(entry)
	label.free()
	assert_false(is_instance_valid(label))
	feel._style_label(entry, Color(0, 0, 0, 0))
	feel.upgrade_number(7, &"boosted")
	var pop: Label = Label.new()
	layer.add_child(pop)
	feel._pops.append({"node": pop, "mine": true, "born": feel.now_ms(), "kind": &"combo"})
	pop.free()
	var voice: AudioStreamPlayer = AudioStreamPlayer.new()
	feel.add_child(voice)
	feel._layers[0].append(voice)
	voice.free()
	feel._process(0.016)
	assert_eq(feel.live_numbers(), 0, "freed label is dropped")
	assert_eq(feel.live_pops(true), 0, "freed pop is dropped")
	assert_eq(feel._layers[0].size(), 0, "freed voice is dropped")
	var again: Dictionary = feel.add_number(7, 1, &"plain", Vector2.ZERO)
	assert_eq(int(again["total"]), 1)
	assert_true(is_instance_valid(again["label"]))
	assert_eq(feel.live_numbers(), 1)
