extends MenuScreen
## Join by IP. Connects with NetSession. A refused connection or a timeout
## shows a message on Play and leaves the session.

## Shown when the host refuses the connection, including a full lobby.
const REFUSED_MESSAGE: String = "Could not join: the host refused the connection. A lobby holds at most 6 players."
## Shown when the address or port is missing. Stays on this screen.
const ADDRESS_MESSAGE: String = "Enter an IP address and a port from 1 to 65535."
## Shown when the host never answers. UDP has no refused packet, so an
## unreachable host and a closed port both land here.
const UNREACHABLE_MESSAGE: String = "Could not join: the host did not answer. Check the address and port, and that the host is still in the lobby."

var ip_field: LineEdit
var port_field: SpinBox
var error_label: Label
var join_button: Button
## Seconds to wait for the host before returning to Play.
var timeout_seconds: float = 5.0

var _recent: VBoxContainer
var _waiting: bool = false
var _closed: bool = false
var _deadline_msec: int = 0
var _ip: String = ""
var _port: int = 0


func build() -> void:
	var c: VBoxContainer = layout("Join by IP")
	var row: HBoxContainer = UiKit.hbox()
	ip_field = LineEdit.new()
	ip_field.placeholder_text = "IP address"
	ip_field.custom_minimum_size.x = 320
	row.add_child(ip_field)
	port_field = SpinBox.new()
	port_field.min_value = 1
	port_field.max_value = 65535
	port_field.value = app.settings.get_int("network", "default_port")
	row.add_child(port_field)
	join_button = UiKit.button("Join", attempt_join)
	join_button.name = "Join"
	row.add_child(join_button)
	c.add_child(row)
	error_label = UiKit.label("")
	error_label.name = "Error"
	c.add_child(error_label)
	c.add_child(UiKit.header("Recent"))
	_recent = UiKit.vbox(6)
	c.add_child(_recent)
	_fill_recent()


func on_shown() -> void:
	_closed = false
	_waiting = false
	if join_button != null:
		join_button.disabled = false
	if error_label != null and error_label.text == "Connecting…":
		error_label.text = ""
	super.on_shown()


func _exit_tree() -> void:
	_stop_wait()
	if app == null or not is_instance_valid(app):
		return
	if app.net == null or not is_instance_valid(app.net):
		return
	if app.stack_ids().has("net_lobby"):
		return
	if app.net.role == NetSession.Role.CLIENT:
		app.close_net()


func _process(_delta: float) -> void:
	if not _waiting:
		return
	if Time.get_ticks_msec() >= _deadline_msec:
		_fail(UNREACHABLE_MESSAGE)


func _fill_recent() -> void:
	UiKit.clear(_recent)
	var list: PackedStringArray = app.settings.recent_addresses()
	if list.is_empty():
		_recent.add_child(UiKit.dim("No addresses yet."))
	for address: String in list:
		_recent.add_child(UiKit.button(address, _use.bind(address)))


func _use(address: String) -> void:
	var parts: PackedStringArray = address.rsplit(":", true, 1)
	ip_field.text = parts[0]
	if parts.size() == 2:
		port_field.value = parts[1].to_int()


func attempt_join() -> void:
	if _waiting or _closed:
		return
	var ip: String = ip_field.text.strip_edges()
	var port: int = int(port_field.value)
	if ip == "" or port < 1 or port > 65535:
		error_label.text = ADDRESS_MESSAGE
		return
	var address_why: String = NetSession.address_problem(ip)
	if address_why != "":
		error_label.text = address_why
		return
	app.settings.remember_address("%s:%d" % [ip, port])
	app.save_settings()
	_fill_recent()
	_ip = ip
	_port = port
	app.lobby.local_name = app.settings.get_string("network", "player_name")
	app.lobby.local_cleared_night1 = app.unlocks.has_cleared(1)
	var key: String = app.settings.get_string("network", "player_key")
	if key == "":
		key = "%08x%08x" % [randi(), randi()]
		app.settings.set_value("network", "player_key", key)
		app.save_settings()
	app.lobby.local_key = key
	_listen()
	var err: Error = app.net.join(ip, port)
	if err != OK:
		error_label.text = "Could not join: %s." % error_string(err)
		if join_button != null:
			join_button.disabled = false
		_stop_wait()
		return
	_waiting = true
	_deadline_msec = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	join_button.disabled = true
	error_label.text = "Connecting…"


func _listen() -> void:
	if not app.net.connected.is_connected(_on_connected):
		app.net.connected.connect(_on_connected)
	if not app.net.connect_failed.is_connected(_on_failed):
		app.net.connect_failed.connect(_on_failed)
	if not app.lobby.kicked.is_connected(_on_kicked):
		app.lobby.kicked.connect(_on_kicked)


func _stop_wait() -> void:
	_waiting = false
	if app == null:
		return
	if app.net != null and app.net.connected.is_connected(_on_connected):
		app.net.connected.disconnect(_on_connected)
	if app.net != null and app.net.connect_failed.is_connected(_on_failed):
		app.net.connect_failed.disconnect(_on_failed)
	if app.lobby != null and app.lobby.kicked.is_connected(_on_kicked):
		app.lobby.kicked.disconnect(_on_kicked)


func _on_connected() -> void:
	_stop_wait()
	if _closed or app == null:
		return
	app.session.hosting = false
	app.session.host_ip = _ip
	app.session.host_port = _port
	app.push(&"net_lobby")


func _on_failed() -> void:
	_fail(REFUSED_MESSAGE)


func _on_kicked(reason: String) -> void:
	var message: String = reason if reason.begins_with("Could not join") else "Could not join: %s" % reason
	_fail(message)


func _fail(message: String) -> void:
	if _closed:
		return
	_closed = true
	_stop_wait()
	if app == null:
		return
	app.net_notice = message
	app.close_net()
	if is_inside_tree() and app.top() == self:
		app.pop()
