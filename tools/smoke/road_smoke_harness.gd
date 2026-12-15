class_name RoadSmokeHarness
extends Node
## Headless Road at Dusk smoke run (docs/architecture.md, Road smoke). For a
## hero and a seed it opens the real menus on a fresh profile and walks that
## hero's whole road (Out the Door, then Across Town) through the road and
## fight screens, with the batch bot playing every beat. A beat the bot fails
## is retried up to `MAX_RETRIES` times and then given up, so one run always
## reaches the meeting spot. It reports instead of asserting:
##
## - beats: every attempt, cleared or lost (and why), with its Gold;
## - errors: engine and script errors seen while it ran;
## - softlocks: no fight progress for `SOFTLOCK_SECONDS` of game time, a beat
##   still running past its Bell limit, or a screen with no way forward;
## - profile: what the walk wrote (beats done, Gold lamps, notes, lessons,
##   roads walked).
##
## `run_campaign` checks the campaign flow instead: title, campaign slot,
## lobby, class select, bag pool and the story intro's Skip must still walk
## the road and come back to the intro's bridge panel and the map.
##
## Settings, unlocks and the campaign slot are its own files; the player's
## slot 1 file is moved aside while a run needs it and put back.

const SETTINGS_PATH: String = "user://road_smoke_settings.cfg"
const UNLOCKS_PATH: String = "user://road_smoke_unlocks.tres"
const SLOT: int = 0
const BACKUP_SUFFIX: String = ".road_smoke_backup"
const CLASS_IDS: Array[StringName] = [&"kitchen_witch", &"stoker", &"lamplighter", &"lockkeeper", &"bellringer", &"affineur", &"scrap_shepherd", &"underwriter", &"notary_of_the_deep", &"the_half_drowned"]
const MAX_RETRIES: int = 2
const SOFTLOCK_SECONDS: float = 30.0
const CHUNK: int = 15
const MAX_STEPS: int = 400

var watch: ErrorWatch
var app: MenuApp
var _report: Dictionary = {}


func _ready() -> void:
	watch = ErrorWatch.new()
	OS.add_logger(watch)


func _exit_tree() -> void:
	if watch != null:
		OS.remove_logger(watch)


## Walks `class_id`'s whole road on a fresh profile with `seed`.
func run_road(class_id: StringName, seed: int) -> Dictionary:
	_begin("road", class_id, seed)
	var hero: ClassData = app.codex.find_class(class_id)
	var legs: Array[RoadBook.Leg] = RoadBook.load_default().plan(app.unlocks, class_id)
	var done: Array[bool] = [false]
	var screen: RoadScreen = app.push(&"road", {"class_data": hero, "legs": legs, "seed": seed, "autoplay": true, "on_done": func() -> void: done[0] = true}) as RoadScreen
	screen.max_retries = MAX_RETRIES
	var rows: Array = []
	screen.tree_exiting.connect(func() -> void: rows.append_array(screen.log_rows))
	await _drive(screen, done)
	_report["beats"] = rows
	_report["result"] = "arrived" if done[0] else String(_report.get("result", "stuck"))
	return _end()


## The campaign flow for `class_id`: the road plays from the story intro (its
## Skip included) and the run reaches the Tallow Reach map.
func run_campaign(class_id: StringName, seed: int) -> Dictionary:
	_begin("campaign", class_id, seed)
	if _press("PlayButton") and _press("Campaign") and _press("Slot1") and _press("PlayNight") and _expect("lobby"):
		app.session.fight_seed = seed
		var toggle: CheckButton = app.top().get(&"ready_toggle") as CheckButton
		if toggle != null:
			toggle.button_pressed = true
		if _press("Start") and _press(String(class_id)) and _press("Confirm") and _expect("bag_pool") and _press("Done") and _expect("story_intro") and _press("Skip"):
			await get_tree().process_frame
			var road: RoadScreen = _open_road()
			if road == null:
				_softlock("Skip in the story intro did not start the road (top: %s)" % app.top().name)
			else:
				road.max_retries = MAX_RETRIES
				var rows: Array = []
				road.tree_exiting.connect(func() -> void: rows.append_array(road.log_rows))
				var done: Array[bool] = [false]
				await _drive(road, done)
				_report["beats"] = rows
				_report["result"] = "map" if String(app.top().name) == "tallow_map" else "stuck at %s" % app.top().name
	return _end()


## The road screen on the stack (its first beat may already be on top).
func _open_road() -> RoadScreen:
	for screen: MenuScreen in app._stack:
		if screen is RoadScreen:
			return screen as RoadScreen
	return null


