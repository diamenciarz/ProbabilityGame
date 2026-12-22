class_name NetFlow
extends Node
## Keeps every client on the host's screen while a network game runs.
##
## The host's net lobby Start begins the game. From then on, whenever the
## host's top screen is one of `SCREENS`, the host sends that screen, its args
## and the run's state (`run_state`): the Night, the campaign run's phase and
## node, every hero's carried HP and the night totals with each fight's moment.
## A client copies the state into its own MenuSession and opens the same
## screen over its net lobby. Only
## the host decides: on a client the map, deck, result, story and summary
## screens wait for the host. A client's fight screen is closed by the host's
## result screen, and shows its own hero's numbers. Returning to the net lobby
## ends the game. The node path must match on every peer.

## Screens a client follows. Others (pause menu, Codex, settings) stay local.
const SCREENS: Array[StringName] = [&"story_intro", &"tallow_map", &"deck_view", &"fight", &"fight_result", &"night_summary", &"net_lobby", &"wave_preview", &"rest", &"bag_pool"]

## A client opened the host's screen.
signal followed(screen_id: StringName)

var app: MenuApp
## True from the host's Start until everyone is back in the net lobby.
var active: bool = false
## The last screen message sent (host) or applied (client): [screen, args, state].
var last: Array = []
var _queued: bool = false


## True while a network game runs on this machine (host or client).
func in_game() -> bool:
	return active and app != null and app.net != null and app.net.role != NetSession.Role.OFFLINE


## True on a client in a running game: its screens wait for the host.
func follows_host() -> bool:
	return in_game() and app.net.role == NetSession.Role.CLIENT


## Host: the game starts. Every client follows from the next screen on.
func begin() -> void:
	if app.net.role != NetSession.Role.HOST:
		return
	active = true
	last = []


## Back to the menus: nothing to follow.
func reset() -> void:
	active = false
	last = []
	_queued = false


## Host: the screen stack changed. Sends the top screen once this frame's
## navigation has settled.
func screen_changed() -> void:
	if not active or app == null or app.net == null or app.net.role != NetSession.Role.HOST or _queued:
		return
	_queued = true
	_publish.call_deferred()


func _publish() -> void:
	_queued = false
	if not active or app.net.role != NetSession.Role.HOST:
		return
	var top: MenuScreen = app.top()
	if top == null or not SCREENS.has(StringName(top.name)):
		return
	# A Road at Dusk beat is the walker's own solo fight (onboarding.md 8).
	if top is FightScreen and (top as FightScreen).road != null:
		return
	var msg: Array = [String(top.name), plain_args(top.args), run_state(app.session)]
	if msg == last:
		return
	last = msg
	if is_inside_tree() and not multiplayer.get_peers().is_empty():
		apply_flow.rpc(msg[0], msg[1], msg[2])
	if top.name == "net_lobby":
		active = false


## Host: a player was let into the roster during the game; show them where
## the party is.
func send_current(peer_id: int) -> void:
	if not active or last.is_empty() or app.net.role != NetSession.Role.HOST or not is_inside_tree():
		return
	if not multiplayer.get_peers().has(peer_id):
		return
	apply_flow.rpc_id(peer_id, last[0], last[1], last[2])


