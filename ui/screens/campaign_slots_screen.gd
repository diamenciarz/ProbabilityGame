extends MenuScreen
## Campaign: pick one of 3 save slots (menus.md, Play). A slot is a small
## ConfigFile in user:// holding the night reached.

const SLOTS: int = 3


static func slot_path(slot: int) -> String:
	return "user://campaign_slot_%d.cfg" % (slot + 1)


static func slot_night(slot: int) -> int:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(slot_path(slot)) != OK:
		return 0
	return int(cfg.get_value("campaign", "night", 1))


## Carried HP for the night, beside the night number. Empty means full HP.
static func store_hero_hp(slot: int, text: String) -> void:
	if slot < 0:
		return
	var cfg: ConfigFile = ConfigFile.new()
	var path: String = slot_path(slot)
	cfg.load(path)
	cfg.set_value("campaign", "hero_hp", text)
	cfg.save(path)


static func stored_hero_hp(slot: int) -> String:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(slot_path(slot)) != OK:
		return ""
	return str(cfg.get_value("campaign", "hero_hp", ""))


func build() -> void:
	var c: VBoxContainer = layout("Campaign: choose a save slot")
	for i: int in SLOTS:
		var night: int = slot_night(i)
		var text: String = "Slot %d: %s" % [i + 1, "Night %d" % night if night > 0 else "New campaign"]
		var b: Button = UiKit.button(text, _pick.bind(i))
		b.name = "Slot%d" % (i + 1)
		c.add_child(b)


func _pick(slot: int) -> void:
	if slot_night(slot) == 0:
		var cfg: ConfigFile = ConfigFile.new()
		cfg.set_value("campaign", "night", 1)
		cfg.save(slot_path(slot))
	app.session.campaign_slot = slot
	app.push(&"city_map", {"slot": slot})
