class_name MpFlowHarness
extends Node
## End-to-end check of a whole network game through the real menus, over ENet
## on 127.0.0.1. One host MenuApp and N client MenuApps, each on its own
## SceneMultiplayer branch in this process. The clients join through the join
## screen, everyone picks a class and readies, and the host presses Start. The
## host then clicks through the Night (story Skip, map Begin, deck Start fight,
## result Continue, summary Continue) while every fight is played by the batch
## bot on every peer (`MenuSession.autoplay`). The clients only follow
## (`NetFlow`). After the Night, a client drops in the middle of a fight, and
## then the host quits. `docs/networking.md` (End-to-end check) lists the checks.
##
## `run()` returns {ok, failures, log, fights, hashes: Array[String]}.

const CLASSES: Array[StringName] = [&"stoker", &"kitchen_witch", &"lamplighter", &"bellringer", &"lockkeeper"]
## A lost fight is retried this many times before the run gives up.
const MAX_RETRIES: int = 3
## Seconds one screen may take before the run is called stuck.
const SCREEN_SECONDS: float = 300.0
const HOST_LEFT: String = "The host left the game."

var failures: Array[String] = []
var log_lines: Array[String] = []
## Final state hash of every peer, host first.
var hashes: Array[String] = []

var _apps: Array[MenuApp] = []
var _roots: Array[Node] = []
var _fights: int = 0
## Screens each client followed, in order.
var _seen: Array[PackedStringArray] = []


func run(client_count: int, port: int) -> Dictionary:
	if not await _open(client_count, port):
		return _result()
	if not await _play_night():
		return _result()
	await _drop_and_host_quit()
	return _result()


func _result() -> Dictionary:
	_teardown()
	return {"ok": failures.is_empty(), "failures": failures, "log": log_lines, "fights": _fights, "hashes": hashes}


func _fail(why: String) -> void:
	failures.append(why)
	printerr("mp_e2e FAIL: " + why)


func _log(line: String) -> void:
	log_lines.append(line)
	print("mp_e2e: " + line)


# --- Setup --------------------------------------------------------------------

func _mount(index: int) -> MenuApp:
	var root: Node = Node.new()
	root.name = "Peer%d" % index
	add_child(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var app: MenuApp = MenuApp.new()
	app.name = "App"
	app.auto_start = false
	app.settings_path = "user://mp_e2e_settings_%d.cfg" % index
	app.unlocks_path = "user://mp_e2e_unlocks_%d.tres" % index
	root.add_child(app)
	RoadBook.load_default().mark_all_walked(app.unlocks)
	app.settings.set_value("network", "player_name", "Host" if index == 0 else "Client %d" % index)
	app.settings.set_value("network", "player_key", "mp-e2e-seat-%d" % index)
	app.settings.set_value("audio", "master_volume", 0)
	app.session.autoplay = true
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
		for p: String in ["user://mp_e2e_settings_%d.cfg" % i, "user://mp_e2e_unlocks_%d.tres" % i]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)


