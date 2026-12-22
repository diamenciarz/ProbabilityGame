extends MenuScreen
## Network lobby. The host's LobbyRoom is the roster every peer shows.
## Each row is a name, a class and ready. Start is enabled only for the
## host, and only when every player is ready. Start begins the game for the
## whole roster: a campaign lobby plays the Night from its story intro, any
## other lobby one shared fight. Every client follows the host's screens
## (NetFlow) and plays its own hero in the host's fight.
## Art comes from AssetLookup. Each accessor may return null, and the plain
## rows, background and panel are used then.

var start_button: Button
var class_pick: OptionButton
var ready_toggle: CheckButton
## Skip lessons (menus.md, Lobby): the host's toggle, shown on every peer for a
## campaign Night 1 when every player's profile has cleared Night 1.
var skip_toggle: CheckButton
var _players: VBoxContainer
var _classes: Array[ClassData] = []
var _class_ids: Array[StringName] = []
## The road line under the player list (onboarding.md 3.2).
var road_line: Label
## Join, leave and held-connection status under the player list.
var status_label: Label
var _syncing: bool = false
var _sent_default: bool = false
var _left: bool = false
var _roster_size: int = 0
var _sfx: AudioStreamPlayer
## Sound files this screen played, for tests.
var sounds_played: PackedStringArray = PackedStringArray()
## True when the plaque art built the rows on the last refresh.
var art_rows: bool = false

const SLOT_SCALE: float = 0.5
## Halved lobby panel, built once. `get_image()` on the imported texture can
## return an empty image later in a long headless run.
static var _panel_half: ImageTexture


func build() -> void:
	var c: VBoxContainer = layout("Lobby")
	if app.net.role == NetSession.Role.HOST and app.session.host_ip != "":
		c.add_child(UiKit.dim("Share %s:%d" % [app.session.host_ip, app.session.host_port]))
	elif app.net.role == NetSession.Role.CLIENT:
		c.add_child(UiKit.dim("Joined %s:%d" % [app.session.host_ip, app.session.host_port]))
	c.add_child(UiKit.header("Players"))
	_players = UiKit.vbox(6)
	_players.name = "Players"
	_add_players_panel(c)
	_add_background()
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "Sfx"
	add_child(_sfx)
	_classes = FightRunner.class_registry()
	var names: PackedStringArray = PackedStringArray()
	for class_data: ClassData in _classes:
		_class_ids.append(class_data.id)
		names.append(class_data.display_name)
	class_pick = UiKit.option_row(c, "Class", names, 0, _on_class)
	class_pick.name = "ClassPick"
	ready_toggle = UiKit.check_row(c, "Ready", false, _on_ready)
	ready_toggle.name = "Ready"
	skip_toggle = UiKit.check_row(c, "Skip lessons (standard tides, no lesson hints)", false, func(on: bool) -> void:
		if not _syncing:
			app.lobby.set_skip_lessons(on))
	skip_toggle.name = "SkipLessons"
	start_button = UiKit.button("Start", _start_fight)
	start_button.name = "Start"
	footer.add_child(start_button)
	if app.session.mode == MenuSession.Mode.ENDLESS:
		var fathom_row: HBoxContainer = UiKit.hbox()
		fathom_row.add_child(UiKit.label("Fathom"))
		var spin := SpinBox.new()
		spin.name = "Fathom"
		spin.min_value = 0
		spin.max_value = app.rules.fathom_max
		spin.value = app.session.fathom
		spin.editable = app.net.role == NetSession.Role.HOST
		spin.value_changed.connect(func(v: float) -> void: app.session.fathom = int(v))
		fathom_row.add_child(spin)
		c.add_child(fathom_row)
		c.add_child(UiKit.dim("Fathom is the party's choice. The Long Night uses no Omens."))
	if app.lobby.campaign != null:
		var bags: Button = UiKit.button("Bag pool", func() -> void: app.push(&"bag_pool", {"next": "view"}))
		bags.name = "BagPool"
		footer.add_child(bags)
	if not app.lobby.roster_changed.is_connected(_refresh):
		app.lobby.roster_changed.connect(_refresh)
	if not app.lobby.kicked.is_connected(_on_kicked):
		app.lobby.kicked.connect(_on_kicked)
	if not app.lobby.campaign_changed.is_connected(_refresh):
		app.lobby.campaign_changed.connect(_refresh)
	if not app.lobby.join_held.is_connected(_on_held):
		app.lobby.join_held.connect(_on_held)
	_refresh()


