class_name FightScreen
extends MenuScreen
## The fight (menus.md, Fight; docs/art/mockups/fight_hud.png). A view and
## input layer over one core Battle: player input becomes tick-stamped
## BattleCommands, and BattleEvents become animations, numbers and sounds.
## Every rule, including which targets and destinations are valid, comes
## from the core (Battle.check_command, card_targeting, aim_preview,
## move_option).
##
## Args: class_data (ClassData; default the session's deck or class),
## seed (int), autoplay (bool: the batch bot plays through this screen's
## input), quit_on_end (bool: --autoplay exits the game when the fight ends).
##
## In a network game the fight is shared (docs/networking.md): the host builds
## it for the whole party with `NetSession.send_setup` and steps it, and a
## client shows the host's Battle for the hero it owns. A client's fight ends
## when the host's result screen opens.
##
## A Road at Dusk beat (args road_runner: RoadRunner, on_road_end: Callable)
## plays the runner's scripted Battle solo on this machine, shows the beat's
## street line and edge hint, and when the beat ends calls on_road_end with
## the runner instead of opening the result screen.

enum Mode { IDLE, CARD, MOVE }

## Real seconds between the end of the fight and the result screen.
const END_DELAY: float = 1.5
## A failed road beat dims for this long with ROAD_FAIL_LINE (README section 3).
const ROAD_FAIL_SECONDS: float = 1.0
const ROAD_FAIL_LINE: String = "The tide pulls back."
## Ticks run per frame while autoplaying.
const AUTOPLAY_TICKS_PER_FRAME: int = 30
## Ticks the host runs per frame while autoplaying a shared fight, so the
## clients' bots see each tick and answer in time.
const NET_AUTOPLAY_TICKS_PER_FRAME: int = 2
## --autoplay gives up when nothing in the fight changes for this long.
const WATCHDOG_SECONDS: float = 10.0
const SFX_VOICES: int = 8
## A class hit-confirm sound (guide section 36), by class id.
const HIT_CONFIRM: String = "hit_confirm/%s"

var session: FightSession
## The juice layer (docs/campaign/first-night.md section 1): hit-stop, shake,
## numbers, pops and layered sound. Null only before build().
var feel: GameFeel
var board: BoardView
var hud: FightHud
var mode: Mode = Mode.IDLE
var selected_slot: int = -1
## Motion (or Star) face paying for the Move being aimed, or -1.
var move_face: int = -1
## The core's preview of the card being aimed (or of a hovered card that
## plays at once), or null.
var preview: AimPreview
var show_drawbacks: bool = true
var show_ally_hits: bool = true
var show_damage_numbers: bool = true
var autoplay: FightAutoplay
var autoplay_ticks_per_frame: int = AUTOPLAY_TICKS_PER_FRAME
var quit_on_end: bool = false
var error_watch: ErrorWatch
## Set once the result screen has been opened.
var finished: bool = false
## Sounds asked for, by file name, in order (tests read this).
var sounds_played: PackedStringArray = PackedStringArray()
## Per-monster art and the night's music (NightArt tables).
var art: NightArtDirector
var cues: TelegraphCues
var windups: WindupSounds
## Edge hints for this screen's player (first-night.md 2): logic and its view.
var hints: HintDirector
var hint_view: HintView
## The Road at Dusk beat this screen plays, or null for any other fight.
var road: RoadRunner
var road_line: Label
var road_dim: Control
var _road_shown: HintDirector.Shown

var _box: SubViewportContainer
var _sub: SubViewport
var _end_wait: float = -1.0
var _voices: Array[AudioStreamPlayer] = []
var _voice: int = 0
## Bell and dice variants when the fight runs without GameFeel.
var _variants: SfxVariants = SfxVariants.new()
var _warned: Dictionary[int, bool] = {}
var _watch_tick: int = -1
var _watch_events: int = -1
var _watch_ms: int = 0
var _fitted_size: Vector2 = Vector2.ZERO
## False until the pointer moves inside the window, so a fight does not
## edge-pan from a stale (0, 0) mouse position.
var _pointer_inside: bool = false
## A socket command went out for the selected card, so Esc must send the faces back.
var _socket_sent: bool = false
## The card being aimed was sent (the aim ends as a play, not a cancel).
var _aim_played: bool = false


func _init() -> void:
	super()
	show_prompts = false


func crumb() -> String:
	return "Fight"


