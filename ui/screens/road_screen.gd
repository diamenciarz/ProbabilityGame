class_name RoadScreen
extends MenuScreen
## The Road at Dusk (onboarding.md; road-at-dusk/README.md): walks a hero's
## road beat by beat. Between beats it shows the opening shot, the walk to
## the next corner and the arrival at the meeting spot; each beat is a fight
## screen over a RoadRunner. A failed beat goes straight back to its corner
## (the fight screen has already dimmed with "The tide pulls back.").
##
## Args: class_data (ClassData); for a walk, legs (Array[RoadBook.Leg]) from
## RoadBook.plan; for a replay from the Roads page, replay_road (StringName)
## and replay_beat (int). on_done (Callable) runs once the road is over,
## after this screen closes. seed (int, optional), autoplay (bool: the batch
## bot plays each beat and the cards between beats turn at once).
##
## A walk writes the profile (UnlockState): each beat's Codex note when it
## starts; each beat done, its `teaches` lessons and its Gold lamp when it
## succeeds; Out the Door or the hero's road walked after its last beat. A
## replay changes no flag; it can light a Gold lamp and writes the note.

## Seconds the walk to the next corner takes (README section 3).
const WALK_SECONDS: float = RoadData.WALK_SECONDS

var book: RoadBook
var hero: ClassData
var legs: Array[RoadBook.Leg] = []
var replay: bool = false
var autoplay: bool = false
## Retries before a beat is given up (the smoke sets it; -1 = never).
var max_retries: int = -1
## One row per beat attempt: {road, beat, outcome, reason, gold, retries}.
var log_rows: Array[Dictionary] = []
var road_title: Label
var body_label: Label
var continue_button: Button

var _leg: int = 0
var _beat: int = 0
var _retries: int = 0
var _seed: int = 1
var _wait: float = -1.0
var _next: Callable = Callable()
var _closed: bool = false
## Beats this walk has cleared and beats it walks in all (the party strip).
var _cleared: int = 0
var _total: int = 0


func build() -> void:
	book = RoadBook.load_default()
	hero = args.get("class_data", null) as ClassData
	autoplay = bool(args.get("autoplay", false))
	_seed = int(args.get("seed", app.session.fight_seed if app.session.fight_seed >= 0 else randi() % 1000000))
	var c: VBoxContainer = layout("The Road at Dusk", false)
	road_title = UiKit.header("")
	road_title.name = "RoadTitle"
	c.add_child(road_title)
	body_label = UiKit.para("")
	body_label.name = "RoadBody"
	c.add_child(body_label)
	continue_button = UiKit.button("Continue", go_on)
	continue_button.name = "Continue"
	footer.add_child(continue_button)
	var replay_road: StringName = StringName(str(args.get("replay_road", "")))
	if replay_road != &"":
		replay = true
		var r: RoadData = book.find(replay_road)
		if r != null:
			var leg: RoadBook.Leg = RoadBook.Leg.new()
			leg.road = r
			leg.from_beat = int(args.get("replay_beat", 1))
			legs.append(leg)
	else:
		var given: Variant = args.get("legs", [])
		if given is Array:
			for l: Variant in given:
				if l is RoadBook.Leg:
					legs.append(l as RoadBook.Leg)
	_total = RoadBook.plan_beats(legs)
	if replay and _networked():
		app.lobby.local_replaying(true)
	_start_leg.call_deferred()


func _networked() -> bool:
	return app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null


## Tells the host how far this walk is (onboarding.md 3.2): beats done and
## the one being walked. A replay reports nothing (its chip reads Replaying).
func _report(paused: bool = false) -> void:
	if replay or not _networked():
		return
	app.lobby.local_road_progress(_cleared, mini(_cleared + 1, _total), paused)


func on_shown() -> void:
	if continue_button != null:
		continue_button.grab_focus()


func handle_back() -> bool:
	return true


func _process(delta: float) -> void:
	if _wait < 0.0 or app.top() != self:
		return
	_wait -= delta
	if _wait <= 0.0 or autoplay:
		go_on()


## True while a card between beats is up.
func waiting() -> bool:
	return _next.is_valid()


