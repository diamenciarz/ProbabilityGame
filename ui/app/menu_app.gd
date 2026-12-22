class_name MenuApp
extends Control
## Root of the game (scenes/main.tscn). Owns the settings, the local
## UnlockState, the Codex index and a stack of MenuScreens. Every screen in
## docs/ui/menus.md is pushed from here; Back pops.
##
## Swap points for art (docs/architecture.md, UI):
## - THEME_PATH: the one Theme that styles every screen. Used when the file
##   exists, otherwise Godot's default theme.
## - TITLE_SCENE_PATH: the art-dressed title scene. TitleScreen instances it
##   and wires its buttons by unique name; without it a plain placeholder.

const THEME_PATH: String = "res://assets/ui/theme/bell_and_brine_theme.tres"
const TITLE_SCENE_PATH: String = "res://scenes/ui/title_screen.tscn"
const RULES_PATH: String = "res://data/rules/core_rules.tres"
const GAME_TITLE: String = "Bell & Brine"
## Shown on Play when the host of a network game goes away.
const HOST_LEFT: String = "The host left the game."

## Screen id -> script. Loaded on demand.
const SCREENS: Dictionary = {
	&"title": "res://ui/screens/title_screen.gd",
	&"play": "res://ui/screens/play_screen.gd",
	&"campaign_slots": "res://ui/screens/campaign_slots_screen.gd",
	&"night_select": "res://ui/screens/night_select_screen.gd",
	&"bag_pool": "res://ui/screens/bag_pool_screen.gd",
	&"tallow_map": "res://ui/screens/tallow_map_screen.gd",
	&"story_intro": "res://ui/screens/story_intro_screen.gd",
	&"dusk_vignette": "res://ui/screens/dusk_vignette_screen.gd",
	&"endless": "res://ui/screens/endless_screen.gd",
	&"wave_preview": "res://ui/screens/wave_preview_screen.gd",
	&"rest": "res://ui/screens/rest_screen.gd",
	&"host": "res://ui/screens/host_screen.gd",
	&"join": "res://ui/screens/join_screen.gd",
	&"net_lobby": "res://ui/screens/net_lobby_screen.gd",
	&"lobby": "res://ui/screens/lobby_screen.gd",
	&"class_select": "res://ui/screens/class_select_screen.gd",
	&"deck_view": "res://ui/screens/deck_view_screen.gd",
	&"fight": "res://ui/screens/fight_screen.gd",
	&"fight_result": "res://ui/screens/fight_result_screen.gd",
	&"night_summary": "res://ui/screens/night_summary_screen.gd",
	&"pause_menu": "res://ui/screens/pause_menu_screen.gd",
	&"settings": "res://ui/screens/settings_screen.gd",
	&"credits": "res://ui/screens/credits_screen.gd",
	&"road": "res://ui/screens/road_screen.gd",
	&"roads": "res://ui/screens/roads_screen.gd",
	&"codex": "res://ui/screens/codex_screen.gd",
}

## Where settings and unlocks are saved. Tests point these elsewhere before
## adding the app to the tree.
var settings_path: String = GameSettings.DEFAULT_PATH
var unlocks_path: String = UnlockState.DEFAULT_PATH
## Folder of the campaign slots the title menu's Codex reads. Empty reads none.
var campaign_slots_root: String = "user://"
## False in tests: skip the title screen on _ready.
var auto_start: bool = true

var settings: GameSettings = GameSettings.new()
var unlocks: UnlockState
var codex: CodexIndex
var rules: RulesData
var session: MenuSession = MenuSession.new()
## ENet session. Solo play leaves this offline.
var net: NetSession
## Host-owned lobby roster, synced over `net`.
var lobby: LobbyRoom
## Keeps clients on the host's screen during a network game.
var net_flow: NetFlow
## Play shows this after a failed host or join, then clears it.
var net_notice: String = ""
## Checks for and installs new Windows builds (docs/versioning.md).
var updates: UpdateFlow
## Menu and combat music on the Music bus; follows the top screen.
var music: MusicController
## True when the last input came from a controller (button prompts follow it).
var using_pad: bool = false

