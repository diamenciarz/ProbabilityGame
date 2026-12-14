extends MenuScreen
## Night select (menus.md, Play; art guide section 29): the campaign's Nights
## with their state from the save. A cleared Night can be replayed; Night N
## opens when Night N-1 is cleared. The side panel names the selected Night,
## lists its fights in story order and says what a clear awards.

const ROMAN: PackedStringArray = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

var selected: int = 1
var _save: CampaignSave
var _detail: VBoxContainer
var _play: Button


func build() -> void:
	_save = app.session.save
	if _save == null:
		_save = CampaignSave.load_or_new(CampaignSave.slot_path(maxi(app.session.campaign_slot, 0)))
		app.session.save = _save
		app.refresh_codex_campaigns()
	var c: VBoxContainer = layout("Lockhaven: choose a Night")
	c.add_child(UiKit.dim("Campaign, save slot %d · %d of %d Nights unlocked" % [app.session.campaign_slot + 1, _save.unlocked_count(), _save.nights.count()]))
	var cols: HBoxContainer = UiKit.hbox(40)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(cols)
	var list: VBoxContainer = UiKit.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(UiKit.scroll(list))
	for e: NightList.Entry in _save.nights.nights:
		var b: Button = UiKit.button(_night_text(e), _select.bind(e.number))
		b.name = "Night%d" % e.number
		b.disabled = not _save.is_unlocked(e.number)
		if b.disabled:
			b.tooltip_text = "Clear Night %d to unlock" % (e.number - 1)
		list.add_child(b)
	_detail = UiKit.vbox(8)
	_detail.name = "Detail"
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(UiKit.scroll(_detail))
	var slots: Button = UiKit.button("Save slots", func() -> void: app.back())
	slots.name = "SaveSlots"
	footer.add_child(slots)
	var pool: Button = UiKit.button("Bag pool", func() -> void: app.push(&"bag_pool", {"next": "view"}))
	pool.name = "BagPool"
	footer.add_child(pool)
	var host: Button = UiKit.button("Host this Night", _host)
	host.name = "HostNight"
	footer.add_child(host)
	_play = UiKit.button("Play Night", _start)
	_play.name = "PlayNight"
	footer.add_child(_play)
	_select(_first_open())


func on_shown() -> void:
	focus_first()


func _first_open() -> int:
	var pick: int = 1
	for e: NightList.Entry in _save.nights.nights:
		if _save.is_unlocked(e.number):
			pick = e.number
			if not _save.is_cleared(e.number):
				break
	return pick


## "Night I · The Tallow Reach · Cleared, replay" and its siblings.
func _night_text(e: NightList.Entry) -> String:
	var state: String = "Locked · Clear Night %d to unlock" % (e.number - 1)
	if _save.is_cleared(e.number):
		state = "Cleared, replay"
	elif _save.is_unlocked(e.number):
		state = "Unlocked, not yet played"
	return "Night %s · %s\n%s" % [_roman(e.number), e.display_name, state]


func _roman(n: int) -> String:
	return ROMAN[n] if n >= 0 and n < ROMAN.size() else str(n)


func _select(night: int) -> void:
	selected = night
	var e: NightList.Entry = _save.nights.entry(night)
	UiKit.clear(_detail)
	if e == null:
		_play.disabled = true
		return
	var open: bool = _save.is_unlocked(night)
	_detail.add_child(UiKit.header("Night %s · %s" % [_roman(night), e.display_name]))
	if open:
		var times: int = _save.times_cleared(night)
		if times > 0:
			_detail.add_child(UiKit.dim("Cleared %s · best at Fathom %d" % ["once" if times == 1 else "%d times" % times, int(_save.best_fathom.get(night, 0))]))
		else:
			_detail.add_child(UiKit.dim("Unlocked, not yet played"))
		if e.boss != "":
			_detail.add_child(UiKit.dim("Boss: " + e.boss))
	else:
		_detail.add_child(UiKit.dim("Clear Night %d to unlock" % (night - 1)))
	if e.has_content():
		_detail.add_child(UiKit.header("Fights, in story order"))
		var content_data: NightContent = NightContent.load_night(e.resource_path)
		if content_data.night != null and content_data.night.map != null:
			for node: MapNodeData in content_data.night.map.nodes:
				var kind: String = "Boss: " if node.kind == MapNodeData.Kind.BOSS else ""
				var line: String = kind + node.display_name
				if node.building != "":
					line += " · Defend " + node.building
				_detail.add_child(UiKit.label(line))
	_detail.add_child(UiKit.para("On clear: one bag per hero into the pool. A replay never loses progress. Fathom raises the bag odds only."))
	_play.text = "Play Night %s" % _roman(night)
	_play.disabled = not open


func _host() -> void:
	if not _save.is_unlocked(selected):
		return
	app.session.night = selected
	app.session.mode = MenuSession.Mode.CAMPAIGN
	app.push(&"host")


func _start() -> void:
	var night: int = selected
	if not _save.is_unlocked(night):
		return
	var s: MenuSession = app.session
	s.night = night
	s.mode = MenuSession.Mode.CAMPAIGN
	var e: NightList.Entry = _save.nights.entry(night)
	# A Night with content is the host's CampaignRun. Lobby and class select come
	# first; the intro plays after the class is locked.
	if e != null and e.has_content() and s.hosting:
		s.campaign = CampaignRun.start(NightContent.load_night(e.resource_path), s.rng)
		if _save.night_number() == night and _save.fights_cleared > 0:
			s.campaign.resume_at(_save.node_index, _save.fights_cleared)
		s.start_lobby(app.settings.get_string("network", "player_name"))
		s.campaign.party_size = maxi(s.players.size(), 1)
		app.push(&"lobby")
		return
	app.push(&"story_intro", {"night": night})
