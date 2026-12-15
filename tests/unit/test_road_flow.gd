extends GutTest
## The Road at Dusk in the game (onboarding.md 2 and 3): who walks what, the
## story intro's road break (Skip included), the profile records (beats,
## lessons, Gold lamps, Codex notes), retry after "The tide pulls back.",
## the Roads page, and the class select offer outside a campaign.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const SLOT_PATH := "user://campaign_slot_1.json"

var app: MenuApp
var book: RoadBook


func before_each() -> void:
	if FileAccess.file_exists(SLOT_PATH):
		DirAccess.remove_absolute(SLOT_PATH)
	book = RoadBook.load_default()
	app = Fixture.make_app(false)
	add_child_autofree(app)
	app.push(&"title")


func after_each() -> void:
	if FileAccess.file_exists(SLOT_PATH):
		DirAccess.remove_absolute(SLOT_PATH)
	Fixture.clean()


func _press(node_name: String) -> void:
	var b: BaseButton = app.top().find_child(node_name, true, false) as BaseButton
	assert_not_null(b, "button %s on %s" % [node_name, app.top().name])
	if b != null:
		assert_false(b.disabled, "%s enabled" % node_name)
		b.pressed.emit()


func _ids(legs: Array[RoadBook.Leg]) -> Array:
	var out: Array = []
	for l: RoadBook.Leg in legs:
		out.append("%s@%d" % [l.road.id, l.from_beat])
	return out


# --- Who walks what (onboarding.md 2) -----------------------------------------

func test_plan_follows_who_walks_what() -> void:
	var p: UnlockState = UnlockState.new()
	assert_eq(_ids(book.plan(p, &"kitchen_witch")), ["out_the_door@1", "kitchen_witch@1"], "no road walked: the whole road")
	p.mark_out_the_door(&"kitchen_witch")
	assert_eq(_ids(book.plan(p, &"stoker")), ["stoker@1"], "Out the Door walked with another hero: Across Town only")
	p.mark_road_walked(&"stoker")
	assert_eq(book.plan(p, &"stoker").size(), 0, "road walked: straight to the meeting spot")
	assert_eq(_ids(book.plan(p, &"lamplighter")), ["lamplighter@1"], "a later hero walks only their own Across Town")
	assert_eq(book.plan(p, &"no_such_hero").size(), 0, "a hero with no road yet walks nothing")


func test_a_road_left_part_way_starts_at_the_first_beat_not_done() -> void:
	var p: UnlockState = UnlockState.new()
	p.mark_beat(&"out_the_door", 1)
	p.mark_beat(&"out_the_door", 2)
	assert_eq(_ids(book.plan(p, &"stoker")), ["out_the_door@3", "stoker@1"])
	for i: int in range(1, 7):
		p.mark_beat(&"out_the_door", i)
	assert_eq(RoadBook.first_open(book.out_the_door(), p), 0, "every beat done")


func test_offer_outside_a_campaign_shows_once() -> void:
	var p: UnlockState = UnlockState.new()
	assert_true(book.offers(p, &"stoker"))
	p.road_offered.append("stoker")
	assert_false(book.offers(p, &"stoker"), "offered once")
	assert_eq(RoadBook.plan_minutes(book.plan(UnlockState.new(), &"stoker")), 9, "about 9 when Out the Door comes first")
	var q: UnlockState = UnlockState.new()
	q.out_the_door_done = true
	assert_eq(RoadBook.plan_minutes(book.plan(q, &"stoker")), 5, "about 5 for Across Town")


# --- Campaign flow ------------------------------------------------------------

func _to_intro(class_id: String) -> void:
	_press("PlayButton")
	_press("Campaign")
	_press("Slot1")
	_press("PlayNight")
	app.session.fight_seed = 3
	(app.top().get(&"ready_toggle") as CheckButton).button_pressed = true
	_press("Start")
	_press(class_id)
	_press("Confirm")
	_press("Done")
	assert_eq(app.top().name, "story_intro")


func test_skip_in_the_story_intro_still_walks_the_road() -> void:
	_to_intro("stoker")
	_press("Skip")
	assert_eq(app.top().name, "road", "the road plays before the bridge, Skip or not")
	var road: RoadScreen = app.top() as RoadScreen
	assert_eq(road.legs.size(), 2)
	await wait_process_frames(2)
	assert_eq(app.top().name, "road", "the opening shot of Out the Door")
	road.go_on()
	assert_eq(app.top().name, "fight")
	assert_not_null((app.top() as FightScreen).road)


func test_continue_reaches_the_road_before_the_bridge_panel() -> void:
	_to_intro("kitchen_witch")
	var intro: MenuScreen = app.top()
	intro.set(&"auto_advance", false)
	for i: int in 7:
		_press_text("Continue")
	assert_eq(app.top().name, "road")
	# The road ends: back to the intro on the bridge panel.
	(app.top() as RoadScreen).legs.clear()
	(app.top() as RoadScreen).call(&"_close")
	assert_eq(app.top(), intro)
	assert_eq((intro.find_child("PanelCount", true, false) as Label).text, "Panel 8 of 8")