func build() -> void:
	road = args.get("road_runner", null) as RoadRunner
	if road != null:
		session = FightSession.wrap(road.battle, road.hero_id)
	var class_data: ClassData = args.get("class_data", null) as ClassData
	if class_data == null:
		var s: MenuSession = app.session
		class_data = s.run_deck.to_class() if s.run_deck != null else s.chosen_class
	if class_data == null:
		class_data = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	var rng_seed: int = int(args.get("seed", app.session.fight_seed if app.session.fight_seed >= 0 else randi()))
	var mods: Array[ModifierData] = _easings()
	var encounter: EncounterData = null
	var rules: RulesData = null
	var run: CampaignRun = app.session.campaign
	var hero_seed: int = -1
	if road == null and app.session.long_night != null:
		encounter = app.session.long_night.current_encounter()
		if encounter == null and not app.session.long_night_encounter.is_empty():
			encounter = LongNightEncounter.unpack(app.session.long_night_encounter)
		if not args.has("seed"):
			rng_seed = app.session.long_night.fight_seed()
	elif road == null and run != null and run.phase == CampaignRun.Phase.TIDE:
		encounter = run.current_encounter()
		var save: CampaignSave = app.session.save
		if not args.has("seed") and app.session.fight_seed < 0 and save != null and save.rng_seed != 0:
			# The campaign's own seed for this fight, so a retry meets the
			# same monsters on the same map.
			rng_seed = save.fight_seed()
		# Each attempt at the Night deals its own dice and draws.
		hero_seed = CampaignRun.hero_seed(rng_seed, run.retries)
	if session == null:
		session = _shared_session(rng_seed, mods)
	if session == null:
		session = FightSession.create(class_data, rng_seed, app.session.fathom, mods, encounter, rules, app.session.run_hp.start_hp(0), hero_seed)
	FightPalette.apply_settings(app.settings)
	if app.settings != null:
		show_drawbacks = app.settings.get_bool("gameplay", "drawback_previews")
		show_ally_hits = app.settings.get_bool("gameplay", "ally_hit_warnings")
		show_damage_numbers = app.settings.get_bool("gameplay", "damage_numbers")
	_box = SubViewportContainer.new()
	_box.name = "BoardBox"
	_box.stretch = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_sub = SubViewport.new()
	_sub.name = "BoardViewport"
	_sub.transparent_bg = false
	_sub.handle_input_locally = false
	_box.add_child(_sub)
	board = BoardView.new()
	_sub.add_child(board)
	board.setup(session.battle, session.hero_id)
	if app.settings != null:
		board.show_skid_paths = app.settings.get_bool("gameplay", "skid_path_previews")
	RenderingServer.set_default_clear_color(FightPalette.INK)
	hud = FightHud.new()
	add_child(hud)
	hud.build(session.battle, session.hero(), app.codex)
	hud.slot_pressed.connect(press_slot)
	hud.presentation_sfx.connect(play_sfx)
	hud.move_pressed.connect(func() -> void: press_move())
	hud.face_pressed.connect(press_face)
	for i: int in SFX_VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_voices.append(p)
	if bool(args.get("autoplay", false)) or app.session.autoplay:
		autoplay = FightAutoplay.new(self, BotPolicy.new(session.battle.rules, "batch"))
		if session.net != null:
			autoplay_ticks_per_frame = NET_AUTOPLAY_TICKS_PER_FRAME
	feel = GameFeel.new()
	feel.name = "GameFeel"
	add_child(feel)
	feel.attach(board, hud, session.battle, session.hero_id, app.settings)
	feel.muted = autoplay != null
	art = NightArtDirector.new()
	art.name = "NightArt"
	add_child(art)
	var night: int = app.session.night if app.session.campaign != null and road == null else 0
	art.attach(board, session.battle, feel, night, play_sfx, autoplay != null)
	cues = TelegraphCues.new()
	cues.name = "TelegraphCues"
	add_child(cues)
	cues.attach(board, session.battle, play_sfx)
	windups = WindupSounds.new()
	windups.name = "WindupSounds"
	add_child(windups)
	windups.attach(board, session.battle)
	windups.silent = feel.muted
	_sub.audio_listener_enable_2d = true
	board.reduced_motion = feel.reduced_motion
	if road != null:
		_build_road_view()
		if app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null:
			var bubbles: HeckleLayer = HeckleLayer.new()
			bubbles.setup(heckle_anchor, heckle_blocked, hex_screen_width)
			add_child(bubbles)
			var link: RoadPartyLink = RoadPartyLink.new()
			link.setup(app, road)
			link.bubbles = bubbles
			add_child(link)
	else:
		_build_hints(run)
	quit_on_end = bool(args.get("quit_on_end", false))
	resized.connect(_fit)
	_set_mode(Mode.IDLE)
	_drain_events()


## The local player's hint director, from the Hints setting and their own
## profile. Night 1 lesson hints run in a campaign Night 1 fight only, and not
## when the party chose Skip lessons.
func _build_hints(run: CampaignRun) -> void:
	if hints != null:
		return
	var hint_mode: String = app.settings.get_string("gameplay", "hints") if app.settings != null else HintDirector.MODE_NEW
	if app.session.long_night != null:
		hint_mode = HintDirector.MODE_OFF
	var profile: UnlockState = app.unlocks if app.unlocks != null else UnlockState.new()
	hints = HintDirector.new(HintDirector.load_all(), profile, hint_mode, session.hero_id)
	if app.session.long_night != null:
		_show_unmet_monster_hint()
	if run != null and run.phase == CampaignRun.Phase.TIDE and run.content != null and run.content.night != null and run.content.night.tides != null and app.session.night == 1 and run.lessons_on():
		hints.lessons = true
		for t: TideData in run.content.night.tides.tides:
			hints.tide_order.append(String(t.id))
		var tide: TideData = run.current_tide()
		hints.tide = tide.id if tide != null else &""
	hint_view = HintView.new()
	add_child(hint_view)
	hint_view.dismissed.connect(hints.dismiss)
	hint_view.codex_requested.connect(func(key: String) -> void: app.open_codex(key))


## Long Night: one line naming a monster this profile has never met.
func _show_unmet_monster_hint() -> void:
	if session == null or session.battle == null or app.unlocks == null:
		return
	var names: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	for u: Unit in session.battle.monsters():
		if u.enemy == null:
			continue
		var id: String = String(u.enemy.id)
		if seen.has(id):
			continue
		seen[id] = true
		if app.unlocks.sightings_of("enemy/" + id) <= 0:
			names.append(u.enemy.display_name if u.enemy.display_name != "" else id.replace("_", " "))
	if names.is_empty() or hint_view == null:
		return
	var line := Label.new()
	line.name = "UnmetMonsterHint"
	line.text = "New here: %s" % ", ".join(names)
	hint_view.add_child(line)


## A road beat: its street line along the top edge, its edge hint through the
## same HintView as the nights' hints, and the dim for a failed beat.
func _build_road_view() -> void:
	road_line = hud.street_line
	road_line.text = road.street_line
	road_line.visible = road.street_line != ""
	hint_view = HintView.new()
	add_child(hint_view)
	hint_view.dismissed.connect(func() -> void: _road_shown = null)
	hint_view.codex_requested.connect(func(key: String) -> void: app.open_codex(key))
	var dim: ColorRect = ColorRect.new()
	dim.name = "RoadDim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: Label = UiKit.header(ROAD_FAIL_LINE)
	line.name = "TideLine"
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	line.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(line)
	dim.visible = false
	add_child(dim)
	road_dim = dim


## After each step: the runner reads the new events; a failed beat dims.
func _update_road() -> void:
	if road == null:
		return
	road.update()
	if road.outcome == RoadRunner.Outcome.FAILURE and road_dim != null and not road_dim.visible:
		road_dim.visible = true
		_end_wait = ROAD_FAIL_SECONDS
	var text: String = road.hint_now()
	if text == "":
		_road_shown = null
	elif _road_shown == null and road.beat.edge_hint != null and hint_view != null and hint_view.shown == null:
		var data: HintData = road.beat.edge_hint.duplicate() as HintData
		data.text = text
		_road_shown = HintDirector.Shown.new()
		_road_shown.data = data
		_road_shown.tick = road.hint_tick
		_road_shown.unit_id = road.ally_id if data.points_at == &"ally" else road.hero_id


