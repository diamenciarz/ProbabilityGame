extends SceneTree
## Headless fight simulator.
##
## Usage:
##   godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out path.json
##     [--players P] [--classes stoker,stoker] [--fathom F] [--modifiers id,id]
##     [--bot batch|keep1|asap] [--encounter id] [--night]
##
## --night treats the fights as one Night: hero HP carries from a won fight
## to the next (with the fight heal), and a lost fight starts a fresh night.
##
## Runs N real fights (bot party against the standard encounter) through the
## deterministic core sim and writes a JSON summary.
## Exit code 0 on success, 1 on bad arguments or a write failure, 2 when
## ErrorWatch logged a script error or push_error during the run (warnings
## do not count). Godot itself would still exit 0 after those errors.

const FightRunnerScript := preload("res://core/sim/fight_runner.gd")

var _watch: ErrorWatch


func _init() -> void:
	_watch = ErrorWatch.new()
	OS.add_logger(_watch)
	var code: int = _run(OS.get_cmdline_user_args())
	if _watch.errors > 0:
		printerr("sim_runner: %d script error(s), first: %s" % [_watch.errors, _watch.first])
		if code == 0:
			code = 2
	OS.remove_logger(_watch)
	quit(code)


func _run(args: PackedStringArray) -> int:
	var fights: int = 1
	var seed_value: int = 0
	var out_path: String = ""
	var options: Dictionary = {}
	var i: int = 0
	while i < args.size():
		var arg: String = args[i]
		var value: String = args[i + 1] if i + 1 < args.size() else ""
		match arg:
			"--fights":
				if not value.is_valid_int() or value.to_int() < 0:
					return _fail("--fights needs a non-negative integer")
				fights = value.to_int()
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
			"--modifiers":
				options["modifiers"] = Array(value.split(",", false))
				i += 2
			"--bot":
				if not BotPolicy.MODES.has(value):
					return _fail("--bot needs one of %s" % ", ".join(BotPolicy.MODES))
				options["bot"] = value
				i += 2
			"--encounter":
				if value.is_empty() or value.begins_with("--"):
					return _fail("--encounter needs an id under data/encounters/")
				options["encounter"] = value
				i += 2
			"--night":
				options["night"] = true
				i += 1
			"-h", "--help":
				print("Usage: godot --headless -s tools/sim_runner.gd -- --fights N --seed S --out path.json [--players P] [--classes a,b] [--fathom F] [--modifiers a,b] [--bot batch|keep1|asap] [--encounter id] [--night]")
				return 0
			_:
				return _fail("unknown argument: %s" % arg)
	if out_path.is_empty():
		return _fail("--out is required")
	if options.has("encounter"):
		var encounter_path: String = "res://data/encounters/%s.tres" % String(options["encounter"])
		if load(encounter_path) == null:
			return _fail("unknown encounter %s" % String(options["encounter"]))

	var summary: Dictionary = FightRunnerScript.run_batch(fights, seed_value, options)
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
	print("sim_runner: wrote %d fight(s), seed %d, to %s" % [fights, seed_value, abs_path])
	return 0


func _fail(message: String) -> int:
	printerr("sim_runner: " + message)
	return 1
