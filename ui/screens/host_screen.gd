extends MenuScreen
## Host: open an ENet server and show this machine's IP and port, then the
## network lobby. The port is the network setting (default 24600).

var _error: String = ""


func build() -> void:
	var port: int = app.settings.get_int("network", "default_port")
	app.lobby.local_name = app.settings.get_string("network", "player_name")
	app.lobby.local_cleared_night1 = app.unlocks.has_cleared(1)
	var err: Error = app.net.host(port)
	if err != OK:
		_error = "Could not host: %s." % error_string(err)
		var failed: VBoxContainer = layout("Host a game")
		failed.add_child(UiKit.label(_error))
		call_deferred("_abandon")
		return
	app.lobby.open_as_host()
	# A campaign Night hosted from the Night select: the lobby plays that campaign.
	if app.session.save != null:
		app.lobby.set_campaign(app.session.save)
	app.session.hosting = true
	app.session.host_ip = NetSession.lan_address()
	app.session.host_port = port
	var c: VBoxContainer = layout("Host a game")
	var address: Label = UiKit.header("Share this address: %s:%d" % [app.session.host_ip, port])
	address.name = "Address"
	c.add_child(address)
	var open_lobby: Button = UiKit.button("Open lobby", func() -> void:
		app.push(&"net_lobby"))
	open_lobby.name = "OpenLobby"
	c.add_child(open_lobby)


func _exit_tree() -> void:
	if app == null or not is_instance_valid(app):
		return
	if app.net == null or not is_instance_valid(app.net):
		return
	# Pop removes this screen only once the lobby and the fight above it are gone.
	var ids: PackedStringArray = app.stack_ids()
	if ids.has("net_lobby") or ids.has("fight"):
		return
	if app.net.role == NetSession.Role.HOST:
		app.close_net()


func _abandon() -> void:
	if not is_inside_tree() or app == null or app.top() != self:
		return
	app.net_notice = _error
	app.pop()