## Draws the current hint at the screen edge, pointed at its target and kept
## off every telegraph, and pulses an open class lesson's card.
func _update_hint_view() -> void:
	if hint_view == null or (hints == null and road == null):
		return
	var b: Battle = session.battle
	if hints != null:
		var pulse: StringName = hints.pulse_card(b)
		for sv: SlotView in hud.slots:
			sv.set_lesson_pulse(pulse != &"" and sv.card != null and sv.card.id == pulse)
	var s: HintDirector.Shown = hints.current if hints != null else _road_shown
	if s == null:
		if hint_view.shown != null:
			hint_view.present(null, Vector2.ZERO, false, [])
		return
	var blocked: Array[Rect2] = []
	var w: float = board.screen_of_hex(Vector2i(1, 0)).distance_to(board.screen_of_hex(Vector2i.ZERO))
	for it: Intent in b.intents:
		if b.hostile(it):
			for h: Vector2i in b.intent_hexes(it):
				blocked.append(Rect2(board.screen_of_hex(h) + _box.position - Vector2(w, w) / 2.0, Vector2(w, w)))
	var target: Vector2 = Vector2.ZERO
	var has_target: bool = true
	var node: Control = null
	hint_view.area = hud.board_rect()
	match s.data.points_at:
		&"bell_dial":
			node = hud.bell_dial
		&"hand":
			node = hud.hand_column
		&"move_button":
			node = hud.move_button
		&"gauge":
			node = hud.hero_extra
		&"hp":
			node = hud.hero_hp
		&"faded_face":
			node = hud.bags_row
		&"hero":
			target = board.screen_of_unit(session.hero_id)
		&"ally":
			if s.unit_id >= 0 and board.view_of(s.unit_id) != null:
				target = board.screen_of_unit(s.unit_id)
			else:
				has_target = false
		_:
			if s.has_hex:
				target = board.screen_of_hex(s.hex)
			elif s.unit_id >= 0 and board.view_of(s.unit_id) != null:
				target = board.screen_of_unit(s.unit_id)
			else:
				has_target = false
	if node != null:
		target = node.get_global_rect().get_center() - hint_view.get_global_rect().position
	elif has_target:
		target = target + _box.position
	hint_view.present(s, target, has_target, blocked)


## Where enemy `id` is drawn on this screen, or null when it is gone (heckle bubbles).
func heckle_anchor(id: int) -> Variant:
	var u: Unit = session.battle.unit(id)
	if u == null or not u.alive or board.view_of(id) == null:
		return null
	return board.screen_of_unit(id) + _box.position


## On-screen width of one hex.
func hex_screen_width() -> float:
	return board.screen_of_hex(Vector2i(1, 0)).distance_to(board.screen_of_hex(Vector2i.ZERO))


## What a heckle bubble must not cover: every hostile telegraph hex and the
## intent glyph over each attacker's head, in this screen's coordinates.
func heckle_blocked() -> Array[Rect2]:
	var b: Battle = session.battle
	var w: float = hex_screen_width()
	var out: Array[Rect2] = []
	for it: Intent in b.intents:
		if not b.hostile(it):
			continue
		for h: Vector2i in b.intent_hexes(it):
			out.append(Rect2(board.screen_of_hex(h) + _box.position - Vector2(w, w) / 2.0, Vector2(w, w)))
		var owner: Unit = b.unit(it.owner_id)
		if owner != null and board.view_of(owner.id) != null:
			out.append(Rect2(board.screen_of_head_glyph(owner.id) + _box.position - Vector2(w, w) * 0.3, Vector2(w, w) * 0.6))
	return out


func on_shown() -> void:
	pass


## A network game: the host sends the setup for every hero in the roster
## (each hero's carried HP, the Night's fight node) and both sides play the
## NetSession's Battle. Null for solo play, or a client with no fight yet.
func _shared_session(rng_seed: int, mods: Array[ModifierData]) -> FightSession:
	var net: NetSession = app.net
	if net == null or not app.net_flow.in_game():
		return null
	if net.role == NetSession.Role.HOST:
		var ids: Array[int] = []
		var classes: Array[StringName] = []
		for row: LobbyState.Player in app.lobby.state.players:
			ids.append(row.peer_id)
			classes.append(row.class_id)
		var start_hp: Array = []
		for i: int in ids.size():
			start_hp.append(app.session.run_hp.start_hp(i))
		var run: CampaignRun = app.session.campaign
		var node: int = run.node_index if run != null and run.phase == CampaignRun.Phase.TIDE else -1
		var save: CampaignSave = app.lobby.campaign
		var net_seed: int = save.fight_seed() if save != null and save.rng_seed != 0 else rng_seed
		app.lobby.begin_fight()
		var mod_ids: Array = []
		for m: ModifierData in mods:
			mod_ids.append(m.id)
		var pack: Dictionary = app.session.long_night_encounter
		if app.session.long_night != null and app.session.long_night.current_encounter() != null:
			pack = LongNightEncounter.pack(app.session.long_night.current_encounter())
			app.session.long_night_encounter = pack
			net_seed = app.session.long_night.fight_seed()
		net.send_setup(ids, classes, net_seed, node, start_hp, app.session.night if run != null else -1, app.session.fathom, mod_ids, pack)
	return FightSession.over_net(net)


func _fit() -> void:
	if size.x <= 0.0 or board == null:
		return
	# Frame the arena in the HUD's board band, clear of the top bar and table.
	var band: Rect2 = hud.board_rect() if hud != null else Rect2(Vector2.ZERO, size)
	var rig: BoardCamera = board.camera_rig
	var top: float = band.position.y
	var bottom: float = size.y - band.end.y
	var side: float = maxf(band.position.x, BoardCamera.MARGIN_SIDE)
	var moved: bool = not is_equal_approx(rig.margin_top, top) or not is_equal_approx(rig.margin_bottom, bottom) or not is_equal_approx(rig.margin_side, side)
	if band.size.y > 1.0 and moved:
		rig.margin_top = top
		rig.margin_bottom = bottom
		rig.margin_side = side
	if (size != _fitted_size or (moved and band.size.y > 1.0)):
		_fitted_size = size
		board.fit_camera(size)


# --- Frame loop ---------------------------------------------------------------