func on_shown() -> void:
	_refresh()
	if ready_toggle.disabled:
		focus_first()
	else:
		ready_toggle.grab_focus()


func has_unsaved_choice() -> bool:
	return true


func _exit_tree() -> void:
	if app != null and is_instance_valid(app) and app.lobby != null and is_instance_valid(app.lobby):
		if app.lobby.roster_changed.is_connected(_refresh):
			app.lobby.roster_changed.disconnect(_refresh)
		if app.lobby.kicked.is_connected(_on_kicked):
			app.lobby.kicked.disconnect(_on_kicked)
		if app.lobby.campaign_changed.is_connected(_refresh):
			app.lobby.campaign_changed.disconnect(_refresh)
		if app.lobby.join_held.is_connected(_on_held):
			app.lobby.join_held.disconnect(_on_held)
	# The host screen still holds the server. A client leaving this screen drops it.
	if app != null and is_instance_valid(app) and app.net != null and is_instance_valid(app.net) and app.net.role == NetSession.Role.CLIENT:
		app.close_net()


func _refresh() -> void:
	if _syncing or not is_inside_tree() or _players == null:
		return
	_syncing = true
	UiKit.clear(_players)
	var mine: LobbyState.Player = app.lobby.local_player()
	art_rows = false
	var rows: Array[LobbyState.Player] = app.lobby.state.players
	for i: int in rows.size():
		var line: Control = _art_row(i + 1, rows[i])
		if line == null:
			line = UiKit.label(_row_text(rows[i]))
		else:
			art_rows = true
		_players.add_child(line)
	if art_rows:
		for i: int in range(rows.size(), LobbyState.MAX_PLAYERS):
			var empty: Control = _art_row(i + 1, null)
			if empty != null:
				_players.add_child(empty)
	var picked: int = 0
	if mine != null:
		for i: int in _class_ids.size():
			if _class_ids[i] == mine.class_id:
				picked = i
				break
	if class_pick.selected != picked:
		class_pick.selected = picked
	var ready: bool = false
	var need_default: bool = false
	if mine != null:
		ready = mine.ready
		if mine.class_id == &"" and not _class_ids.is_empty() and not _sent_default:
			need_default = true
	ready_toggle.set_pressed_no_signal(ready)
	class_pick.disabled = mine == null
	ready_toggle.disabled = mine == null
	var hosting: bool = app.net.role == NetSession.Role.HOST
	_refresh_skip(hosting)
	_refresh_road(mine)
	_refresh_status(rows.size(), mine)
	start_button.disabled = not (hosting and app.lobby.state.can_start())
	if start_button.disabled:
		start_button.tooltip_text = "Everyone must be ready" if hosting else "The host starts the fight"
	else:
		start_button.tooltip_text = ""
	_syncing = false
	if need_default:
		_sent_default = true
		app.lobby.set_local_class(_class_ids[0])


## The road line (onboarding.md 3.2): this player's road plan goes to the
## host, and once every hero is confirmed a line under the list says who walks
## what and where the party meets.
func _refresh_road(mine: LobbyState.Player) -> void:
	if mine != null and mine.class_id != &"" and app.session.mode == MenuSession.Mode.CAMPAIGN:
		var plan: String = RoadBook.load_default().plan_kind(app.unlocks, mine.class_id)
		if plan != mine.road_plan:
			app.lobby.set_local_road_plan(plan)
	var confirmed: bool = not app.lobby.state.players.is_empty()
	var parts: PackedStringArray = PackedStringArray()
	for row: LobbyState.Player in app.lobby.state.players:
		confirmed = confirmed and row.class_id != &"" and row.ready and row.road_plan != ""
		parts.append("%s: %s" % [row.display_name, LobbyState.road_plan_text(row.road_plan)])
	if road_line == null:
		return
	var night: int = clampi(app.session.night, 1, RoadData.MEETING_NAMES.size())
	road_line.visible = confirmed and app.session.mode == MenuSession.Mode.CAMPAIGN
	road_line.text = (RoadData.LOBBY_LINE % RoadData.MEETING_NAMES[night - 1]) + "\n" + " · ".join(parts)