func test_a_walked_road_goes_straight_to_the_map() -> void:
	book.mark_all_walked(app.unlocks)
	_to_intro("stoker")
	_press("Skip")
	assert_eq(app.top().name, "tallow_map")


func _press_text(text: String) -> void:
	for n: Node in app.top().find_children("*", "Button", true, false):
		if (n as Button).text == text:
			(n as Button).pressed.emit()
			return
	fail_test("no %s button" % text)


# --- Beats, retries and records ----------------------------------------------

func _walk(class_id: StringName, legs: Array[RoadBook.Leg]) -> RoadScreen:
	var hero: ClassData = app.codex.find_class(class_id)
	var s: RoadScreen = app.push(&"road", {"class_data": hero, "legs": legs, "seed": 1}) as RoadScreen
	await wait_process_frames(1)
	return s


func test_failure_dims_and_retries_the_same_beat() -> void:
	var leg: RoadBook.Leg = RoadBook.Leg.new()
	leg.road = book.across_town(&"stoker")
	leg.from_beat = 2
	var s: RoadScreen = await _walk(&"stoker", [leg])
	var fight: FightScreen = app.top() as FightScreen
	assert_not_null(fight)
	assert_eq((fight.find_child("StreetLine", true, false) as Label).text, "Shovel the ones it will kill.")
	var me: Unit = fight.road.hero()
	for i: int in 2:  # Last Breath, then Downed
		fight.road.battle._deal_damage(null, me, me.hp + 99, -1, false, &"test")
		fight.run_ticks(2)
	var dim: Control = fight.find_child("RoadDim", true, false) as Control
	assert_true(dim.visible, "the screen dims")
	assert_eq((dim.find_child("TideLine", true, false) as Label).text, "The tide pulls back.")
	fight.finish()
	var again: FightScreen = app.top() as FightScreen
	assert_ne(again, fight, "a new attempt")
	assert_eq(again.road.beat.index, 2, "the same beat, from its corner")
	assert_eq(again.road.retries, 1)
	assert_eq(s.log_rows[0]["outcome"], "loss")
	assert_false(app.unlocks.beat_done(&"stoker", 2))


func test_success_records_the_beat_lessons_gold_and_note() -> void:
	var leg: RoadBook.Leg = RoadBook.Leg.new()
	leg.road = book.out_the_door()
	leg.from_beat = 1
	var s: RoadScreen = await _walk(&"kitchen_witch", [leg])
	s.go_on()
	var fight: FightScreen = app.top() as FightScreen
	assert_true(app.unlocks.note_seen(&"out_the_door", 1), "the Codex note is written when the beat starts")
	var me: Unit = fight.road.hero()
	for h: Vector2i in [Vector2i(-2, 1), Vector2i(1, -1), Vector2i(2, 1)]:
		fight.road.battle.relocate(me, h)
		fight.run_ticks(1)
	assert_eq(fight.road.outcome, RoadRunner.Outcome.SUCCESS)
	fight.finish()
	assert_true(app.unlocks.beat_done(&"out_the_door", 1))
	assert_true(app.unlocks.lesson_done("move_cost"), "the beat writes its lesson")
	assert_true(app.unlocks.has_gold(&"out_the_door", 1), "Gold lamp lit")
	assert_eq(app.top(), s, "walking on to the next corner")
	assert_true(s.waiting())
	var loaded: UnlockState = UnlockState.load_or_new(Fixture.UNLOCKS_PATH)
	assert_true(loaded.has_gold(&"out_the_door", 1), "saved to the profile")


func test_replay_changes_no_flag_but_lights_gold() -> void:
	var hero: ClassData = app.codex.find_class(&"kitchen_witch")
	var s: RoadScreen = app.push(&"road", {"class_data": hero, "replay_road": &"out_the_door", "replay_beat": 1, "seed": 1}) as RoadScreen
	await wait_process_frames(1)
	var fight: FightScreen = app.top() as FightScreen
	var me: Unit = fight.road.hero()
	for h: Vector2i in [Vector2i(-2, 1), Vector2i(1, -1), Vector2i(2, 1)]:
		fight.road.battle.relocate(me, h)
		fight.run_ticks(1)
	fight.finish()
	assert_false(app.unlocks.beat_done(&"out_the_door", 1), "a replay changes no flag")
	assert_false(app.unlocks.lesson_done("move_cost"))
	assert_true(app.unlocks.has_gold(&"out_the_door", 1))
	assert_eq(app.top(), s)