func _process(delta: float) -> void:
	if session == null:
		return
	_fit()
	_drive_camera(delta)
	var b: Battle = session.battle
	if autoplay != null and session.is_mirror():
		if not b.ended and not b.clock.paused:
			autoplay.act()
	elif autoplay != null:
		for i: int in autoplay_ticks_per_frame:
			if b.ended:
				break
			if not b.clock.paused:
				autoplay.act()
			session.step_once()
	else:
		session.advance(delta)
	_drain_events()
	_update_road()
	board.refresh()
	_update_highlights()
	hud.update_from(session, selected_slot if mode == Mode.CARD else -1, mode == Mode.MOVE, move_face, delta, preview if show_drawbacks else null)
	_sync_gloam()
	_update_hint_view()
	if cues != null:
		cues.update()
	if windups != null:
		windups.update(b.clock.paused)
	_telegraph_warnings()
	# A client's fight ends when the host's result screen opens (NetFlow).
	if _end_wait >= 0.0 and not finished and not session.is_mirror():
		_end_wait -= delta if autoplay == null else END_DELAY
		if _end_wait <= 0.0:
			finish()
	if quit_on_end:
		_watchdog()


## Runs `ticks` fight ticks at once (tests), with the same input and events
## path as the frame loop.
func run_ticks(ticks: int) -> void:
	var b: Battle = session.battle
	for i: int in ticks:
		if b.ended:
			break
		if autoplay != null and not b.clock.paused:
			autoplay.act()
		session.step_once()
		_drain_events()
		_update_road()
		if windups != null:
			windups.update(b.clock.paused)
	board.refresh()
	_update_highlights()
	hud.update_from(session, selected_slot if mode == Mode.CARD else -1, mode == Mode.MOVE, move_face, 0.0, preview if show_drawbacks else null)
	_update_hint_view()
	_sync_gloam()


# --- Input --------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if not _accepts_input():
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null:
		_pointer_inside = true
		board.set_hover(board.hex_at_screen(mm.position), true)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_wheel(mb)
			return
		_pointer_inside = true
		if mb.button_index == MOUSE_BUTTON_LEFT:
			click_hex(board.hex_at_screen(mb.position))
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
			accept_event()


func _zoom_wheel(mb: InputEventMouseButton) -> void:
	if BoardCamera.blocks_pointer(hud, mb.position):
		return
	var notches: float = absf(mb.factor)
	if is_zero_approx(notches):
		notches = 1.0
	if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		notches = -notches
	board.zoom_at(mb.position, size, notches)
	accept_event()


func _drive_camera(delta: float) -> void:
	if board == null:
		return
	var enabled: bool = true
	if app != null and app.settings != null:
		enabled = app.settings.get_bool("controls", "edge_pan")
	board.set_edge_pan_enabled(enabled)
	if autoplay != null or not _accepts_input() or not _pointer_inside or not _window_focused():
		return
	var cursor: Vector2 = get_local_mouse_position()
	board.edge_pan(cursor, size, delta, true, BoardCamera.blocks_pointer(hud, cursor))


func _window_focused() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return DisplayServer.window_is_focused()


## Read before the GUI, so a fight key never moves focus or presses a button
## (W, A, S, D and Space are menu keys too).
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_pointer_inside = true
	if not _accepts_input() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed(UiInput.OPEN_CODEX) and hint_view != null and hint_view.request_codex():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel") and mode != Mode.IDLE:
		cancel()
		get_viewport().set_input_as_handled()
		return
	var bags: Array[StringName] = session.hero().hero.bag_ids()
	for i: int in mini(bags.size(), UiInput.DICE_HOTKEY_COUNT):
		if event.is_action_pressed(UiInput.dice_action(i)):
			press_dice_key(bags[i])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(UiInput.CLASS_DICE_ACTION):
		press_dice_key(ClassData.CLASS_DICE_GROUP)
		get_viewport().set_input_as_handled()
		return
	for i: int in hud.slots.size():
		if event.is_action_pressed(UiInput.hand_action(i)):
			press_slot(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"step"):
		press_move()
	else:
		return
	get_viewport().set_input_as_handled()


func _accepts_input() -> bool:
	return session != null and not finished and app != null and app.top() == self


## Plays the card in slot `slot`, or starts aiming it.
func press_slot(slot: int) -> void:
	if mode == Mode.CARD and selected_slot == slot:
		cancel()
		return
	var u: Unit = session.hero()
	var t: CardTargeting = session.battle.card_targeting(u, slot)
	if t.card == null:
		_explain(t.reason if t.reason != "no such card" else "empty slot")
		return
	if mode == Mode.CARD and selected_slot != slot:
		_return_faces()
	if not t.reason.is_empty():
		_explain(t.reason, t.card)
		return
	if t.pick == CardTargeting.Pick.NONE:
		_send(session.battle.play_command(u, slot, u.hex), t.card)
		_set_mode(Mode.IDLE)
		return
	selected_slot = slot
	_set_mode(Mode.CARD)


## Starts aiming the hero's Move (paid by `face_uid` when given).
func press_move(face_uid: int = -1) -> void:
	if mode == Mode.MOVE and move_face == face_uid:
		cancel()
		return
	var mo: MoveOption = session.battle.move_option(session.hero(), face_uid)
	if not mo.reason.is_empty():
		_explain(mo.reason)
		return
	move_face = face_uid
	_set_mode(Mode.MOVE)


func press_roll(group: StringName) -> void:
	_send(BattleCommand.roll(session.battle.tick, session.hero_id, group))


## A dice key (Space, Q to R). With a card selected it adds that group's
## best-fitting face to the card's first open socket that reads it
## (core rules 5.5); the host decides, so a refusal changes nothing. With no
## card selected it keeps its old meaning.
func press_dice_key(group: StringName) -> void:
	if mode != Mode.CARD:
		press_roll(group)
		return
	var h: HeroState = session.hero().hero
	var dg: DiceGroupData = h.dice_group_data(group)
	var cmd: BattleCommand = BattleCommand.socket_face(session.battle.tick, session.hero_id, selected_slot, group)
	var why: String = session.send(cmd)
	if not why.is_empty():
		_explain_socket(why, dg.display_name if dg != null else String(group), session.hero().hero.hand.slots[selected_slot])
		return
	_socket_sent = true
	var pick: BattleCards.SocketPick = session.battle.socket_pick(session.hero(), selected_slot, group)
	var card: CardData = h.hand.slots[selected_slot]
	if not hud.sockets_drawn():
		hud.say("%s: %s goes in %s." % [card.display_name, pick.face.label(), _socket_name(card.sockets[pick.index])], 2.0)


## Sends the selected card's socketed faces back to the Tray.
func _return_faces() -> void:
	var h: HeroState = session.hero().hero
	if h.socket_slot >= 0 or _socket_sent:
		session.send(BattleCommand.unsocket(session.battle.tick, session.hero_id))
	_socket_sent = false


