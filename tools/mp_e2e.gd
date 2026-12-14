extends SceneTree
## End-to-end multiplayer check. Usage:
##   godot --headless -s tools/mp_e2e.gd -- --clients N [--port P]
## Exit 0 when every peer's hashes matched, 1 on a failed check, 2 when ErrorWatch
## logged a script error. See tools/mp_e2e.sh and docs/networking.md.

var _watch: ErrorWatch
var _clients: int = 2
var _port: int = 36500


func _initialize() -> void:
	_watch = ErrorWatch.new()
	OS.add_logger(_watch)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		if args[i] == "--clients" and i + 1 < args.size():
			_clients = int(args[i + 1])
			i += 1
		elif args[i] == "--port" and i + 1 < args.size():
			_port = int(args[i + 1])
			i += 1
		i += 1
	_go.call_deferred()


func _go() -> void:
	var harness: MpE2eHarness = MpE2eHarness.new()
	root.add_child(harness)
	var res: Dictionary = await harness.run(_clients, _port)
	var code: int = 0 if bool(res["ok"]) else 1
	if _watch.errors > 0:
		printerr("mp_e2e: %d script error(s), first: %s" % [_watch.errors, _watch.first])
		code = 2
	print("mp_e2e: %d clients, %d fights, %s" % [_clients, int(res["fights"]), "OK" if code == 0 else "FAILED"])
	quit(code)