func test_last_beat_marks_the_road_walked() -> void:
	var r: RoadData = book.across_town(&"stoker")
	for i: int in range(1, 5):
		app.unlocks.mark_beat(r.id, i)
	var leg: RoadBook.Leg = RoadBook.Leg.new()
	leg.road = r
	leg.from_beat = 5
	var done: Array[bool] = [false]
	var hero: ClassData = app.codex.find_class(&"stoker")
	var s: RoadScreen = app.push(&"road", {"class_data": hero, "legs": [leg], "seed": 1, "on_done": func() -> void: done[0] = true}) as RoadScreen
	await wait_process_frames(1)
	var fight: FightScreen = app.top() as FightScreen
	for m: Unit in fight.road.battle.monsters():
		fight.road.battle._deal_damage(null, m, 999, -1, false, &"test")
	fight.road.battle.run_ticks(int(9.5 * 150))
	fight.road.update()
	for m: Unit in fight.road.battle.monsters():
		fight.road.battle._deal_damage(null, m, 999, -1, false, &"test")
	fight.run_ticks(2)
	assert_eq(fight.road.outcome, RoadRunner.Outcome.SUCCESS)
	fight.finish()
	assert_true(app.unlocks.road_walked(&"stoker"))
	assert_true(s.waiting(), "the arrival at the meeting spot")
	s.go_on()
	assert_true(done[0])


# --- Codex, pause, Roads page, offer ------------------------------------------

func test_codex_notes_reach_the_heros_page() -> void:
	app.unlocks.mark_out_the_door(&"stoker")
	app.unlocks.mark_note(&"out_the_door", 1)
	app.unlocks.mark_note(&"stoker", 3)
	var notes: Array[PackedStringArray] = book.codex_notes(app.unlocks, &"stoker")
	assert_eq(notes.size(), 2)
	assert_eq(notes[1][0], "Boiler")
	assert_eq(book.codex_notes(app.unlocks, &"kitchen_witch").size(), 0, "Out the Door's notes go to the hero who walked it")
	app.open_codex("class/stoker")
	assert_not_null(app.top().find_child("RoadNotes", true, false), "the class page shows the road's notes")


func test_pause_shows_the_beats_note_and_keys() -> void:
	var leg: RoadBook.Leg = RoadBook.Leg.new()
	leg.road = book.across_town(&"stoker")
	leg.from_beat = 3
	await _walk(&"stoker", [leg])
	var fight: FightScreen = app.top() as FightScreen
	fight.open_pause()
	assert_eq(app.top().name, "pause_menu")
	assert_string_contains((app.top().find_child("RoadNote", true, false) as Label).text, "At 10 you Overheat")
	assert_not_null(app.top().find_child("RoadKeys", true, false))
	assert_not_null(app.top().find_child("Resume", true, false))


func test_roads_page_lists_unlocked_roads_with_gold_lamps() -> void:
	app.unlocks.mark_gold(&"stoker", 2)
	_press("PlayButton")
	_press("Roads")
	assert_eq(app.top().name, "roads")
	assert_not_null(app.top().find_child("Road_out_the_door", true, false))
	assert_not_null(app.top().find_child("Road_kitchen_witch", true, false))
	var row: Node = app.top().find_child("stoker_2", true, false)
	assert_eq((row.find_child("Lamp", true, false) as Label).text, "● Gold")
	assert_eq((app.top().find_child("stoker_1", true, false).find_child("Lamp", true, false) as Label).text, "○ Gold")
	(row.find_child("Replay", true, false) as Button).pressed.emit()
	assert_eq(app.top().name, "road")


func test_standard_fight_offers_the_road_once() -> void:
	_press("PlayButton")
	_press("Standardfight")
	_press("stoker")
	_press("Confirm")
	assert_string_contains(app.pending_question(), "Walk the Stoker's road first? About 9 minutes.")
	app.answer_question(false)
	assert_eq(app.top().name, "fight", "Not now goes on to the fight")
	assert_true(app.unlocks.road_offered.has("stoker"))
	app.pop()
	_press("Confirm")
	assert_eq(app.pending_question(), "", "offered once")
	assert_eq(app.top().name, "fight")


func test_standard_fight_walk_plays_the_road_first() -> void:
	_press("PlayButton")
	_press("Standardfight")
	_press("kitchen_witch")
	_press("Confirm")
	app.answer_question(true)
	assert_eq(app.top().name, "road")


# --- Multiplayer: the night waits for every walker (onboarding.md 3.3) ---------------


func test_roster_carries_who_is_on_the_road() -> void:
	var a: LobbyState = LobbyState.new()
	a.add_player(1, "Ada")
	a.add_player(2, "Bo")
	assert_true(a.set_on_road(2, true))
	assert_false(a.set_on_road(2, true), "no change, no publish")
	var b: LobbyState = LobbyState.new()
	b.apply_snapshot(a.snapshot())
	assert_eq(b.walking_names(), PackedStringArray(["Bo"]))
	a.set_on_road(2, false)
	assert_true(a.walking_names().is_empty())


func test_host_room_marks_its_own_walk() -> void:
	var room: LobbyRoom = LobbyRoom.new()
	autofree(room)
	room.net = NetSession.new()
	autofree(room.net)
	room.net.role = NetSession.Role.HOST
	room.open_as_host()
	room.set_local_on_road(true)
	assert_eq(room.state.walking_names().size(), 1)
	room.set_local_on_road(false)
	assert_true(room.state.walking_names().is_empty())