func _drive(screen: RoadScreen, done: Array[bool]) -> void:
	var steps: int = 0
	while steps < MAX_STEPS:
		steps += 1
		await get_tree().process_frame
		var top: MenuScreen = app.top()
		if top is FightScreen and (top as FightScreen).road != null:
			if not _play_beat(top as FightScreen):
				return
		elif top == screen:
			if screen.waiting():
				screen.go_on()
		elif done[0] or not is_instance_valid(screen) or not app.stack_ids().has("road"):
			return
		else:
			_softlock("screen %s during the road" % top.name)
			return
	_softlock("more than %d steps without reaching the meeting spot" % MAX_STEPS)


## Plays one beat to its end. False when it had to be abandoned.
func _play_beat(fight: FightScreen) -> bool:
	var r: RoadRunner = fight.road
	var b: Battle = r.battle
	fight.autoplay = RoadAutoplay.new(fight, BotPolicy.new(b.rules, "batch"))
	var rate: int = b.rules.tick_rate
	var cap: int = (maxi(r.beat.fail_bell, 1) + 4) * int(b.rules.bell_seconds * rate)
	var quiet: int = 0
	var seen: int = b.events.size()
	var flagged: bool = false
	while not b.ended:
		fight.run_ticks(CHUNK)
		var moved: bool = false
		for i: int in range(seen, b.events.size()):
			var t: BattleEvent.Type = b.events[i].type
			if t in [BattleEvent.Type.DAMAGE, BattleEvent.Type.UNIT_DIED, BattleEvent.Type.MOVED, BattleEvent.Type.CARD_PLAYED, BattleEvent.Type.CLASS_MOVE, BattleEvent.Type.BELL]:
				moved = true
		seen = b.events.size()
		quiet = 0 if moved else quiet + CHUNK
		if quiet >= int(SOFTLOCK_SECONDS * rate) and not flagged:
			flagged = true
			_softlock("%s beat %d: no progress for %d s at tick %d" % [r.road.id, r.beat.index, int(SOFTLOCK_SECONDS), b.tick])
		if b.tick > cap:
			_softlock("%s beat %d: still running past its Bell limit (Bell %d)" % [r.road.id, r.beat.index, b.bell_index])
			return false
	if OS.get_environment("ROAD_SMOKE_DEBUG") != "":
		var parts: PackedStringArray = PackedStringArray()
		for g: RoadGoalData in r.beat.win:
			parts.append("%s %d/%d" % [g.counter, r.count(g), g.at_least])
		print("road_smoke: %s beat %d attempt %d: %s at Bell %d (%s) goal plays %d moves %d" % [r.road.id, r.beat.index, r.retries + 1, RoadRunner.Outcome.keys()[r.outcome], b.bell_index, ", ".join(parts), (fight.autoplay as RoadAutoplay).goal_plays, (fight.autoplay as RoadAutoplay).goal_moves])
	fight.finish()
	return true


func _press(node_name: String) -> bool:
	var top: MenuScreen = app.top()
	var b: BaseButton = top.find_child(node_name, true, false) as BaseButton if top != null else null
	if b == null or b.disabled:
		_softlock("no way forward: %s has no enabled %s button" % [top.name if top != null else "(none)", node_name])
		return false
	b.pressed.emit()
	return true


func _expect(screen: String) -> bool:
	var now: String = String(app.top().name) if app.top() != null else "(none)"
	if now != screen:
		_softlock("expected the %s screen, got %s" % [screen, now])
		return false
	return true


func _softlock(what: String) -> void:
	(_report["softlocks"] as Array).append(what)
	if String(_report.get("result", "")).is_empty():
		_report["result"] = "softlock"


