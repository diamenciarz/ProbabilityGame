extends MenuScreen
## Join by IP: IP and port fields, Join, the last 5 addresses used, and why a
## join failed. Calls NetStub.join until networking exists.

var ip_field: LineEdit
var port_field: SpinBox
var error_label: Label
var _recent: VBoxContainer


func build() -> void:
	var c: VBoxContainer = layout("Join by IP")
	c.add_child(UiKit.dim("STUB: networking is not built yet, so every join fails with that reason."))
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
	var join: Button = UiKit.button("Join", attempt_join)
	join.name = "Join"
	row.add_child(join)
	c.add_child(row)
	error_label = UiKit.label("")
	error_label.name = "Error"
	c.add_child(error_label)
	c.add_child(UiKit.header("Recent"))
	_recent = UiKit.vbox(6)
	c.add_child(_recent)
	_fill_recent()


func _fill_recent() -> void:
	UiKit.clear(_recent)
	var list: PackedStringArray = app.settings.recent_addresses()
	if list.is_empty():
		_recent.add_child(UiKit.dim("No addresses yet."))
	for a: String in list:
		_recent.add_child(UiKit.button(a, _use.bind(a)))


func _use(address: String) -> void:
	var p: PackedStringArray = address.rsplit(":", true, 1)
	ip_field.text = p[0]
	if p.size() == 2:
		port_field.value = p[1].to_int()


func attempt_join() -> void:
	var ip: String = ip_field.text.strip_edges()
	var port: int = int(port_field.value)
	var result: Dictionary = NetStub.join(ip, port)
	if ip != "":
		app.settings.remember_address("%s:%d" % [ip, port])
		app.save_settings()
		_fill_recent()
	if bool(result.get("ok", false)):
		app.session.hosting = false
		app.session.start_lobby(app.settings.get_string("network", "player_name"))
		app.push(&"lobby")
	else:
		error_label.text = "Could not join: %s" % result.get("reason", "unknown error")