## Turns the card between beats now (Continue).
func go_on() -> void:
	if not _next.is_valid():
		return
	var n: Callable = _next
	_next = Callable()
	_wait = -1.0
	n.call()


## A card between beats: `seconds` until it turns by itself (Continue turns
## it early).
func _card(title: String, body: String, seconds: float, next: Callable) -> void:
	road_title.text = title
	body_label.text = body
	_next = next
	_wait = maxf(seconds, 0.01)


func current_road() -> RoadData:
	return legs[_leg].road if _leg < legs.size() else null


func _start_leg() -> void:
	if _leg >= legs.size():
		_close()
		return
	var leg: RoadBook.Leg = legs[_leg]
	_beat = leg.from_beat
	_retries = 0
	var r: RoadData = leg.road
	if not replay and r.opening != "" and r.beats.size() > 0 and _beat == r.beats[0].index:
		var kit: RoadKitData = r.kit_for(hero.id)
		var place: String = kit.workplace if kit != null else ""
		_card("%s · %s" % [hero.display_name, r.display_name], ("%s\n%s" % [place, r.opening]).strip_edges(), r.opening_seconds, _play_beat)
	else:
		_play_beat()


func _play_beat() -> void:
	var r: RoadData = current_road()
	var b: RoadBeatData = r.beat(_beat)
	if b == null:
		_close()
		return
	road_title.text = b.title
	body_label.text = ""
	var runner: RoadRunner = RoadRunner.start(r, _beat, hero, _seed + _beat, _retries, app.rules)
	if b.codex_note != "":
		app.unlocks.mark_note(r.id, b.index)
		_save()
	_report()
	app.push(&"fight", {"road_runner": runner, "on_road_end": _on_beat_end, "class_data": runner.beat_class(), "autoplay": autoplay})


func _on_beat_end(runner: RoadRunner) -> void:
	var r: RoadData = runner.road
	var b: RoadBeatData = runner.beat
	var won: bool = runner.outcome == RoadRunner.Outcome.SUCCESS
	log_rows.append({"road": String(r.id), "beat": b.index, "outcome": "clear" if won else "loss", "reason": runner.fail_reason, "gold": runner.gold, "retries": _retries})
	if not won:
		_retries += 1
		if max_retries >= 0 and _retries > max_retries:
			_cleared += 1
			_after_beat(r, b)
			return
		_play_beat()
		return
	_cleared += 1
	if runner.gold:
		app.unlocks.mark_gold(r.id, b.index)
	if not replay:
		app.unlocks.mark_beat(r.id, b.index)
		for lesson: StringName in b.teaches:
			app.unlocks.mark_lesson(String(lesson))
	_save()
	_after_beat(r, b)


## The beat is over (cleared, or given up by the smoke): on to the next one.
func _after_beat(r: RoadData, b: RoadBeatData) -> void:
	_retries = 0
	if replay:
		_card(b.title, "Gold lamp lit." if app.unlocks.has_gold(r.id, b.index) else "Done.", WALK_SECONDS, _close)
		return
	var last: bool = b == r.beats.back()
	if not last:
		_beat = r.beats[r.beats.find(b) + 1].index
		_card("Walking on", "On to %s." % r.beat(_beat).title, WALK_SECONDS, _play_beat)
		return
	if RoadBook.first_open(r, app.unlocks) == 0:
		RoadBook.mark_walked(app.unlocks, r, hero.id)
		_save()
	_leg += 1
	if r.arrival != "" and _leg >= legs.size():
		_card("The meeting spot", r.arrival, r.arrival_seconds, _close)
	else:
		_card("Walking on", "Across town.", WALK_SECONDS, _start_leg)


func _close() -> void:
	if _closed:
		return
	_closed = true
	if replay and _networked():
		app.lobby.local_replaying(false)
	elif _networked():
		_cleared = _total
		_report()
	var done: Callable = args.get("on_done", Callable())
	if app.top() == self:
		app.pop()
	if done.is_valid():
		done.call()
	if _networked() and app.net_flow != null:
		app.net_flow.catch_up()


func _save() -> void:
	if app.unlocks_path != "":
		app.save_unlocks()