@rpc("any_peer", "call_remote", "reliable")
func apply_flow(screen: String, screen_args: Dictionary, state: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1 or app == null or app.net.role != NetSession.Role.CLIENT:
		return
	last = [screen, screen_args, state]
	active = screen != "net_lobby"
	apply_run_state(app.session, state, app)
	_follow(StringName(screen), screen_args)
	followed.emit(StringName(screen))


func _follow(screen: StringName, screen_args: Dictionary) -> void:
	# Each player walks their own Road at Dusk (and a later night's dusk
	# vignette) on this machine. A host screen change must not yank them off
	# it; `catch_up` opens the host's screen when the local walk ends.
	if screen != &"net_lobby" and local_road_active():
		return
	var top: MenuScreen = app.top()
	if top != null and top.name == String(screen):
		top.on_shown()
		return
	if screen == &"fight_result" and top is FightScreen:
		(top as FightScreen).finish()
		return
	app.return_to(&"net_lobby")
	if screen != &"net_lobby":
		app.push(screen, screen_args)


## True while this client is on a local road, a road beat, the pause menu over
## one, or a dusk vignette.
func local_road_active() -> bool:
	if app == null:
		return false
	var ids: PackedStringArray = app.stack_ids()
	if ids.has("road") or ids.has("dusk_vignette"):
		return true
	var top: MenuScreen = app.top()
	return top is FightScreen and (top as FightScreen).road != null


## Client: after a local road or dusk vignette, open the host's last screen.
func catch_up() -> void:
	if not follows_host() or last.is_empty() or local_road_active():
		return
	_follow(StringName(str(last[0])), last[1] if last[1] is Dictionary else {})


## Screen args that can cross the wire: plain values only.
static func plain_args(screen_args: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in screen_args:
		var v: Variant = screen_args[k]
		var t: int = typeof(v)
		if t == TYPE_OBJECT or t == TYPE_CALLABLE or t == TYPE_SIGNAL or t == TYPE_RID:
			continue
		out[str(k)] = v
	return out


## What a client needs to show the host's screens.
static func run_state(s: MenuSession) -> Dictionary:
	var out: Dictionary = {
		"night": s.night,
		"fathom": s.fathom,
		"quick": s.quick_fight,
		"hp": s.run_hp.to_dict(),
		"stats": s.stats.duplicate(),
		"fight_number": s.fight_number,
		"fights_won": s.fights_won,
		"buildings_saved": s.buildings_saved,
		"citizens_home": s.citizens_home,
		"moments": s.fight_moments.duplicate(true),
		"mode": int(s.mode),
		"long_night": s.long_night.to_dict() if s.long_night != null else {},
		"long_night_encounter": s.long_night_encounter.duplicate(true),
	}
	var run: CampaignRun = s.campaign
	if run != null:
		out["run"] = {
			"phase": int(run.phase),
			"node_index": run.node_index,
			"tide_index": run.tide_index,
			"fights_cleared": run.fights_cleared,
			"buildings_saved": run.buildings_saved,
			"approach_done": run.approach_done,
			"party_size": run.party_size,
			"skip_lessons": run.skip_lessons,
		}
	return out


## Client: takes the host's state. The campaign run is rebuilt from the Night's
## content when the client has none or has another Night's.
static func apply_run_state(s: MenuSession, state: Dictionary, p_app: MenuApp = null) -> void:
	s.hosting = false
	s.night = int(state.get("night", s.night))
	s.fathom = int(state.get("fathom", s.fathom))
	s.quick_fight = bool(state.get("quick", s.quick_fight))
	s.mode = int(state.get("mode", int(s.mode))) as MenuSession.Mode
	var ln: Variant = state.get("long_night", {})
	if ln is Dictionary and not (ln as Dictionary).is_empty():
		s.long_night = LongNightRun.from_dict(ln)
	elif int(state.get("mode", int(s.mode))) != int(MenuSession.Mode.ENDLESS):
		s.long_night = null
	var pack: Variant = state.get("long_night_encounter", {})
	if pack is Dictionary:
		s.long_night_encounter = (pack as Dictionary).duplicate(true)
	s.run_hp.from_dict(state.get("hp", {}))
	var stats: Variant = state.get("stats", {})
	if stats is Dictionary:
		s.stats = (stats as Dictionary).duplicate()
	s.fight_number = int(state.get("fight_number", s.fight_number))
	s.fights_won = int(state.get("fights_won", s.fights_won))
	s.buildings_saved = int(state.get("buildings_saved", s.buildings_saved))
	s.citizens_home = int(state.get("citizens_home", s.citizens_home))
	var moments: Variant = state.get("moments", [])
	if moments is Array:
		s.fight_moments.clear()
		for m: Variant in moments:
			if m is Dictionary:
				s.fight_moments.append((m as Dictionary).duplicate())
	var r: Variant = state.get("run", null)
	if not r is Dictionary:
		s.campaign = null
	else:
		var d: Dictionary = r
		if s.campaign == null or _night_of(s.campaign) != s.night:
			var content: NightContent = _content_for(s.night, p_app)
			s.campaign = CampaignRun.start(content, SimRng.new(1)) if content != null else null
			if s.campaign != null:
				s.campaign.set_meta(&"night", s.night)
		if s.campaign != null:
			s.campaign.phase = int(d.get("phase", 0)) as CampaignRun.Phase
			s.campaign.node_index = int(d.get("node_index", 0))
			s.campaign.tide_index = int(d.get("tide_index", 0))
			s.campaign.fights_cleared = int(d.get("fights_cleared", 0))
			s.campaign.buildings_saved = int(d.get("buildings_saved", 0))
			s.campaign.approach_done = bool(d.get("approach_done", false))
			s.campaign.party_size = int(d.get("party_size", 1))
			s.campaign.skip_lessons = bool(d.get("skip_lessons", false))
	if p_app != null and s.run_deck == null:
		var me: LobbyState.Player = p_app.lobby.local_player()
		if me != null and me.class_id != &"":
			var kit: ClassData = _class_data(me.class_id)
			if kit != null:
				if p_app.lobby.campaign != null:
					kit = p_app.lobby.campaign.kit_for(kit)
				s.chosen_class = kit
				s.run_deck = RunDeck.from_class(kit, p_app.rules)


static func _night_of(run: CampaignRun) -> int:
	return int(run.get_meta(&"night", -1)) if run != null else -1


static func _content_for(night: int, p_app: MenuApp) -> NightContent:
	var nights: NightList = null
	if p_app != null and p_app.lobby.campaign != null:
		nights = p_app.lobby.campaign.nights
	if nights == null:
		nights = NightList.load_default()
	var entry: NightList.Entry = nights.entry(night) if nights != null else null
	if entry == null or not entry.has_content():
		return null
	return NightContent.load_night(entry.resource_path)


static func _class_data(class_id: StringName) -> ClassData:
	for c: ClassData in FightRunner.class_registry():
		if c.id == class_id:
			return c
	return null