## Shown for a campaign Night 1 once every player has cleared Night 1; only
## the host can change it, and everyone sees its state.
func _refresh_skip(hosting: bool) -> void:
	var save: CampaignSave = app.lobby.campaign
	var night_one: bool = save != null and app.session.mode == MenuSession.Mode.CAMPAIGN and app.session.night == 1
	skip_toggle.visible = night_one and CampaignRun.skip_lessons_available(1, app.lobby.state.cleared_night1_flags())
	skip_toggle.disabled = not hosting
	skip_toggle.set_pressed_no_signal(skip_toggle.visible and save.skip_lessons)


func _row_text(row: LobbyState.Player) -> String:
	var text: String = "%s · %s · %s" % [row.display_name, _class_label(row.class_id), "Ready" if row.ready else "Not ready"]
	if row.peer_id == 1 and AssetLookup.host_mark() == null:
		text += " · Host"
	return text


## One plaque: portrait under the frame, then name, lamp and host mark on it.
## Null when the plaque art is missing. `row` null is an empty slot.
func _art_row(slot: int, row: LobbyState.Player) -> Control:
	var frame: Texture2D = AssetLookup.lobby_slot_frame(slot if row != null else 0)
	if frame == null:
		return null
	var box: Control = Control.new()
	box.custom_minimum_size = AssetLookup.LOBBY_SLOT_SIZE * SLOT_SCALE
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if row != null:
		_add_texture(box, AssetLookup.class_portrait(row.class_id), &"portrait")
	_add_texture(box, frame, &"")
	var name_label: Label = Label.new()
	name_label.name = "SlotName"
	name_label.text = "Waiting for a player…" if row == null else _row_text(row)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	var name_rect: Rect2 = _scaled(&"name")
	name_label.position = name_rect.position
	name_label.size = name_rect.size
	box.add_child(name_label)
	if row != null:
		_add_texture(box, AssetLookup.ready_lamp(row.ready), &"lamp")
		if row.peer_id == 1:
			_add_texture(box, AssetLookup.host_mark(), &"host")
	return box


func _scaled(part: StringName) -> Rect2:
	var r: Rect2 = AssetLookup.LOBBY_SLOT_RECTS[part]
	return Rect2(r.position * SLOT_SCALE, r.size * SLOT_SCALE)


## Adds `tex` at a plaque rectangle (the whole plaque when `part` is empty).
## A null texture adds nothing.
func _add_texture(box: Control, tex: Texture2D, part: StringName) -> void:
	if tex == null:
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, box.custom_minimum_size) if part == &"" else _scaled(part)
	var view: TextureRect = TextureRect.new()
	view.texture = tex
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = rect.position
	view.size = rect.size
	box.add_child(view)


## The players list sits in the brass panel when its art exists.
func _add_players_panel(c: VBoxContainer) -> void:
	road_line = UiKit.dim("")
	road_line.name = "RoadLine"
	road_line.visible = false
	road_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label = UiKit.dim("")
	status_label.name = "LobbyStatus"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_players_list(c)
	c.add_child(road_line)
	c.add_child(status_label)


func _add_players_list(c: VBoxContainer) -> void:
	var tex: Texture2D = AssetLookup.lobby_panel()
	if tex == null:
		c.add_child(_players)
		return
	# The panel is 2x art: halve it so its 64 px margins draw at 32 px.
	var half: Texture2D = _halved_panel(tex)
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = half
	var margin: float = AssetLookup.LOBBY_PANEL_MARGIN * SLOT_SCALE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, margin)
		style.set_content_margin(side, margin)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "PlayersPanel"
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(_players)
	c.add_child(panel)


## Half-size copy of the lobby panel, or the original texture when the image
## cannot be read.
static func _halved_panel(tex: Texture2D) -> Texture2D:
	if _panel_half != null:
		return _panel_half
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 2 or img.get_height() < 2:
		return tex
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	_panel_half = ImageTexture.create_from_image(img)
	return _panel_half


func _add_background() -> void:
	var tex: Texture2D = AssetLookup.lobby_background()
	if tex == null:
		return
	var view: TextureRect = TextureRect.new()
	view.name = "LobbyBackground"
	view.texture = tex
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	# Above the plain panel layout() adds first, below the columns.
	move_child(view, 1)