func _begin(kind: String, class_id: StringName, seed: int) -> void:
	_report = {"kind": kind, "class": String(class_id), "seed": seed, "result": "", "beats": [], "softlocks": [], "errors": 0, "first_error": "", "_errors_before": watch.errors, "_ms": Time.get_ticks_msec()}
	var slot: String = CampaignSave.slot_path(SLOT)
	if FileAccess.file_exists(slot) and not FileAccess.file_exists(slot + BACKUP_SUFFIX):
		DirAccess.rename_absolute(slot, slot + BACKUP_SUFFIX)
	for p: String in [slot, SETTINGS_PATH, UNLOCKS_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	app = MenuApp.new()
	app.settings_path = SETTINGS_PATH
	app.unlocks_path = UNLOCKS_PATH
	app.campaign_slots_root = ""
	app.auto_start = false
	app.size = Vector2(1920, 1080)
	add_child(app)
	app.session.autoplay = true
	app.push(&"title")


func _end() -> Dictionary:
	var u: UnlockState = app.unlocks
	_report["profile"] = {
		"out_the_door_done": u.out_the_door_done, "roads_done": Array(u.roads_done), "beats_done": u.road_beats_done.size(),
		"gold": Array(u.road_gold), "notes": u.road_notes.size(), "lessons": Array(u.lessons_done),
	}
	app.free()
	app = null
	var slot: String = CampaignSave.slot_path(SLOT)
	for p: String in [slot, SETTINGS_PATH, UNLOCKS_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if FileAccess.file_exists(slot + BACKUP_SUFFIX):
		DirAccess.rename_absolute(slot + BACKUP_SUFFIX, slot)
	_report["errors"] = watch.errors - int(_report["_errors_before"])
	if int(_report["errors"]) > 0:
		_report["first_error"] = watch.first
	_report["seconds"] = float(Time.get_ticks_msec() - int(_report["_ms"])) / 1000.0
	_report.erase("_errors_before")
	_report.erase("_ms")
	return _report


## Totals over every run: beats cleared and lost, Gold, soft-locks, errors.
static func summary(runs: Array) -> Dictionary:
	var out: Dictionary = {"runs": runs.size(), "attempts": 0, "clears": 0, "losses": 0, "given_up": 0, "gold": 0, "softlocks": 0, "errors": 0, "per_beat": {}}
	var per: Dictionary = out["per_beat"]
	for r: Dictionary in runs:
		out["softlocks"] = int(out["softlocks"]) + (r["softlocks"] as Array).size()
		out["errors"] = int(out["errors"]) + int(r["errors"])
		var last: Dictionary = {}
		for row: Dictionary in r["beats"]:
			var key: String = "%s %s/%d" % [r["class"], row["road"], row["beat"]]
			if not per.has(key):
				per[key] = {"clears": 0, "losses": 0, "gold": 0, "reasons": {}}
			var p: Dictionary = per[key]
			out["attempts"] = int(out["attempts"]) + 1
			if row["outcome"] == "clear":
				out["clears"] = int(out["clears"]) + 1
				p["clears"] = int(p["clears"]) + 1
				if bool(row["gold"]):
					out["gold"] = int(out["gold"]) + 1
					p["gold"] = int(p["gold"]) + 1
			else:
				out["losses"] = int(out["losses"]) + 1
				p["losses"] = int(p["losses"]) + 1
				var why: Dictionary = p["reasons"]
				why[row["reason"]] = int(why.get(row["reason"], 0)) + 1
				if int(row["retries"]) >= MAX_RETRIES:
					out["given_up"] = int(out["given_up"]) + 1
	return out


static func markdown(runs: Array, s: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# Road at Dusk smoke")
	lines.append("")
	lines.append("Runs %d · beat attempts %d · clears %d · losses %d · given up %d · Gold %d · soft-locks %d · errors %d" % [s["runs"], s["attempts"], s["clears"], s["losses"], s["given_up"], s["gold"], s["softlocks"], s["errors"]])
	lines.append("")
	lines.append("| Run | Result | Soft-locks | Errors | Seconds |")
	lines.append("|---|---|---|---|---|")
	for r: Dictionary in runs:
		lines.append("| %s %s seed %d | %s | %d | %d | %.1f |" % [r["kind"], r["class"], r["seed"], r["result"], (r["softlocks"] as Array).size(), r["errors"], r["seconds"]])
	lines.append("")
	lines.append("| Beat | Clears | Losses | Gold | Loss reasons |")
	lines.append("|---|---|---|---|---|")
	var per: Dictionary = s["per_beat"]
	var keys: Array = per.keys()
	keys.sort()
	for k: String in keys:
		var p: Dictionary = per[k]
		lines.append("| %s | %d | %d | %d | %s |" % [k, p["clears"], p["losses"], p["gold"], JSON.stringify(p["reasons"])])
	for r: Dictionary in runs:
		for sl: String in r["softlocks"]:
			lines.append("- soft-lock (%s %s seed %d): %s" % [r["kind"], r["class"], r["seed"], sl])
		if int(r["errors"]) > 0:
			lines.append("- errors (%s %s seed %d): %s" % [r["kind"], r["class"], r["seed"], r["first_error"]])
	return "\n".join(lines) + "\n"
