class_name MpRoadHarness
extends Node
## Headless check that a host and N clients start a Night 1 campaign with
## unwalked roads, each walks on their own machine at the same time, and the
## party reaches the chart together. Roads are closed after the parallel start
## is observed so the check stays short. See docs/networking.md.

const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch", &"lamplighter", &"bellringer", &"lockkeeper"]

var failures: Array[String] = []
var log_lines: Array[String] = []

var _apps: Array[MenuApp] = []
var _roots: Array[Node] = []


func run(client_count: int, port: int) -> Dictionary:
	if not await _open(client_count, port):
		return _result()
	await _walk_in_parallel()
	return _result()


func _result() -> Dictionary:
	_teardown()
	return {"ok": failures.is_empty(), "failures": failures, "log": log_lines}


func _fail(why: String) -> void:
	failures.append(why)
	printerr("mp_e2e FAIL: " + why)


func _log(line: String) -> void:
	log_lines.append(line)
	print("mp_e2e: " + line)


func _mount(index: int) -> MenuApp:
	var root: Node = Node.new()
	root.name = "RoadPeer%d" % index
	add_child(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var app: MenuApp = MenuApp.new()
	app.name = "App"
	app.auto_start = false
	app.settings_path = "user://mp_e2e_road_settings_%d.cfg" % index
	app.unlocks_path = "user://mp_e2e_road_unlocks_%d.tres" % index
	root.add_child(app)
	app.settings.set_value("network", "player_name", "Host" if index == 0 else "Client %d" % index)
	app.settings.set_value("network", "player_key", "mp-e2e-road-%d" % index)
	app.settings.set_value("audio", "master_volume", 0)
	_roots.append(root)
	_apps.append(app)
	return app


func _teardown() -> void:
	for app: MenuApp in _apps:
		if is_instance_valid(app):
			app.close_net()
	for root: Node in _roots:
		if is_instance_valid(root):
			root.queue_free()
	_roots.clear()
	_apps.clear()
	for i: int in 8:
		for p: String in ["user://mp_e2e_road_settings_%d.cfg" % i, "user://mp_e2e_road_unlocks_%d.tres" % i]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)


func _open(client_count: int, port: int) -> bool:
	var host: MenuApp = _mount(0)
	var save: CampaignSave = CampaignSave.new()
	save.rng_seed = 99
	host.session.save = save
	host.session.night = 1
	host.session.mode = MenuSession.Mode.CAMPAIGN
	host.settings.set_value("network", "default_port", port)
	host.push(&"host")
	if host.net.role != NetSession.Role.HOST:
		_fail("the host could not open port %d for the road check" % port)
		return false
	host.push(&"net_lobby")
	host.lobby.set_local_class(CLASSES[0])
	for i: int in client_count:
		var app: MenuApp = _mount(i + 1)
		var join: MenuScreen = app.push(&"join")
		(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
		(join.get(&"port_field") as SpinBox).value = port
		(join.get(&"join_button") as Button).pressed.emit()
		var ok: bool = await _until(func() -> bool:
			return app.top() != null and app.top().name == "net_lobby" and app.lobby.local_player() != null, 10.0)
		if not ok:
			_fail("road check: client %d did not reach the net lobby" % i)
			return false
		app.lobby.set_local_class(CLASSES[(i + 1) % CLASSES.size()])
		app.lobby.set_local_ready(true)
	host.lobby.set_local_ready(true)
	if not await _until(func() -> bool: return host.lobby.state.can_start(), 5.0):
		_fail("road check: the lobby never had every player ready")
		return false
	return true


func _walk_in_parallel() -> void:
	var host: MenuApp = _apps[0]
	(host.top().get(&"start_button") as Button).pressed.emit()
	if not await _until(func() -> bool: return _all_named("story_intro"), 8.0):
		_fail("road check: not every peer opened the story intro")
		return
	for app: MenuApp in _apps:
		_press(app, "Skip")
	if not await _until(func() -> bool: return _all_on_road(), 8.0):
		_fail("road check: players did not start their roads together (%s)" % _where())
		return
	_log("every peer is on their own Road at Dusk")
	# Host finishes first: clients still walking must stay on their road.
	_finish_road(host)
	await get_tree().process_frame
	await get_tree().process_frame
	for i: int in range(1, _apps.size()):
		if not _on_road(_apps[i]):
			_fail("road check: client %d left their road when the host arrived" % (i - 1))
			return
	for i: int in range(1, _apps.size()):
		_finish_road(_apps[i])
	if not await _until(func() -> bool: return host.lobby.party.all_arrived() or not host.lobby.party.active(), 8.0):
		_fail("road check: the party never arrived")
		return
	var intro: Node = host.top()
	if intro != null and intro.get(&"_together_left") != null:
		intro.set(&"_together_left", 0.0)
	if not await _until(func() -> bool: return host.top() != null and host.top().name == "tallow_map" and _all_named("tallow_map"), 12.0):
		_fail("road check: the party did not reach the chart together (%s)" % _where())
		return
	_log("parallel roads done; every peer is on the chart")


func _all_named(id: String) -> bool:
	for app: MenuApp in _apps:
		if app.top() == null or app.top().name != id:
			return false
	return true


func _all_on_road() -> bool:
	for app: MenuApp in _apps:
		if not _on_road(app):
			return false
	return true


func _on_road(app: MenuApp) -> bool:
	if app.top() == null:
		return false
	if app.top().name == "road":
		return true
	return app.top() is FightScreen and (app.top() as FightScreen).road != null


func _finish_road(app: MenuApp) -> void:
	var guard: int = 0
	while guard < 8 and _on_road(app):
		guard += 1
		if app.top().name == "fight":
			app.pop()
		if app.top() != null and app.top().name == "road":
			var road: RoadScreen = app.top() as RoadScreen
			road.legs.clear()
			road.call(&"_close")


func _press(app: MenuApp, button: String) -> void:
	if app.top() == null:
		return
	var b: Button = app.top().find_child(button, true, false) as Button
	if b != null:
		b.pressed.emit()


func _where() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for app: MenuApp in _apps:
		parts.append(String(app.top().name) if app.top() != null else "none")
	return ", ".join(parts)


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
