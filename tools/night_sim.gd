extends SceneTree
## Headless whole-Night simulator.
##
## Usage:
##   godot --headless -s tools/night_sim.gd -- --nights N --seed S --out path.json
##     [--players P] [--classes stoker,stoker] [--fathom F]
##     [--bot batch|keep1|asap] [--night 2]
##
## Plays N runs of a Night (Night 1 unless --night names another) through the
## deterministic core sim (NightRunner): its fights then its boss, in order, with hero HP carried between fights,
## and the fight heal from RulesData. Writes one JSON row per Night (win,
## fights_won, lost_at, timeouts, per-fight HP).
## Exit code 0 on success, 1 on bad arguments or a write failure, 2 when
## ErrorWatch logged a script error or push_error during the run (warnings
## do not count). Godot itself would still exit 0 after those errors.

const NightRunnerScript := preload("res://core/sim/night_runner.gd")

var _watch: ErrorWatch


func _init() -> void:
	_watch = ErrorWatch.new()
	OS.add_logger(_watch)
	var code: int = _run(OS.get_cmdline_user_args())
	if _watch.errors > 0:
		printerr("night_sim: %d script error(s), first: %s" % [_watch.errors, _watch.first])
		if code == 0:
			code = 2
	OS.remove_logger(_watch)
	quit(code)


func _run(args: PackedStringArray) -> int:
	var nights: int = 1
	var seed_value: int = 0
	var out_path: String = ""
	var options: Dictionary = {}
	var i: int = 0
	while i < args.size():
		var arg: String = args[i]
		var value: String = args[i + 1] if i + 1 < args.size() else ""
		match arg:
			"--nights":
				if not value.is_valid_int() or value.to_int() < 0:
					return _fail("--nights needs a non-negative integer")
				nights = value.to_int()
				i += 2
			"--seed":
				if not value.is_valid_int():
					return _fail("--seed needs an integer")
				seed_value = value.to_int()
				i += 2
			"--out":
				if value.is_empty():
					return _fail("--out needs a file path")
				out_path = value
				i += 2
			"--players":
				if not value.is_valid_int() or value.to_int() < 1 or value.to_int() > 6:
					return _fail("--players needs 1 to 6")
				options["players"] = value.to_int()
				i += 2
			"--fathom":
				if not value.is_valid_int() or value.to_int() < 0:
					return _fail("--fathom needs a non-negative integer")
				options["fathom"] = value.to_int()
				i += 2
			"--classes":
				options["classes"] = Array(value.split(",", false))
				i += 2
			"--night":
				if not value.is_valid_int() or NightList.load_default().entry(value.to_int()) == null or not NightList.load_default().entry(value.to_int()).has_content():
					return _fail("--night needs a Night with content")
				options["night_path"] = NightList.load_default().entry(value.to_int()).resource_path
				i += 2
			"--bot":
				if not BotPolicy.MODES.has(value):
					return _fail("--bot needs one of %s" % ", ".join(BotPolicy.MODES))
				options["bot"] = value
				i += 2
			"-h", "--help":
				print("Usage: godot --headless -s tools/night_sim.gd -- --nights N --seed S --out path.json [--players P] [--classes a,b] [--fathom F] [--bot batch|keep1|asap] [--night N]")
				return 0
			_:
				return _fail("unknown argument: %s" % arg)
	if out_path.is_empty():
		return _fail("--out is required")

	var summary: Dictionary = NightRunnerScript.run_batch(nights, seed_value, options)
	var json: String = JSON.stringify(summary, "  ")
	var abs_path: String = out_path
	var dir: String = abs_path.get_base_dir()
	if not dir.is_empty() and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.WRITE)
	if file == null:
		return _fail("cannot write %s (error %d)" % [abs_path, FileAccess.get_open_error()])
	file.store_string(json + "\n")
	file.close()
	print("night_sim: wrote %d night(s), seed %d, to %s" % [nights, seed_value, abs_path])
	return 0


func _fail(message: String) -> int:
	printerr("night_sim: " + message)
	return 1