func _play(file: String) -> void:
	sounds_played.append(file)
	var stream: AudioStream = AssetLookup.sfx(file)
	if stream == null or _sfx == null:
		return
	_sfx.stream = stream
	_sfx.play()


func _class_label(class_id: StringName) -> String:
	if class_id == &"":
		return "choosing class"
	for class_data: ClassData in _classes:
		if class_data.id == class_id:
			return class_data.display_name
	return String(class_id)


func _on_class(index: int) -> void:
	if _syncing or index < 0 or index >= _class_ids.size():
		return
	app.lobby.set_local_class(_class_ids[index])


func _on_ready(on: bool) -> void:
	if _syncing:
		return
	if on:
		_play(AssetLookup.LOBBY_READY)
	app.lobby.set_local_ready(on)


func _on_held(reason: String) -> void:
	if status_label != null:
		status_label.text = reason


func _refresh_status(count: int, mine: LobbyState.Player) -> void:
	if status_label == null:
		return
	if mine == null and app.net.role == NetSession.Role.CLIENT:
		if status_label.text == "":
			status_label.text = "Joining the lobby…"
		_roster_size = count
		return
	if _roster_size > 0 and count < _roster_size:
		status_label.text = "A player left the lobby."
	elif _roster_size > 0 and count > _roster_size:
		status_label.text = "A player joined the lobby."
	elif mine != null and status_label.text == "Joining the lobby…":
		status_label.text = ""
	_roster_size = count


func _on_kicked(reason: String) -> void:
	if _left or app == null:
		return
	_left = true
	app.net_notice = reason if reason.begins_with("Could not join") else "Could not join: %s" % reason
	app.close_net()
	app.return_to(&"play")


## Host: starts the game for the whole roster. Peer i in the roster owns hero
## i in every fight. A campaign lobby whose Night has content plays it like solo
## (story intro, map, fights, approach, boss, outro, summary); otherwise one
## shared fight. The fight screen sends each fight's setup.
func _start_fight() -> void:
	if app.net.role != NetSession.Role.HOST or not app.lobby.state.can_start():
		return
	_play(AssetLookup.LOBBY_START)
	var s: MenuSession = app.session
	var mine: LobbyState.Player = app.lobby.local_player()
	var class_data: ClassData = _class_data(mine.class_id if mine != null else &"")
	var save: CampaignSave = app.lobby.campaign
	if save != null:
		class_data = save.kit_for(class_data)
	s.start_lobby(app.settings.get_string("network", "player_name"))
	s.players.clear()
	for row: LobbyState.Player in app.lobby.state.players:
		s.players.append({"name": row.display_name, "class_id": row.class_id, "ready": row.ready, "ping": 0, "local": row.peer_id == 1})
	s.hosting = true
	s.chosen_class = class_data
	s.run_deck = RunDeck.from_class(class_data, app.rules)
	s.fight_seed = save.fight_seed() if save != null and save.rng_seed != 0 else randi()
	var entry: NightList.Entry = save.nights.entry(s.night) if save != null else null
	app.net_flow.begin()
	if s.mode == MenuSession.Mode.ENDLESS:
		s.quick_fight = false
		s.campaign = null
		s.long_night = null
		app.push(&"bag_pool", {"next": "long_night"})
		return
	if entry != null and entry.has_content() and s.mode == MenuSession.Mode.CAMPAIGN:
		s.quick_fight = false
		s.campaign = CampaignRun.start(NightContent.load_night(entry.resource_path), s.rng)
		if save.night_number() == s.night and save.fights_cleared > 0:
			s.campaign.resume_at(save.node_index, save.fights_cleared)
		s.campaign.party_size = maxi(s.players.size(), 1)
		s.campaign.skip_lessons = s.night == 1 and save.skip_lessons
		if s.campaign.phase == CampaignRun.Phase.INTRO:
			app.push(&"story_intro", {"sequence": "intro"})
		else:
			app.push(&"tallow_map")
		return
	s.quick_fight = true
	s.campaign = null
	app.push(&"fight", {"class_data": class_data, "seed": s.fight_seed})


func _class_data(class_id: StringName) -> ClassData:
	for class_data: ClassData in _classes:
		if class_data.id == class_id:
			return class_data
	if not _classes.is_empty():
		return _classes[0]
	return load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
