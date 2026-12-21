extends GutTest
## The party on the road (onboarding.md 3 and 4): PartyRoad's states, the
## strip's chip text, the host's waiting line and Start without rules, watch,
## replay, emotes and heckles, and the snapshot clients receive.

var p: PartyRoad


func before_each() -> void:
	p = PartyRoad.new()
	p.join(1, 11, 0.0)
	p.join(2, 5, 0.0)
	p.join(3, 0, 0.0)


func test_walkers_walk_and_a_player_with_nothing_to_walk_has_arrived() -> void:
	assert_eq(p.row(1).state, PartyRoad.State.WALKING)
	assert_eq(p.row(1).current, 1)
	assert_eq(p.row(3).state, PartyRoad.State.ARRIVED)
	assert_eq(p.waiting_for(), [1, 2] as Array[int])
	assert_false(p.all_arrived())


func test_progress_pause_and_arrival() -> void:
	assert_true(p.report_progress(2, 2, 3, true, 10.0))
	assert_eq(p.row(2).state, PartyRoad.State.PAUSED)
	assert_eq(p.row(2).done, 2)
	p.report_progress(2, 5, 5, false, 20.0)
	assert_eq(p.row(2).state, PartyRoad.State.ARRIVED, "last beat done: Arrived")
	assert_eq(p.waiting_for(), [1] as Array[int])
	p.report_progress(1, 11, 11, false, 30.0)
	assert_true(p.all_arrived())
	assert_false(p.night_may_begin(35.0), "the party together for 10 s first")
	assert_true(p.night_may_begin(40.0))


func test_waiting_text_names_every_walker() -> void:
	assert_eq(PartyRoad.waiting_text(PackedStringArray(["Ada"])), "Waiting for Ada on the road")
	assert_eq(PartyRoad.waiting_text(PackedStringArray(["Ada", "Bo", "Cy"])), "Waiting for Ada, Bo and Cy on the road")
	assert_eq(PartyRoad.waiting_text(PackedStringArray()), "")


func test_start_without_after_60_s_disconnected() -> void:
	p.set_connected(2, false, 100.0)
	assert_eq(p.row(2).state, PartyRoad.State.DISCONNECTED)
	assert_eq(p.waiting_for(), [1, 2] as Array[int], "a disconnected walker still holds the night")
	assert_false(p.can_start_without(2, 159.0))
	assert_true(p.can_start_without(2, 160.0))
	assert_true(p.start_without(2, 160.0))
	assert_eq(p.row(2).state, PartyRoad.State.LEFT)
	assert_eq(p.waiting_for(), [1] as Array[int])


func test_start_without_after_90_s_idle_or_14_minutes_on_the_road() -> void:
	p.report_progress(1, 1, 2, false, 10.0)
	assert_false(p.can_start_without(1, 99.0))
	assert_true(p.can_start_without(1, 100.0), "90 s with no input")
	p.note_input(2, 800.0)
	assert_false(p.can_start_without(2, 839.0))
	assert_true(p.can_start_without(2, 840.0), "14 minutes on the road")
	assert_false(p.can_start_without(3, 10000.0), "an arrived player is never started without")
	assert_false(p.start_without(1, 50.0), "too early: refused")


func test_a_walker_who_leaves_the_game_stops_counting() -> void:
	p.report_progress(1, 11, 11, false, 5.0)
	p.remove(2, 6.0)
	assert_true(p.all_arrived())
	assert_null(p.row(2))


func test_watch_and_replay() -> void:
	assert_false(p.set_watch(1, 2), "a walker cannot watch")
	assert_true(p.set_watch(3, 2))
	assert_eq(p.row(3).state, PartyRoad.State.WATCHING)
	assert_eq(p.watchers_of(2), 1)
	p.report_progress(2, 5, 5, false, 1.0)
	assert_eq(p.row(3).state, PartyRoad.State.ARRIVED, "the walker arrived: their watchers stop")
	assert_true(p.set_replaying(2, true))
	assert_eq(p.row(2).state, PartyRoad.State.REPLAYING)
	assert_true(p.set_watch(3, 2), "a replay can be watched too")
	assert_true(p.set_replaying(2, false))
	assert_false(p.set_watch(3, 3), "nobody watches themselves")