func _explain_socket(reason: String, group_name: String, card: CardData) -> void:
	hud.socket_rejected()
	var text: String = reason.capitalize()
	match reason:
		"group cooling":
			text = "%s has no face to add: it is rolling or reloading." % group_name
		"sockets full":
			text = "%s: every socket is full." % card.display_name
		"no socket fits":
			text = "No socket on %s reads that face." % card.display_name
		"no sockets":
			text = "%s has no sockets." % card.display_name
		"cooldown":
			text = "%s is not ready yet." % card.display_name
	hud.say(text, 2.5)


## A click on a Tray face takes its basic use (dice rules 1.1): a Motion face
## starts aiming a Step; `alt` (right-click) winds the Move with a Spring face.
func press_face(uid: int, alt: bool) -> void:
	var f: Face = session.hero().hero.find_face(uid)
	if f == null:
		return
	if f.has(Face.MOTION):
		press_move(uid)
		return
	_send(BattleCommand.tap(session.battle.tick, session.hero_id, uid, Vector2i.ZERO, alt and f.has(Face.SPRING)))


## A click on the board while aiming.
func click_hex(h: Vector2i) -> void:
	var b: Battle = session.battle
	var u: Unit = session.hero()
	match mode:
		Mode.CARD:
			var card: CardData = u.hero.hand.slots[selected_slot]
			if _send(b.play_command(u, selected_slot, h), card):
				_socket_sent = false
				_set_mode(Mode.IDLE)
		Mode.MOVE:
			if _send(b.move_command(u, h, move_face)):
				_set_mode(Mode.IDLE)
		Mode.IDLE:
			var v: Unit = b.board.unit_at(h)
			if v != null and v.on_board():
				hud.say(_describe(v), 3.0)


## Esc and right-click: drops the selection and sends any socketed faces back
## to the Tray untouched (core rules 5.5).
func cancel() -> void:
	_return_faces()
	_set_mode(Mode.IDLE)


func _set_mode(m: Mode) -> void:
	if mode == Mode.CARD and m != Mode.CARD and hints != null:
		hints.end_aim(session.battle, _aim_played)
	if m == Mode.CARD and mode != Mode.CARD:
		_aim_played = false
	mode = m
	if m != Mode.CARD:
		selected_slot = -1
		_socket_sent = false
	if m != Mode.MOVE:
		move_face = -1
	match m:
		Mode.IDLE:
			board.clear_highlights()
			if session.battle.rules.auto_roll_dice:
				hud.say("Play a card (%s) or Move (Shift)." % hud.card_key_list())
			else:
				hud.say("Play a card (%s), roll dice (%s) or Move (Shift)." % [hud.card_key_list(), hud.dice_key_list()])
		Mode.CARD:
			var card: CardData = session.hero().hero.hand.slots[selected_slot]
			var t: CardTargeting = session.battle.card_targeting(session.hero(), selected_slot)
			var what: String = "a unit"
			if t.pick == CardTargeting.Pick.HEX:
				what = "an empty hex"
			elif t.pick == CardTargeting.Pick.DIRECTION:
				what = "a direction"
			hud.say("%s: pick %s. Right-click or Esc cancels." % [card.display_name, what])
		Mode.MOVE:
			var mo: MoveOption = session.battle.move_option(session.hero(), move_face)
			hud.say("%s%s: pick a highlighted hex. Right-click or Esc cancels." % [mo.display_name, " (paid by the tapped face)" if move_face >= 0 else ""])


## Sends `cmd` through the core's check. Returns true if it was submitted.
func _send(cmd: BattleCommand, card: CardData = null) -> bool:
	var why: String = session.send(cmd)
	if why.is_empty():
		if mode == Mode.CARD and cmd.type == BattleCommand.Type.PLAY_CARD:
			_aim_played = true
		return true
	_explain(why, card)
	return false


## Highlights and the aiming preview, all from core queries: card_targeting
## for the hexes to pick, aim_preview for what the play at the pointer would
## hit, the allies it would hurt and what its drawbacks would cost.
func _update_highlights() -> void:
	var b: Battle = session.battle
	var u: Unit = session.hero()
	preview = null
	if app.settings != null:
		board.show_skid_paths = app.settings.get_bool("gameplay", "skid_path_previews")
	var card_slot: int = -1
	var card_hex: Vector2i = u.hex
	var show_card_path: bool = false
	if mode == Mode.CARD:
		var t: CardTargeting = b.card_targeting(u, selected_slot)
		if t.card == null or not t.reason.is_empty():
			_set_mode(Mode.IDLE)
			return
		preview = b.aim_preview(u, selected_slot, board.hover if board.has_hover else u.hex)
		board.set_preview(t.valid_hexes, preview, show_ally_hits, show_drawbacks)
		if hints != null:
			hints.note_aim(b, preview)
		if road != null:
			road.note_aim(preview)
		card_slot = selected_slot
		card_hex = board.hover if board.has_hover else u.hex
		show_card_path = preview.aimed
	elif mode == Mode.IDLE and hud.hovered_slot >= 0 and hud.hovered_slot < u.hero.hand.slots.size():
		# A card that plays at once (self, radius, adjacent) is previewed
		# while the pointer is on its slot.
		var ht: CardTargeting = b.card_targeting(u, hud.hovered_slot)
		if ht.card != null and ht.pick == CardTargeting.Pick.NONE:
			preview = b.aim_preview(u, hud.hovered_slot, u.hex)
			board.set_preview([], preview, show_ally_hits, show_drawbacks)
			if hints != null:
				hints.note_aim(b, preview)
			if road != null:
				road.note_aim(preview)
			card_slot = hud.hovered_slot
			card_hex = u.hex
			show_card_path = preview.aimed
		else:
			board.clear_highlights()
	elif mode == Mode.IDLE:
		if not board.area_hexes.is_empty():
			board.clear_highlights()
	elif mode == Mode.MOVE:
		var mo: MoveOption = b.move_option(u, move_face)
		if not mo.reason.is_empty():
			_set_mode(Mode.IDLE)
			return
		var path: Array[Vector2i] = []
		if board.has_hover and mo.paths.has(board.hover):
			path.assign(mo.paths[board.hover])
		board.set_highlights(mo.destinations, path)
	var paths: Array[PathForecast] = []
	if board.show_skid_paths and show_card_path:
		paths = b.card_paths(u, card_slot, card_hex)
	board.set_card_paths(paths)


