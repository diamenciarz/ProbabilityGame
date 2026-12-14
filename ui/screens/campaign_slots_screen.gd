extends MenuScreen
## Campaign: pick one of 3 save slots (menus.md, Play). A slot is a
## `CampaignSave` in user://: the cleared Nights, the bag pool and the
## loadouts. A missing or unreadable slot starts a new campaign.

const SLOTS: int = CampaignSave.SLOTS


static func slot_path(slot: int) -> String:
	return CampaignSave.slot_path(slot)


## "Night N of M unlocked" text for a slot, or "New campaign".
static func slot_text(slot: int, save: CampaignSave) -> String:
	if save.status != CampaignSave.Status.LOADED:
		return "Slot %d: New campaign" % (slot + 1)
	return "Slot %d: %d of %d Nights unlocked · %d bags in the pool" % [slot + 1, save.unlocked_count(), save.nights.count(), save.pool_size()]


func build() -> void:
	var c: VBoxContainer = layout("Campaign: choose a save slot")
	var catalog: BagCatalog = BagCatalog.scan()
	var nights: NightList = NightList.load_default()
	for i: int in SLOTS:
		var save: CampaignSave = CampaignSave.load_or_new(slot_path(i), catalog, nights)
		var b: Button = UiKit.button(slot_text(i, save), _pick.bind(i, save))
		b.name = "Slot%d" % (i + 1)
		c.add_child(b)
		if save.status == CampaignSave.Status.RECOVERED:
			c.add_child(UiKit.dim("Slot %d could not be read and starts a new campaign." % (i + 1)))


func _pick(slot: int, save: CampaignSave) -> void:
	app.session.campaign_slot = slot
	app.session.save = save
	app.refresh_codex_campaigns()
	if save.rng_seed == 0:
		save.rng_seed = (randi() & 0x7fffffff) | 1
	app.lobby.save_path = slot_path(slot)
	save.save_to(slot_path(slot))
	app.push(&"night_select", {"slot": slot})