func _open(client_count: int, port: int) -> bool:
	var host: MenuApp = _mount(0)
	var save: CampaignSave = CampaignSave.new()
	save.rng_seed = 4242
	host.session.save = save
	host.session.night = 1
	host.session.mode = MenuSession.Mode.CAMPAIGN
	host.settings.set_value("network", "default_port", port)
	host.push(&"host")
	if host.net.role != NetSession.Role.HOST:
		_fail("the host could not open port %d" % port)
		return false
	host.push(&"net_lobby")
	host.lobby.set_local_class(CLASSES[0])
	for i: int in client_count:
		var app: MenuApp = _mount(i + 1)
		_seen.append(PackedStringArray())
		app.net_flow.followed.connect(func(id: StringName) -> void: _seen[i].append(String(id)))
		var join: MenuScreen = app.push(&"join")
		(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
		(join.get(&"port_field") as SpinBox).value = port
		(join.get(&"join_button") as Button).pressed.emit()
		var ok: bool = await _until(func() -> bool:
			return app.top() != null and app.top().name == "net_lobby" and app.lobby.local_player() != null, 10.0)
		if not ok:
			_fail("client %d did not reach the net lobby" % i)
			return false
		var cls: StringName = CLASSES[(i + 1) % CLASSES.size()]
		app.lobby.set_local_class(cls)
		if not await _until(func() -> bool: return app.lobby.local_player().class_id == cls, 5.0):
			_fail("client %d's class pick never came back" % i)
			return false
		app.lobby.set_local_ready(true)
	host.lobby.set_local_ready(true)
	if not await _until(func() -> bool: return host.lobby.state.can_start() and host.lobby.state.players.size() == client_count + 1, 5.0):
		_fail("the lobby never had every player ready")
		return false
	_log("%d peers in the lobby" % _apps.size())
	return true


# --- The Night ------------------------------------------------------------------

## Clicks the host through the whole Night. Returns false when it got stuck.
func _play_night() -> bool:
	var host: MenuApp = _apps[0]
	var start: Button = host.top().get(&"start_button") as Button
	start.pressed.emit()
	var retries: int = 0
	var last_screen: String = ""
	var since: int = Time.get_ticks_msec()
	while true:
		await get_tree().process_frame
		var top: MenuScreen = host.top()
		var id: String = String(top.name) if top != null else ""
		if id != last_screen:
			last_screen = id
			since = Time.get_ticks_msec()
		elif float(Time.get_ticks_msec() - since) / 1000.0 > SCREEN_SECONDS:
			_fail("the host stayed on %s for %d s" % [id, int(SCREEN_SECONDS)])
			return false
		if not await _clients_on(id):
			return false
		match id:
			"story_intro", "tallow_map", "deck_view":
				_press(top, {"story_intro": "Skip", "tallow_map": "Begin", "deck_view": "StartFight"}[id])
			"fight":
				var fs: FightScreen = top as FightScreen
				if fs.session.net == null:
					_fail("the host's fight is not shared")
					return false
			"fight_result":
				_fights += 1
				_check_fight_hashes()
				var won: bool = bool(top.get(&"won"))
				var run: CampaignRun = host.session.campaign
				_log("fight %d (%s): %s at tick %d" % [_fights, _node_name(run), "won" if won else "lost", host.net.battle.tick])
				_check_hp_carry(won)
				if not won:
					retries += 1
					if retries > MAX_RETRIES:
						_fail("fight %d lost %d times" % [_fights, retries])
						return false
					_press(top, "Retry")
				else:
					_press(top, "Continue")
			"night_summary":
				_final_hashes()
				_press(top, "Continue")
			"net_lobby":
				if not await _until(func() -> bool: return _all_on("net_lobby"), 10.0):
					_fail("a client did not return to the net lobby")
					return false
				_log("night over after %d fights; clients saw %s" % [_fights, ", ".join(_seen[0])])
				for want: String in ["story_intro", "tallow_map", "deck_view", "fight", "fight_result", "night_summary", "net_lobby"]:
					for i: int in _seen.size():
						if not _seen[i].has(want):
							_fail("client %d never showed %s" % [i, want])
				var approach: bool = false
				for i: int in _seen[0].size():
					if _seen[0][i] == "story_intro" and i > 0:
						approach = true
				if not approach:
					_fail("the clients never showed the approach or outro story")
				return failures.is_empty()
			_:
				_fail("the host is on an unexpected screen %s" % id)
				return false
	return false


func _node_name(run: CampaignRun) -> String:
	if run == null or run.current_node() == null:
		return "standard"
	return run.current_node().display_name


## Waits until every client shows the host's screen `id` (the fight screen
## counts once its Battle is the host's fight).
func _clients_on(id: String) -> bool:
	if id == "" or not NetFlow.SCREENS.has(StringName(id)):
		return true
	var ok: bool = await _until(func() -> bool: return _all_on(id), 15.0)
	if not ok:
		var where: PackedStringArray = PackedStringArray()
		for i: int in range(1, _apps.size()):
			where.append(String(_apps[i].top().name) if _apps[i].top() != null else "none")
		_fail("clients did not follow the host to %s (they show %s)" % [id, ", ".join(where)])
	return ok


func _all_on(id: String) -> bool:
	for i: int in range(1, _apps.size()):
		var top: MenuScreen = _apps[i].top()
		if top == null or top.name != id:
			return false
	return true


func _press(screen: MenuScreen, button: String) -> void:
	var b: Button = screen.find_child(button, true, false) as Button
	if b == null:
		_fail("%s has no %s button" % [screen.name, button])
		return
	b.pressed.emit()


## At each result screen every client's Battle must be the host's.
func _check_fight_hashes() -> void:
	var host_hash: String = BattleStateHash.of(_apps[0].net.battle)
	for i: int in range(1, _apps.size()):
		var net: NetSession = _apps[i].net
		if net.battle == null or BattleStateHash.of(net.battle) != host_hash:
			_fail("fight %d: client %d's final state differs from the host's" % [_fights, i - 1])
		if net.desync_count > 0:
			_fail("fight %d: client %d reported %d hash mismatches" % [_fights, i - 1, net.desync_count])


## After a won fight every hero's carried HP is its end HP (healed by the rules'
## percent); each client holds the same numbers once the host continues.
func _check_hp_carry(won: bool) -> void:
	if not won:
		return
	var b: Battle = _apps[0].net.battle
	var hp: RunHp = _apps[0].session.run_hp
	for row: Variant in b.result()["heroes"]:
		var r: Dictionary = row
		var id: int = int(r["player"])
		var end_hp: int = maxi(0, int(r["end_hp"]))
		var max_hp: int = int(r["max_hp"])
		var want: int = mini(max_hp, end_hp + (max_hp * _apps[0].rules.fight_heal_percent + 99) / 100)
		if hp.start_hp(id) != want:
			_fail("fight %d: hero %d carries %d HP, wanted %d" % [_fights, id, hp.start_hp(id), want])


## Every peer's final state: the last fight's state hash, the campaign run, every
## hero's carried HP and the night totals.
func _final_hashes() -> void:
	hashes.clear()
	for app: MenuApp in _apps:
		hashes.append(final_state_hash(app))
	for i: int in range(1, hashes.size()):
		if hashes[i] != hashes[0]:
			_fail("client %d's final state hash differs from the host's" % (i - 1))
	_log("final state hash %s on all %d peers" % [hashes[0].left(16), hashes.size()] if failures.is_empty() else "final state hashes differ")


static func final_state_hash(app: MenuApp) -> String:
	var state: Dictionary = NetFlow.run_state(app.session)
	var text: String = "%s\n%s\n%s" % [BattleStateHash.of(app.net.battle) if app.net.battle != null else "", JSON.stringify(state, "", true), String(app.top().name)]
	return text.sha256_text()


# --- Drop and host quit ---------------------------------------------------------

## The host starts again. In the middle of the first fight client 0 drops: the
## host and the other clients carry on with its hero standing idle. Then the
## host quits and every client lands on Play with a message.
func _drop_and_host_quit() -> void:
	var host: MenuApp = _apps[0]
	if _apps.size() < 3:
		_fail("the drop check needs at least 2 clients")
		return
	(host.top().get(&"start_button") as Button).pressed.emit()
	var in_fight: bool = await _until(func() -> bool:
		var top: MenuScreen = host.top()
		if top == null:
			return false
		if top.name == "story_intro" or top.name == "tallow_map" or top.name == "deck_view":
			if _all_on(String(top.name)):
				_press(top, {"story_intro": "Skip", "tallow_map": "Begin", "deck_view": "StartFight"}[String(top.name)])
			return false
		return top.name == "fight" and host.net.battle != null and host.net.battle.tick > 150 and _all_on("fight"), 120.0)
	if not in_fight:
		_fail("the second game never reached a fight")
		return
	var dropper: MenuApp = _apps[1]
	var dropped_peer: int = dropper.lobby.local_peer_id()
	var dropped_player: int = dropper.net.my_player_id
	dropper.to_title()
	var tick_at_drop: int = host.net.battle.tick
	var survivor: MenuApp = _apps[2]
	var applied: int = survivor.net.ticks_stepped
	var carried_on: bool = await _until(func() -> bool:
		return host.net.dropped_peers.has(dropped_peer) and host.net.battle.tick > tick_at_drop + 150 or host.net.battle.ended, 60.0)
	if not carried_on:
		_fail("the host stopped after client 0 dropped (tick %d)" % host.net.battle.tick)
		return
	if survivor.net.ticks_stepped <= applied:
		_fail("the other client stopped getting the host's state after the drop")
	var idle: Unit = null
	for u: Unit in host.net.battle.heroes():
		if u.hero.player_id == dropped_player:
			idle = u
	if idle == null:
		_fail("the dropped player's hero left the fight")
	_log("client 0 dropped at tick %d; the fight went on to tick %d with its hero in place" % [tick_at_drop, host.net.battle.tick])
	host.to_title()
	var back: bool = await _until(func() -> bool:
		var top: MenuScreen = survivor.top()
		return top != null and top.name == "play" and survivor.net.role == NetSession.Role.OFFLINE, 10.0)
	if not back:
		_fail("a client did not return to Play when the host quit (it shows %s)" % (String(survivor.top().name) if survivor.top() != null else "none"))
		return
	var notice: Label = survivor.top().get(&"notice") as Label
	if notice == null or notice.text != HOST_LEFT or not notice.visible:
		_fail("the client's Play screen does not say the host left")
	_log("host quit: the clients are on Play with \"%s\"" % HOST_LEFT)


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