## Turns a core refusal into a sentence for the player.
func _explain(reason: String, card: CardData = null) -> void:
	var u: Unit = session.hero()
	var text: String = reason.capitalize()
	if reason.begins_with("needs socket"):
		var i: int = reason.get_slice(" ", 2).to_int()
		var kind: String = "a matching"
		if card != null and i < card.sockets.size():
			kind = "a " + _socket_name(card.sockets[i])
		elif card == null and u.hero.class_data.move != null and i < u.hero.class_data.move.sockets.size():
			kind = "a " + _socket_name(u.hero.class_data.move.sockets[i])
		if session.battle.rules.auto_roll_dice:
			text = "Needs %s face in the Tray. Your dice roll themselves when their cooldown ends." % kind
		else:
			text = "Needs %s face in the Tray. Roll your dice (%s)." % [kind, hud.dice_key_list()]
	else:
		match reason:
			"empty slot":
				text = "That slot is empty: it draws a card when its cooldown ends."
			"cooldown":
				text = "Not ready yet: wait for the cooldown ring."
			"gauge":
				text = "Needs %s %d." % [u.hero.class_data.gauge.display_name if u.hero.class_data.gauge != null else "gauge", card.gauge_min if card != null else 0]
			"out of range":
				text = "Out of range%s." % ((": %s reaches %d hexes" % [card.display_name, card.range_hexes]) if card != null else "")
			"no target":
				text = "Pick a unit with this card."
			"cannot target self":
				text = "This card cannot target you."
			"not an ally":
				text = "Pick yourself or an ally."
			"hex not free":
				text = "Pick an empty street hex within range."
			"summon cap":
				text = "You already have as many of those as you can."
			"cannot reach":
				text = "No free hex beside that target to lunge to."
			"blocked":
				text = "Blocked: something is in the way."
			"not in a line", "out of range ":
				text = "Pick a hex in a straight line from you."
			"nowhere to go":
				text = "Nowhere to move to."
			"cannot move":
				text = "Something stops you moving."
			"face cannot be tapped":
				text = "Only Motion, Ward and Star faces can be tapped. Others fill card sockets."
			"no dice":
				text = "That group has no dice."
			"paused":
				text = "The fight is paused."
			"downed":
				text = "You are downed."
	hud.say(text, 2.5)


func _socket_name(s: SocketData) -> String:
	match s.kind:
		SocketData.Kind.FORCE:
			return "Force" + (" %d+" % s.min_force if s.min_force > 0 else "")
		SocketData.Kind.MOTION:
			return "Motion"
		SocketData.Kind.WARD:
			return "Ward"
		SocketData.Kind.SPRING:
			return "Spring"
		SocketData.Kind.ANY:
			return "any"
		SocketData.Kind.RARE:
			return "rare"
	return "matching"


func _describe(v: Unit) -> String:
	var n: String = String(v.name).capitalize()
	if v.enemy != null:
		n = v.enemy.display_name
	elif v.hero != null:
		n = v.hero.class_data.display_name
	elif v.summon != null:
		n = v.summon.display_name
	var text: String = "%s: %d / %d HP" % [n, v.hp, v.max_hp]
	if v.riposte != null:
		text += ", Riposte (card hits are parried, you take %d)" % v.riposte.parry_damage
	if v.shell > 0:
		if v.shell_guard != null and v.shell_guard.kind == GuardData.Kind.MOULD:
			text += ", Mould (cards cannot crack it; a body or a Pick opens it)"
		else:
			text += ", Barnacle shell %d" % v.shell
	for it: Intent in session.battle.live_intents_of(v):
		text += ", intent %d damage" % it.damage
	return text


# --- Events -------------------------------------------------------------------

func _drain_events() -> void:
	for e: BattleEvent in session.take_events():
		if feel != null:
			feel.on_event(e)
		_on_event(e)
		if art != null:
			art.on_event(e)
		if cues != null:
			cues.on_event(e)
		if hints != null:
			hints.on_event(e, session.battle)
	if hints != null:
		hints.update(session.battle)


