class_name FightLauncher
extends RefCounted
## Command-line start of a fight, skipping the menus:
##   godot --headless -- --autoplay [--seed N] [--class id]
## With no --class, the fight uses the first class in FightRunner.class_registry
## (starter classes from starter_unlocks.tres, then the other classes by id).
## That first class is the Stoker.
## The sim's batch bot plays the real fight screen through its input layer.
## The game quits when the fight ends: exit 0 on a win, loss or timeout,
## 2 on a script or engine error, 3 when the fight stops changing for 10 s,
## 1 on bad arguments.


## Starts an autoplay fight if the command line asks for one.
static func start_from_cmdline(app: MenuApp) -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.has("--autoplay"):
		return false
	var rng_seed: int = 1
	var class_id: String = ""
	var class_given: bool = false
	var i: int = 0
	while i < args.size():
		var value: String = args[i + 1] if i + 1 < args.size() else ""
		match args[i]:
			"--seed":
				if not value.is_valid_int():
					return _fail(app, "--seed needs an integer")
				rng_seed = value.to_int()
				i += 1
			"--class":
				if value.is_empty():
					return _fail(app, "--class needs a class id")
				class_id = value
				class_given = true
				i += 1
		i += 1
	if not class_given:
		var registry: Array[ClassData] = FightRunner.class_registry()
		if registry.is_empty():
			return _fail(app, "no classes in the registry")
		class_id = String(registry[0].id)
	var path: String = FightRunner.CLASS_DIR.path_join(class_id + ".tres")
	if not ResourceLoader.exists(path):
		return _fail(app, "no class %s" % class_id)
	var watch: ErrorWatch = ErrorWatch.new()
	OS.add_logger(watch)
	app.session.quick_fight = true
	var screen: FightScreen = app.push(&"fight", {
		"class_data": load(path) as ClassData,
		"seed": rng_seed,
		"autoplay": true,
		"quit_on_end": true,
	}) as FightScreen
	screen.error_watch = watch
	print("autoplay: %s, seed %d" % [class_id, rng_seed])
	return true


static func _fail(app: MenuApp, message: String) -> bool:
	printerr("autoplay: " + message)
	app.get_tree().quit(1)
	return true