func test_emotes_one_per_3_s_and_heckles_one_per_2_s() -> void:
	p.set_watch(3, 1)
	assert_true(p.try_emote(3, "bravo", 0.0))
	assert_false(p.try_emote(3, "clap", 2.9))
	assert_true(p.try_emote(3, "clap", 3.0))
	assert_false(p.try_emote(3, "not_an_emote", 10.0))
	assert_false(p.try_heckle(3, "Hello", 10.0), "voice an enemy first")
	assert_true(p.voice(3, 42))
	assert_true(p.try_heckle(3, "We waited up.", 10.0))
	assert_false(p.try_heckle(3, "Again", 11.9))
	assert_true(p.try_heckle(3, "Again", 12.0))
	p.set_mute(1, true)
	assert_false(p.try_heckle(3, "Muted", 20.0), "muted walkers get no heckles")
	assert_false(p.try_emote(3, "yawn", 20.0), "nor heckle emotes")
	assert_true(p.try_emote(3, "bravo", 20.0), "cheers still show")


func test_rebind_keeps_progress_and_marks_the_walker_connected() -> void:
	p.report_progress(2, 2, 3, false, 10.0)
	p.set_connected(2, false, 20.0)
	assert_eq(p.row(2).state, PartyRoad.State.DISCONNECTED)
	assert_true(p.rebind(2, 9, 21.0))
	assert_null(p.row(2))
	assert_eq(p.row(9).done, 2)
	assert_eq(p.row(9).current, 3)
	assert_eq(p.row(9).state, PartyRoad.State.WALKING)
	assert_eq(p.waiting_for(), [1, 9] as Array[int])


func test_snapshot_round_trip() -> void:
	p.set_watch(3, 1)
	var q: PartyRoad = PartyRoad.new()
	q.apply_snapshot(p.snapshot())
	assert_eq(q.snapshot(), p.snapshot())
	assert_eq(q.watchers_of(1), 1)


func test_chip_text_shows_pips_state_and_eyes_and_collapses() -> void:
	var r: PartyRoad.Row = PartyRoad.Row.new()
	r.beats = 5
	r.done = 2
	r.current = 3
	r.state = PartyRoad.State.WALKING
	assert_eq(PartyStrip.chip_text("Ada", "Stoker", r, 2, "", false), "Ada · Stoker · ●●◐○○ · Walking · 👁 2")
	assert_eq(PartyStrip.chip_text("Ada", "Stoker", r, 0, "", true), "A ●●◐○○")
	r.state = PartyRoad.State.WATCHING
	r.beats = 0
	assert_eq(PartyStrip.chip_text("Bo", "Affineur", r, 0, "Ada", false), "Bo · Affineur · Watching Ada")


func test_lobby_road_line_texts() -> void:
	assert_eq(LobbyState.road_plan_text("road"), "Road, about 9 min")
	assert_eq(LobbyState.road_plan_text("across"), "Across town, about 5 min")
	assert_eq(LobbyState.road_plan_text("known"), "Known road")
	var book: RoadBook = RoadBook.load_default()
	var prof: UnlockState = UnlockState.new()
	assert_eq(book.plan_kind(prof, &"stoker"), "road")
	prof.mark_out_the_door(&"stoker")
	assert_eq(book.plan_kind(prof, &"lamplighter"), "across")
	prof.mark_road_walked(&"lamplighter")
	assert_eq(book.plan_kind(prof, &"lamplighter"), "known")
	assert_eq(RoadBook.plan_beats(book.plan(UnlockState.new(), &"stoker")), 11)
