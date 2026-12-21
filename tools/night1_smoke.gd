extends SceneTree
## Night smoke run (docs/architecture.md, Night smoke). Usage:
##   godot --headless --path . -s tools/night1_smoke.gd -- [--night N] [--classes a,b] [--seeds 1,2,3] [--skip-lessons] [--out f.json]
## Plays a solo Night (Night 1 unless --night names another; tools/night2_smoke.gd
## is this with Night 2) through the real menus for every class and seed, plus
## one retry-after-loss run (with the Easings the retry offers switched on),
## one give-up-after-loss run and the unlock checks (with --skip-lessons, every
## Night plays Skip lessons: standard tide mixes, no lesson hints),
## then prints a Markdown report (and writes JSON and .md next to --out).
## Exit 0 when nothing was found, 1 when the report lists a problem, 2 when the
## harness itself could not run.

var _classes: Array[StringName] = []
var _seeds: PackedInt32Array = PackedInt32Array([1, 2, 3])
var _out: String = ""
var _skip_lessons: bool = false
var _night: int = 0


## The Night played when --night is not given.
func default_night() -> int:
	return 1


func _initialize() -> void:
	_night = default_night()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		var a: String = args[i]
		var v: String = args[i + 1] if i + 1 < args.size() else ""
		if a == "--classes":
			for c: String in v.split(",", false):
				_classes.append(StringName(c))
			i += 1
		elif a == "--seeds":
			_seeds = PackedInt32Array()
			for s: String in v.split(",", false):
				_seeds.append(int(s))
			i += 1
		elif a == "--night":
			_night = maxi(int(v), 1)
			i += 1
		elif a == "--skip-lessons":
			_skip_lessons = true
		elif a == "--out":
			_out = v
			i += 1
		i += 1
	if _classes.is_empty():
		_classes = Night1SmokeHarness.CLASS_IDS.duplicate()
	_go.call_deferred()


func _go() -> void:
	var h: Night1SmokeHarness = Night1SmokeHarness.new()
	h.skip_lessons = _skip_lessons
	h.night = _night
	root.add_child(h)
	var runs: Array = []
	for c: StringName in _classes:
		for s: int in _seeds:
			var r: Dictionary = h.run_night(c, s)
			print("night%d_smoke: %s seed %d: %s, fights won %d, lost %d, errors %d, soft-locks %d (%.1f s)" % [_night, c, s, r["result"], r["fights_won"], r["fights_lost"], r["errors"], (r["softlocks"] as Array).size(), r["seconds"]])
			runs.append(r)
	var first: StringName = _classes[0]
	var retry: Dictionary = h.run_night(first, _seeds[0], true)
	print("night%d_smoke: retry after loss (%s): %s, retries %d, fights won %d" % [_night, first, retry["result"], retry["retries"], retry["fights_won"]])
	var give_up: Dictionary = h.run_night(first, _seeds[0], false, true)
	print("night%d_smoke: give up after loss (%s): %s, unlocked %s" % [_night, first, give_up["result"], give_up["unlocked_by_run"]])
	var report: Dictionary = Night1SmokeReport.build(runs, retry, give_up, _night)
	var md: String = Night1SmokeReport.markdown(report)
	print(md)
	if not _out.is_empty():
		var f: FileAccess = FileAccess.open(_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
		f.close()
		var m: FileAccess = FileAccess.open(_out.get_basename() + ".md", FileAccess.WRITE)
		m.store_string(md)
		m.close()
	h.queue_free()
	quit(0 if (report["problems"] as Array).is_empty() else 1)