func _on_event(e: BattleEvent) -> void:
	var T := BattleEvent.Type
	var hero: int = session.hero_id
	match e.type:
		T.DAMAGE:
			var target: Unit = session.battle.unit(e.target)
			var source: Unit = session.battle.unit(e.actor)
			var v: UnitView = board.view_of(e.target)
			if v != null:
				v.play(&"hit")
			var friendly: bool = source != null and target != null and source != target and source.team == target.team and target.team == Unit.Team.HEROES
			var text: String = "-%d" % e.amount
			if e.detail.begins_with("absorbed="):
				text += " (%s blocked)" % e.detail.trim_prefix("absorbed=")
			if friendly:
				text = CombatJuice.pop_label(&"misfire") + " " + text
			var col: Color = FightPalette.HOSTILE if target != null and target.team == Unit.Team.HEROES else FightPalette.BONE
			if show_damage_numbers and (friendly or feel == null or not feel.show_damage(e)):
				board.float_text(e.target, text, col, "damage_number_boosted" if friendly else "damage_number_plain", friendly)
			board.vfx("hit_spark", board.unit_position(e.target))
			if target != null and target.is_hero():
				play_sfx("hero_hurt")
			else:
				play_sfx("hit_heavy" if e.amount >= 5 else "hit_light")
			if target != null and target.team != Unit.Team.HEROES and e.source_hero >= 0 and e.source_card != &"":
				_hit_confirm(e.source_hero, e.source_hero == hero)
		T.HEAL:
			board.float_text(e.target, "+%d" % e.amount, FightPalette.HEAL)
			board.vfx("heal_pop", board.unit_position(e.target))
		T.WARD_GAINED:
			board.float_text(e.target, "+%d Ward" % e.amount, FightPalette.WARD)
		T.CARD_PLAYED:
			var v: UnitView = board.view_of(e.actor)
			if v != null:
				v.play(&"attack")
			board.vfx("card_play_flash", board.unit_position(e.actor))
			play_sfx("card_play")
			_load_die_cue(e)
		T.CARD_DRAWN:
			if e.actor == hero and session.battle.tick > 0:
				hud.pop_slot(e.amount)
				play_sfx("slot_draw_pop")
		T.DICE_ROLLED:
			# A card forced this roll (Riddle the Grate rerolls waiting Blanks).
			if e.source_card != &"":
				board.float_text(e.actor, "Rerolled %d Blank%s" % [e.amount, "" if e.amount == 1 else "s"], FightPalette.LAMP)
			if e.actor == hero:
				hud.start_roll(e.key, e.detail.split(","))
			else:
				play_sfx("dice_tumble")
		T.FACE_ADDED:
			if e.actor != hero:
				play_sfx("dice_land")
		T.MOVED:
			board.vfx("step_dust", FightPalette.hex_center(e.hex))
		T.CLASS_MOVE:
			var dust: String = "butter_glide" if e.key == &"butter_glide" else "dash_trail"
			for h: Vector2i in e.hexes:
				board.vfx(dust, FightPalette.hex_center(h))
		T.SKIDDED:
			board.vfx("enemy_skid", FightPalette.hex_center(e.hex))
		T.BUMPED:
			board.vfx("skid_collision", board.unit_position(e.actor))
			if feel == null:
				board.float_text(e.actor, CombatJuice.pop_label(&"collision"), FightPalette.LAMP)
		T.PHASE_CHANGED:
			if feel == null:
				board.float_text(e.actor, "Phase", FightPalette.BONE)
		T.FLED:
			board.float_text(e.target, "Fled", FightPalette.BONE)
		T.TELEGRAPH_RESOLVED:
			board.impact(e.hexes)
			var v: UnitView = board.view_of(e.actor)
			if v != null:
				v.play(&"attack")
			if art == null or not NightArtDirector.has_resolve_sound(e.key):
				play_sfx("enemy_strike")
		T.RIPOSTE_RAISED:
			board.float_text(e.actor, "Riposte", FightPalette.HOSTILE)
			board.vfx("guards/riposte_raise", board.unit_position(e.actor))
			play_sfx("guards/riposte_raise")
		T.PARRIED:
			board.float_text(e.actor, "Parried", FightPalette.HOSTILE, "damage_number_boosted", true)
			board.vfx("guards/riposte_parry", board.unit_position(e.actor))
			play_sfx("guards/riposte_parry")
			if e.target == hero:
				hud.say("Parried! Don't hit a monster in Riposte: move it or hit something else.", 3.0)
		T.SHELL_ABSORBED:
			board.float_text(e.target, "Shell -%d" % e.amount, FightPalette.BRASS)
			board.vfx("guards/barnacle_absorb", board.unit_position(e.target))
			play_sfx("guards/barnacle_absorb")
		T.SHELL_BROKEN:
			board.float_text(e.target, "Shell broken", FightPalette.LAMP, "damage_number_boosted", true)
			board.vfx("guards/barnacle_break", board.unit_position(e.target))
			play_sfx("guards/barnacle_break")
		T.STATUS_APPLIED:
			var sd: StatusData = session.battle.rules.status(e.key)
			board.vfx("status_puff", board.unit_position(e.target), FightPalette.element(sd.element if sd != null else &""))
		T.UNIT_DIED:
			board.vfx("death_puff", board.unit_position(e.target))
			play_sfx("enemy_death")
		T.SURFACED:
			board.refresh()
			board.vfx("teleport_blink_in", board.unit_position(e.target))
		T.SUMMONED:
			board.refresh()
			board.vfx("swap_flash", board.unit_position(e.target))
		T.DOWNED:
			if e.target == hero:
				hud.say("You are downed!", 3.0)
		T.BELL:
			play_sfx("bell_toll")
		T.BELL_MOVED:
			if e.key == &"weight":
				play_sfx("props/tuning_weight_clang")
		T.FACE_SOCKETED:
			if e.actor == hero:
				hud.socket_filled(e.target)
		T.COMMAND_REJECTED:
			if e.actor == hero:
				_explain(e.detail)
		T.BATTLE_ENDED:
			play_sfx("win_sting" if e.key == &"win" else "lose_sting")
			_set_mode(Mode.IDLE)
			if _end_wait < 0.0:
				_end_wait = ROAD_FAIL_SECONDS if road != null and e.key != &"win" else END_DELAY


func _telegraph_warnings() -> void:
	if TelegraphCues.has_final_ticks():
		return  # TelegraphCues plays the final ticks instead
	var b: Battle = session.battle
	for it: Intent in b.intents:
		if _warned.has(it.uid):
			continue
		if not b.hostile(it):
			continue
		if b.intent_due_tick(it) - b.tick <= b.rules.tick_rate:
			_warned[it.uid] = true
			play_sfx("enemy_telegraph_warn")


## Old Gloam's clapper, hidden unless a Gloam phase exists. The strike sound
## plays on the hit tick, with no delay.
func _sync_gloam() -> void:
	if session == null or board == null or hud == null:
		return
	var b: Battle = session.battle
	var phase: GloamPhase = GloamClapper.read_phase(b)
	var alive: bool = false
	var on_screen: bool = true
	for u: Unit in b.units:
		if u.enemy == null or u.enemy.id != &"old_gloam":
			continue
		var view: UnitView = board.view_of(u.id)
		if view == null or view.clapper == null:
			continue
		if not view.clapper_struck.is_connected(_on_gloam_clapper):
			view.clapper_struck.connect(_on_gloam_clapper)
		if u.alive and u.on_board():
			alive = true
			on_screen = board.unit_on_screen(u.id, size)
			view.apply_gloam(phase)
		else:
			view.apply_gloam(null)
	hud.show_gloam(alive, on_screen, phase)


func _on_gloam_clapper(_anim: StringName) -> void:
	play_sfx("bosses/old_gloam_clapper_strike")


## A card hit on a monster: the hitting hero's class hit-confirm (guide
## section 36). Others' hits go on the quieter Party layer.
func _hit_confirm(hero_id: int, mine: bool) -> void:
	var src: Unit = session.battle.unit(hero_id)
	if src == null or src.hero == null or src.hero.class_data == null:
		return
	var class_id: StringName = src.hero.class_data.id
	if AssetLookup.class_hit_confirm(class_id) == null:
		return
	var file: String = HIT_CONFIRM % class_id
	if feel != null:
		sounds_played.append(file)
		feel.play_sound(file, mine)
	else:
		play_sfx(file)


func play_sfx(file: String) -> void:
	sounds_played.append(file)
	if feel != null:
		feel.play_sound(file)
		return
	if _voices.is_empty() or autoplay != null:
		return
	var stream: AudioStream = _variants.stream(file) if SfxVariants.has_variants(file) else AssetLookup.sfx(file)
	if stream == null:
		return
	var p: AudioStreamPlayer = _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	p.stream = stream
	p.bus = SfxVariants.bus_for(file)
	p.play()