var _stack: Array[MenuScreen] = []
var _layer: Control
var _prompts: Label
var _confirm: ConfirmationDialog
var _confirm_action: Callable = Callable()
var _cancel_action: Callable = Callable()
var _asking: bool = false
var _base_theme: Theme


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(GAME_TITLE)
	UiInput.setup()
	settings.load_from(settings_path)
	settings.apply(get_tree())
	unlocks = UnlockState.load_or_new(unlocks_path)
	codex = CodexIndex.build(unlocks)
	_backfill_cleared()
	refresh_codex_campaigns()
	for w: String in codex.warnings:
		print_verbose(w)
	rules = codex.rules if codex.rules != null else load(RULES_PATH) as RulesData
	if ResourceLoader.exists(THEME_PATH):
		_base_theme = load(THEME_PATH) as Theme
	apply_text_size()
	_layer = Control.new()
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_layer)
	_prompts = UiKit.dim("")
	_prompts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompts.offset_top = -36
	_prompts.offset_left = 24
	_prompts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompts)
	_confirm = ConfirmationDialog.new()
	_confirm.confirmed.connect(func() -> void:
		_asking = false
		if _confirm_action.is_valid():
			_confirm_action.call())
	_confirm.canceled.connect(func() -> void:
		_asking = false
		if _cancel_action.is_valid():
			_cancel_action.call())
	add_child(_confirm)
	updates = UpdateFlow.new(self)
	add_child(updates)
	music = MusicController.new()
	music.name = "MusicController"
	add_child(music)
	net = NetSession.new()
	net.name = "NetSession"
	lobby = LobbyRoom.new()
	lobby.name = "LobbyRoom"
	lobby.net = net
	add_child(net)
	add_child(lobby)
	net_flow = NetFlow.new()
	net_flow.name = "NetFlow"
	net_flow.app = self
	add_child(net_flow)
	# The party on the road (onboarding.md 3.2 and 4): strip and watch panel
	# over every screen while anyone walks.
	var strip: PartyStrip = PartyStrip.new()
	strip.setup(self)
	add_child(strip)
	var watch: WatchPanel = WatchPanel.new()
	watch.setup(self)
	add_child(watch)
	net.host_lost.connect(_on_host_lost)
	lobby.peer_admitted.connect(net_flow.send_current)
	lobby.campaign_changed.connect(refresh_codex_campaigns)
	_update_prompts()
	if auto_start and not FightLauncher.start_from_cmdline(self):
		push(&"title")
		updates.on_launch()


## Theme with the player's text size applied. Without the art Theme, a blank
## Theme so Godot's defaults apply.
func apply_text_size() -> void:
	var t: Theme = _base_theme.duplicate() as Theme if _base_theme != null else Theme.new()
	var base: int = t.default_font_size if t.has_default_font_size() else ThemeDB.fallback_font_size
	t.default_font_size = roundi(base * settings.get_int("accessibility", "text_size") / 100.0)
	theme = t


# --- Screen stack -------------------------------------------------------------

func push(screen_id: StringName, screen_args: Dictionary = {}) -> MenuScreen:
	var path: String = SCREENS.get(screen_id, "")
	assert(path != "", "unknown screen %s" % screen_id)
	var script: GDScript = load(path) as GDScript
	var screen: MenuScreen = script.new()
	screen.name = String(screen_id)
	screen.app = self
	screen.args = screen_args
	if not _stack.is_empty() and not screen.is_overlay:
		_stack.back().visible = false
	_stack.append(screen)
	_layer.add_child(screen)
	screen.build()
	if not screen.is_overlay:
		for s: MenuScreen in _stack:
			s.visible = s == screen
	screen.on_shown()
	_update_prompts()
	_follow_music()
	net_flow.screen_changed()
	return screen


func top() -> MenuScreen:
	return _stack.back() if not _stack.is_empty() else null


## The trail of screen titles that leads to `screen`, from the title screen,
## without `screen` itself. Overlays show the screen they cover.
func breadcrumbs(screen: MenuScreen) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for s: MenuScreen in _stack:
		if s == screen:
			break
		var t: String = s.crumb()
		if t != "" and (out.is_empty() or out[-1] != t):
			out.append(t)
	return out


func stack_ids() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for s: MenuScreen in _stack:
		out.append(String(s.name))
	return out


