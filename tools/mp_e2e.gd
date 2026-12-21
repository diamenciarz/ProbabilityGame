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
	var code: int = 0
	var only: String = OS.get_environment("MP_E2E_ONLY")
	if only != "net" and only != "flow":
		var roads: MpRoadHarness = MpRoadHarness.new()
		root.add_child(roads)
		var walked: Dictionary = await roads.run(_clients, _port + 6)
		roads.queue_free()
		print("mp_e2e: parallel roads, %d clients, %s" % [_clients, "OK" if bool(walked["ok"]) else "FAILED"])
		if not bool(walked["ok"]):
			code = 1
		await process_frame
	if only != "net":
		var flow: MpFlowHarness = MpFlowHarness.new()
		root.add_child(flow)
		var played: Dictionary = await flow.run(_clients, _port)
		flow.queue_free()
		print("mp_e2e: campaign flow, %d clients, %d fights, %s" % [_clients, int(played["fights"]), "OK" if bool(played["ok"]) else "FAILED"])
		for h: String in played["hashes"]:
			print("mp_e2e: final state hash ", h)
		if not bool(played["ok"]):
			code = 1
		await process_frame
	if only == "flow":
		_finish(code, 0)
		return
	var harness: MpE2eHarness = MpE2eHarness.new()
	root.add_child(harness)
	var res: Dictionary = await harness.run(_clients, _port + 3)
	if not bool(res["ok"]):
		code = 1
	_finish(code, int(res["fights"]))


func _finish(code: int, fights: int) -> void:
	if _watch.errors > 0:
		printerr("mp_e2e: %d script error(s), first: %s" % [_watch.errors, _watch.first])
		code = 2
	print("mp_e2e: %d clients, net check %d fights, %s" % [_clients, fights, "OK" if code == 0 else "FAILED"])
	quit(code)