## What MenuApp's MusicController plays under this fight: nothing when the
## night's own stems play (NightMusic), else a combat track, the intense one
## for a boss or a node's last tide.
func music_mode() -> StringName:
	if art != null and art.table != null and not art.table.music.is_empty():
		return MusicController.OWN
	return MusicController.COMBAT_INTENSE if intense_fight() else MusicController.COMBAT


## A boss on the board, or the last of several tides at a campaign node.
func intense_fight() -> bool:
	if session != null and session.battle != null:
		for u: Unit in session.battle.units:
			if u.enemy != null and u.enemy.boss:
				return true
	var run: CampaignRun = app.session.campaign if app != null and app.session != null else null
	if run != null and road == null and run.phase == CampaignRun.Phase.TIDE:
		var count: int = run.node_tides().size()
		return count > 1 and run.tide_index >= count - 1
	return false


## Leaving the fight: every sound it started stops now, not when the node is freed.
func _exit_tree() -> void:
	stop_audio()


func stop_audio() -> void:
	if feel != null and is_instance_valid(feel):
		feel.stop_sounds()
	if art != null and is_instance_valid(art) and art.music != null:
		art.music.stop()
	for p: AudioStreamPlayer in _voices:
		if is_instance_valid(p):
			p.stop()


# --- Pause --------------------------------------------------------------------

## Esc and P/Start: freeze the fight (core PAUSE) and open the pause menu.
func open_pause() -> void:
	if finished or session.battle.ended:
		return
	if mode != Mode.IDLE:
		cancel()
		return
	session.pause()
	var pause_args: Dictionary = {"on_resume": resume_fight}
	if road != null:
		pause_args["road"] = true
		pause_args["road_note"] = ("%s: %s" % [road.beat.codex_title, road.beat.codex_note]) if road.beat.codex_note != "" else road.street_line
	app.push(&"pause_menu", pause_args)


## Called by the pause menu's Resume: the core counts the resume countdown
## down while the clock stays frozen.
func resume_fight() -> void:
	session.resume()


func on_pause_pressed() -> bool:
	open_pause()
	return true


func handle_back() -> bool:
	open_pause()
	return true


## A card that loads a die (LOAD_DIE, such as Witness) changes nothing on the
## board, so its play gets its own cue at once: "Loaded" over the hero whose
## die it loads, and on the local hero's HUD the loaded group flashes.
func _load_die_cue(e: BattleEvent) -> void:
	var card: CardData = null
	for c: CardData in app.codex.cards:
		if c.id == e.key:
			card = c
			break
	if card == null:
		return
	for fx: EffectData in card.effects:
		if fx.kind != EffectData.Kind.LOAD_DIE:
			continue
		var who: int = e.target if e.target >= 0 else e.actor
		var group_name: String = "Satchel" if fx.group == &"satchel" else ("class dice" if fx.group == &"class_dice" else String(fx.group).replace("_", " "))
		board.float_text(who, "Loaded", FightPalette.LAMP, "damage_number_boosted", true)
		if who == session.hero_id:
			hud.mark_loaded(fx.group, group_name)
			play_sfx(AssetLookup.LOADED_DIE_SFX)


## The Easings the host switched on (the lobby, or the retry screen after a
## failed Night), as the fight's modifiers (core rules 12.3).
func _easings() -> Array[ModifierData]:
	var out: Array[ModifierData] = []
	if app == null or app.codex == null:
		return out
	for id: StringName in app.session.easings:
		for m: ModifierData in app.codex.modifiers:
			if m.id == id and m.kind == ModifierData.Kind.EASING:
				out.append(m)
	return out


# --- End ----------------------------------------------------------------------

## Opens the win or lose screen with the fight's stats.
func finish() -> void:
	if finished:
		return
	finished = true
	if road != null:
		var done: Callable = args.get("on_road_end", Callable())
		app.pop()
		if done.is_valid():
			done.call(road)
		return
	var stats: Dictionary = session.stats()
	var won: bool = stats["outcome"] == "win"
	# The night summary's citizens brought home and best moment.
	var moments: FightMoments = FightMoments.of(session.battle, session.hero_id)
	stats["citizens"] = moments.citizens
	stats["moment"] = moments.moment
	_record_sightings(won)
	if hints != null and hints.take_dirty() and app.unlocks_path != "":
		app.save_unlocks()
	stats["events"] = session.battle.events
	var result_args: Dictionary = {"stats": stats, "quick": app.session.quick_fight, "class_name": session.hero().hero.class_data.display_name}
	app.pop()
	app.push(&"fight_result", result_args)
	if quit_on_end:
		_quit(0)


func _record_sightings(won: bool) -> void:
	if not won:
		return
	var enc: CodexEntry = app.codex.get_entry("encounter/" + session.battle.setup.encounter.id)
	var keys: PackedStringArray = PackedStringArray()
	if enc != null:
		keys.append(enc.key)
		keys.append_array(enc.links.get("Enemies", PackedStringArray()))
	if app.session.long_night != null:
		for u: Unit in session.battle.units:
			if u.enemy != null:
				var key: String = "enemy/" + String(u.enemy.id)
				if not keys.has(key):
					keys.append(key)
	for k: String in keys:
		var before: UnlockState.State = app.codex.state_of(k)
		app.unlocks.record_sighting(k)
		if app.codex.state_of(k) != before and not app.session.unlocks_gained.has(k):
			app.session.unlocks_gained.append(k)
	if not keys.is_empty() and app.unlocks_path != "":
		app.save_unlocks()


func _watchdog() -> void:
	var b: Battle = session.battle
	var now: int = Time.get_ticks_msec()
	if b.tick != _watch_tick or b.events.size() != _watch_events:
		_watch_tick = b.tick
		_watch_events = b.events.size()
		_watch_ms = now
	elif float(now - _watch_ms) / 1000.0 > WATCHDOG_SECONDS:
		printerr("autoplay: no change in the fight for %d s at tick %d" % [int(WATCHDOG_SECONDS), b.tick])
		_quit(3)
	if error_watch != null and error_watch.errors > 0:
		printerr("autoplay: script error: " + error_watch.first)
		_quit(2)


func _quit(code: int) -> void:
	if code == 0 and error_watch != null and error_watch.errors > 0:
		printerr("autoplay: %d error(s), first: %s" % [error_watch.errors, error_watch.first])
		code = 2
	if code == 0:
		var s: Dictionary = session.stats()
		print("autoplay: %s in %.1f s, HP lost %d, cards %d" % [s["outcome"], float(s["seconds"]), int(s["hp_lost"]), int(s["cards_played"])])
	quit_on_end = false
	get_tree().quit(code)