## The top screen that is not an overlay picks the music (the pause menu keeps
## the fight's track).
func _follow_music() -> void:
	if music == null:
		return
	for i: int in range(_stack.size() - 1, -1, -1):
		if not _stack[i].is_overlay:
			music.follow(_stack[i])
			return
	music.follow(null)


## Removes the top screen without asking.
func pop() -> void:
	if _stack.size() <= 1:
		return
	var s: MenuScreen = _stack.pop_back()
	_layer.remove_child(s)
	s.queue_free()
	var t: MenuScreen = top()
	t.visible = true
	# Show screens under overlays again.
	if t.is_overlay and _stack.size() >= 2:
		_stack[_stack.size() - 2].visible = true
	t.on_shown()
	_update_prompts()
	_follow_music()
	net_flow.screen_changed()


## Pops screens until `screen_id` is on top (or only the title is left).
func return_to(screen_id: StringName) -> void:
	while _stack.size() > 1 and top().name != String(screen_id):
		pop()


## Pops everything above the title screen and forgets the session.
func to_title() -> void:
	close_net()
	net_notice = ""
	while _stack.size() > 1:
		pop()
	session = MenuSession.new()
	refresh_codex_campaigns()


## Drops the ENet peer and clears the roster.
func close_net() -> void:
	if net != null and is_instance_valid(net):
		net.leave()
	if lobby != null and is_instance_valid(lobby):
		lobby.reset()
	if net_flow != null and is_instance_valid(net_flow):
		net_flow.reset()


## The host went away (it quit, or the connection dropped): wherever this
## client is, lobby or fight, it goes back to Play with a message.
func _on_host_lost() -> void:
	if net == null or net.role != NetSession.Role.CLIENT:
		return
	close_net()
	session = MenuSession.new()
	net_notice = HOST_LEFT
	var popped: bool = _stack.size() > 1
	while _stack.size() > 1:
		pop()
	# Play shows the notice when it is shown again (pop) or opened (push).
	if top() == null or top().name != "play":
		push(&"play")
	elif not popped:
		top().on_shown()


## Back: the screen may consume it; a pending choice asks to confirm first.
## The open question, for tests and the smoke: "" when none is open.
func pending_question() -> String:
	return _confirm.dialog_text if _asking else ""


## Answers the open question (tests and the smoke).
func answer_question(yes: bool) -> void:
	var act: Callable = _confirm_action if yes else _cancel_action
	_confirm_action = Callable()
	_cancel_action = Callable()
	_asking = false
	_confirm.hide()
	if act.is_valid():
		act.call()


func back() -> void:
	var t: MenuScreen = top()
	if t == null or _confirm.visible:
		return
	if t.handle_back():
		return
	if _stack.size() <= 1:
		return
	if t.has_unsaved_choice():
		ask_confirm("Leave this screen? Your choice here will be lost.", pop)
	else:
		pop()


func ask_confirm(text: String, on_yes: Callable) -> void:
	ask_choice(text, "OK", "Cancel", on_yes, Callable())


## A two-button question: `yes_text` runs `on_yes`, `no_text` (or closing it)
## runs `on_no`.
func ask_choice(text: String, yes_text: String, no_text: String, on_yes: Callable, on_no: Callable) -> void:
	_confirm.dialog_text = text
	_confirm.ok_button_text = yes_text
	_confirm.cancel_button_text = no_text
	_confirm_action = on_yes
	_cancel_action = on_no
	_asking = true
	if is_inside_tree():
		_confirm.popup_centered()


## Opens the Codex, at `key` if given. Inside the Codex it follows the link.
func open_codex(key: String = "") -> void:
	var t: MenuScreen = top()
	if t != null and t.name == "codex":
		t.call(&"open_key", key)
		return
	push(&"codex", {"key": key})


func save_settings() -> void:
	settings.set_value("controls", "bindings", UiInput.current_bindings())
	settings.save(settings_path)


