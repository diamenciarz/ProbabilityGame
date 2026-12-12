extends MenuScreen
## Host: choose Campaign or Endless, then open a lobby. Shows this machine's
## IP and port to share. Uses NetStub until networking exists.

var _address: Label


func build() -> void:
	var c: VBoxContainer = layout("Host a game")
	var result: Dictionary = NetStub.host(app.settings.get_int("network", "default_port"))
	_address = UiKit.header("Share this address: %s:%d" % [result["ip"], result["port"]])
	_address.name = "Address"
	c.add_child(_address)
	c.add_child(UiKit.dim("STUB: %s" % result["note"]))
	app.session.host_ip = result["ip"]
	app.session.host_port = result["port"]
	var campaign: Button = UiKit.button("Host Campaign", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.CAMPAIGN
		app.push(&"campaign_slots"))
	campaign.name = "HostCampaign"
	c.add_child(campaign)
	var endless: Button = UiKit.button("Host Endless", func() -> void:
		app.session.hosting = true
		app.session.mode = MenuSession.Mode.ENDLESS
		app.push(&"endless"))
	endless.name = "HostEndless"
	c.add_child(endless)
