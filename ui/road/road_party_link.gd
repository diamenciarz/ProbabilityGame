class_name RoadPartyLink
extends Control
## A road beat in a party (onboarding.md 3, 4 and 8), on the walker's fight
## screen: sends the light spectate feed while anyone watches, tells the host
## when the walker pauses or plays, shows watchers' emotes at the top edge,
## away from the play area, and their heckles as bubbles over the voiced
## enemies (HeckleLayer). Emotes and heckles never reach the walker's Battle.

## Feed sends per second while watched.
const FEED_SECONDS: float = 0.5
## Input notes to the host at most this often (the idle rule).
const INPUT_SECONDS: float = 5.0

var app: MenuApp
var runner: RoadRunner
var shouts: VBoxContainer
## The fight screen's bubble layer; without one, heckles show at the edge.
var bubbles: HeckleLayer
var _feed_left: float = 0.0
var _input_left: float = 0.0
var _paused: bool = false
var _seen: int = 0
## Each shown line: [Label, seconds left].
var _lines: Array = []


func setup(p_app: MenuApp, p_runner: RoadRunner) -> void:
	app = p_app
	runner = p_runner
	name = "RoadPartyLink"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -420
	offset_top = 48
	shouts = VBoxContainer.new()
	shouts.name = "Shouts"
	shouts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shouts)
	app.lobby.emote_received.connect(_on_emote)
	app.lobby.heckle_received.connect(_on_heckle)
	_seen = runner.battle.events.size()


func _exit_tree() -> void:
	if app != null and is_instance_valid(app.lobby):
		if app.lobby.emote_received.is_connected(_on_emote):
			app.lobby.emote_received.disconnect(_on_emote)
		if app.lobby.heckle_received.is_connected(_on_heckle):
			app.lobby.heckle_received.disconnect(_on_heckle)


func _process(delta: float) -> void:
	if runner == null or app == null:
		return
	var b: Battle = runner.battle
	if b.clock.paused != _paused:
		_paused = b.clock.paused
		app.lobby.local_road_paused(_paused)
	_input_left -= delta
	for i: int in range(_seen, b.events.size()):
		var e: BattleEvent = b.events[i]
		if e.actor == runner.hero_id and e.type in [BattleEvent.Type.CARD_PLAYED, BattleEvent.Type.MOVED, BattleEvent.Type.CLASS_MOVE, BattleEvent.Type.FACE_SOCKETED, BattleEvent.Type.FACE_SPENT] and _input_left <= 0.0:
			_input_left = INPUT_SECONDS
			app.lobby.local_road_input()
	_seen = b.events.size()
	if bubbles != null and _muted() and not bubbles.bubbles.is_empty():
		bubbles.clear()
	_feed_left -= delta
	if _feed_left <= 0.0 and app.lobby.party.watchers_of(app.lobby.local_peer_id()) > 0:
		_feed_left = FEED_SECONDS
		app.lobby.local_feed(RoadFeed.build(runner))
	for i: int in range(_lines.size() - 1, -1, -1):
		_lines[i][1] = float(_lines[i][1]) - delta
		if float(_lines[i][1]) <= 0.0:
			(_lines[i][0] as Label).queue_free()
			_lines.remove_at(i)


func _muted() -> bool:
	var mine: PartyRoad.Row = app.lobby.party.row(app.lobby.local_peer_id())
	return mine != null and mine.mute_heckles


func _on_emote(from_peer: int, emote: String) -> void:
	var i: int = PartyRoad.EMOTES.find(emote)
	if i < 0 or (i >= PartyRoad.CHEERS and _muted()):
		return
	_show("%s: %s" % [_name(from_peer), PartyRoad.EMOTE_NAMES[i]], PartyRoad.EMOTE_SHOW_SECONDS)


func _on_heckle(from_peer: int, unit_id: int, text: String) -> void:
	if _muted():
		return
	if bubbles != null and bubbles.add(from_peer, unit_id, text, ring_of(from_peer), PartyRoad.HECKLE_SHOW_SECONDS):
		return
	var u: Unit = runner.battle.unit(unit_id)
	var who: String = u.enemy.display_name if u != null and u.enemy != null else "The canal"
	_show("%s (%s): \"%s\"" % [who, _name(from_peer), text], PartyRoad.HECKLE_SHOW_SECONDS)


## A player's ring colour, from their place in the lobby (art-audio guide 4.5).
func ring_of(peer: int) -> Color:
	var i: int = 0
	for p: LobbyState.Player in app.lobby.state.players:
		if p.peer_id == peer:
			return FightPalette.PLAYER_RINGS[i % FightPalette.PLAYER_RINGS.size()]
		i += 1
	return FightPalette.PLAYER_RINGS[0]


func _name(peer: int) -> String:
	return app.lobby.names_of([peer])[0]


func _show(text: String, seconds: float) -> void:
	var l: Label = UiKit.dim(text)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shouts.add_child(l)
	_lines.append([l, seconds])