## Points the Codex at the campaign progress that opens classes and Seen
## entries: the lobby's campaign (a client's copy of the host's), else the
## campaign this machine plays, else every saved slot (the title menu's Codex
## shows what any campaign has opened).
func refresh_codex_campaigns() -> void:
	if codex == null:
		return
	var out: Array[CampaignSave] = []
	if lobby != null and lobby.campaign != null:
		out.append(lobby.campaign)
	elif session != null and session.save != null:
		out.append(session.save)
	elif campaign_slots_root != "":
		for i: int in CampaignSave.SLOTS:
			var path: String = campaign_slots_root.path_join("campaign_slot_%d.json" % (i + 1))
			if FileAccess.file_exists(path):
				var save: CampaignSave = CampaignSave.load_or_new(path)
				if save.status == CampaignSave.Status.LOADED:
					out.append(save)
	codex.campaigns = out


## A profile from before `nights_cleared` was kept: the Nights this machine's
## own campaign slots have cleared count as cleared by this profile.
func _backfill_cleared() -> void:
	if campaign_slots_root == "" or not unlocks.nights_cleared.is_empty():
		return
	for i: int in CampaignSave.SLOTS:
		var path: String = campaign_slots_root.path_join("campaign_slot_%d.json" % (i + 1))
		if not FileAccess.file_exists(path):
			continue
		var save: CampaignSave = CampaignSave.load_or_new(path)
		if save.status != CampaignSave.Status.LOADED:
			continue
		for n: int in save.clears:
			if save.is_cleared(n):
				unlocks.mark_cleared(n)


func save_unlocks() -> void:
	unlocks.save_to(unlocks_path)


## Writes the campaign to its slot. Only the machine that owns the campaign
## writes it: a client, a run with no slot and a campaign this machine did not
## open do nothing.
func autosave_campaign() -> void:
	if session == null or session.save == null or session.campaign_slot < 0 or not session.hosting:
		return
	session.save.save_to(CampaignSave.slot_path(session.campaign_slot))


## A campaign fight ended. The host's lobby lets held connections in, the
## campaign stands at the run's node with this session's difficulty, and the slot
## is written.
func record_fight(run: CampaignRun, won: bool) -> void:
	if session == null or session.save == null or not session.hosting:
		return
	if net != null and net.role == NetSession.Role.HOST:
		lobby.end_fight(won)
	if won:
		session.save.set_position(session.night, run.node_index, run.fights_cleared)
	session.save.set_difficulty(session.fathom, session.omens, session.easings)
	autosave_campaign()
	if net != null and net.role == NetSession.Role.HOST:
		lobby.publish_campaign()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		autosave_campaign()


# --- Input --------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	var kbm: bool = event is InputEventKey or event is InputEventMouseButton
	if (pad and not using_pad) or (kbm and using_pad):
		using_pad = pad
		_update_prompts()
	if not event.is_pressed() or event.is_echo():
		return
	var t: MenuScreen = top()
	if t == null:
		return
	# Tab / Shift+Tab are read before the GUI so they switch tabs instead of
	# moving focus.
	if event.is_action_pressed(UiInput.TAB_NEXT) or event.is_action_pressed(UiInput.TAB_PREV):
		var key: InputEventKey = event as InputEventKey
		var dir: int = 1 if event.is_action_pressed(UiInput.TAB_NEXT) else -1
		if key != null:
			dir = -1 if key.shift_pressed else 1
		if t.on_tab(dir):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(UiInput.OPEN_CODEX):
		open_codex(_codex_key_under_focus())
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(UiInput.PAUSE_MENU):
		var t: MenuScreen = top()
		if t != null and t.on_pause_pressed():
			get_viewport().set_input_as_handled()


## Codex key of the hovered or focused Control (or a parent of it).
func _codex_key_under_focus() -> String:
	var vp: Viewport = get_viewport()
	for c: Control in [vp.gui_get_hovered_control(), vp.gui_get_focus_owner()]:
		var n: Node = c
		while n != null and n != self:
			if n.has_meta(UiKit.CODEX_META):
				return str(n.get_meta(UiKit.CODEX_META))
			n = n.get_parent()
	return ""


func _update_prompts() -> void:
	if _prompts == null:
		return
	var t: MenuScreen = top()
	_prompts.visible = t == null or t.show_prompts
	if using_pad:
		_prompts.text = "A Confirm   B Back   LB/RB Switch tab   Select Codex   Start Pause"
	else:
		_prompts.text = "Enter Confirm   Esc Back   Tab Switch tab   F1 Codex"
