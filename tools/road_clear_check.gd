extends SceneTree
## Road at Dusk clear check (docs/architecture.md, Road clear check). Usage:
##   godot --headless --path . -s tools/road_clear_check.gd
##       replays every fixture in tests/fixtures/road_clear/ and prints a
##       Markdown table: hero, beat, goal, fail_bell, result, Bell cleared at.
##       Exit 1 when a "clear" fixture no longer clears its beat.
##   godot --headless --path . -s tools/road_clear_check.gd -- --search stoker:1,affineur:2 [--tries 400] [--seeds 1,2,3]
##       searches for a script that clears each named beat (RoadClearSearch)
##       and writes the fixture of each one found ("clear"). A beat with no
##       play found is reported with the best goal progress; its fixture is
##       left as it was. Name a beat as hero:beat:gold to search for a script
##       that also earns the beat's Gold (fixture <hero>_<beat>_gold.json).

var _search: Array[String] = []
var _tries: int = 400
var _seeds: PackedInt32Array = PackedInt32Array([1, 2, 3])


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--search":
				_search.assign(Array(v.split(",", false)))
				i += 1
			"--tries":
				_tries = int(v)
				i += 1
			"--seeds":
				_seeds = PackedInt32Array()
				for s: String in v.split(",", false):
					_seeds.append(int(s))
				i += 1
		i += 1
	if not _search.is_empty():
		quit(_run_search())
	else:
		quit(_run_check())


func _run_search() -> int:
	for item: String in _search:
		var parts: PackedStringArray = item.split(":")
		var hero: StringName = StringName(parts[0])
		var beat: int = int(parts[1])
		var gold: bool = parts.size() > 2 and parts[2] == "gold"
		var s: RoadClearSearch = RoadClearSearch.new()
		var t0: int = Time.get_ticks_msec()
		var p: RoadClearPlay = s.search(hero, beat, _tries, _seeds, 1, gold)
		var secs: float = float(Time.get_ticks_msec() - t0) / 1000.0
		if p == null:
			print("road_clear: %s %d: no play in %d tries, best progress %.2f, best goal aim %d monsters (%.0f s)" % [hero, beat, s.tries_made, s.best_progress, s.best_aim, secs])
			continue
		p.save()
		var r: RoadRunner = p.replay()
		print("road_clear: %s %d: cleared at Bell %d after %d tries, seed %d, %d commands, replay %s (%.0f s)" % [hero, beat, r.battle.bell_index, s.tries_made, p.seed, p.commands.size(), RoadRunner.Outcome.keys()[r.outcome], secs])
	return 0


func _run_check() -> int:
	var failed: int = 0
	print(table_header())
	for p: RoadClearPlay in RoadClearPlay.load_all():
		var row: Dictionary = check(p)
		print(row["line"])
		if p.status == "clear" and not bool(row["cleared"]):
			failed += 1
	print("road_clear: %d scripted plays no longer clear their beat" % failed)
	return 1 if failed > 0 else 0


static func table_header() -> String:
	return "| Hero | Beat | Goal | fail_bell | Cleared by | Bell |\n|---|---|---|---|---|---|"


## Replays `p` and returns {"cleared": bool, "bell": int, "line": String}.
static func check(p: RoadClearPlay) -> Dictionary:
	var beat: RoadBeatData = RoadBook.load_default().across_town(p.road_id).beat(p.beat_index)
	var goal: String = "; ".join(goal_texts(beat.win + beat.gold if p.gold else beat.win))
	if p.status != "clear":
		return {"cleared": false, "bell": -1, "line": "| %s | %d %s | %s | %d | no: %s | - |" % [p.road_id, p.beat_index, beat.title, goal, beat.fail_bell, p.reason]}
	var r: RoadRunner = p.replay()
	var ok: bool = p.met(r)
	var by: String = ("script, Gold" if p.gold else "script") if ok else "FAILED (%s)" % (r.fail_reason if r.outcome != RoadRunner.Outcome.SUCCESS else "no Gold")
	return {"cleared": ok, "bell": r.battle.bell_index, "line": "| %s | %d %s | %s | %d | %s | %d |" % [p.road_id, p.beat_index, beat.title, goal, beat.fail_bell, by, r.battle.bell_index]}


## Short text for each goal ("card_plays 1 three_course_supper, 2 hits").
static func goal_texts(goals: Array[RoadGoalData]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for g: RoadGoalData in goals:
		var s: String = "%s %d" % [g.counter, g.at_least]
		for k: String in ["card", "move_id", "event", "enemy"]:
			if str(g.get(k)) != "":
				s += " " + str(g.get(k))
		if g.min_hits > 0:
			s += ", %d hits" % g.min_hits
		if not g.statuses.is_empty():
			s += ", on %s" % "+".join(PackedStringArray(g.statuses))
		if g.out_of_telegraph:
			s += ", out of telegraph"
		if g.kills:
			s += ", kills"
		if g.force_at_least > 0:
			s += ", Force %d+" % g.force_at_least
		elif g.with_face:
			s += ", with a face"
		if g.min_amount > -1000000:
			s += ", %d+ dmg" % g.min_amount
		out.append(s)
	return out
