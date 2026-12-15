class_name PartyStrip
extends PanelContainer
## The party strip (onboarding.md 3.2): a thin strip along the top edge of
## every screen while the party is on its roads, one chip per player: name,
## hero, one pip per beat (filled when done, ◐ for the current one) and a
## state. It never shows timers. On the walker's own fight screen it collapses
## to icons while an intent is live within 2 hexes of their hero. An arrived
## player clicks a chip to watch that player; the host sees Start without on
## a chip once that player may be left behind (onboarding.md 3.3).

const COLLAPSE_HEXES: int = 2

var app: MenuApp
var chips: HBoxContainer
## The rows last drawn, so the strip rebuilds only when something changed.
var _drawn: String = ""


func setup(p_app: MenuApp) -> void:
	app = p_app
	name = "PartyStrip"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 30
	mouse_filter = Control.MOUSE_FILTER_PASS
	chips = HBoxContainer.new()
	chips.name = "Chips"
	chips.add_theme_constant_override("separation", 12)
	add_child(chips)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = app != null and app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null and app.lobby.party.active()
	visible = on
	if not on:
		return
	var collapsed: bool = collapsed_now()
	var key: String = JSON.stringify(app.lobby.party.snapshot()) + str(collapsed) + str(_offers())
	if key == _drawn:
		return
	_drawn = key
	UiKit.clear(chips)
	for r: PartyRoad.Row in app.lobby.party.rows:
		chips.add_child(_chip(r, collapsed))


## True on the local walker's fight screen while a live intent is within 2
## hexes of their hero.
func collapsed_now() -> bool:
	var top: MenuScreen = app.top()
	if not (top is FightScreen) or (top as FightScreen).road == null:
		return false
	var r: RoadRunner = (top as FightScreen).road
	var me: Unit = r.hero()
	if me == null:
		return false
	for it: Intent in r.battle.intents:
		if r.battle.hostile(it):
			for h: Vector2i in r.battle.intent_hexes(it):
				if HexCoord.distance_v(h, me.hex) <= COLLAPSE_HEXES:
					return true
	return false


## The text of one chip (pure, for tests).
static func chip_text(name: String, hero: String, r: PartyRoad.Row, eyes: int, watched_name: String, collapsed: bool) -> String:
	var pips: String = ""
	for i: int in r.beats:
		pips += "●" if i < r.done else ("◐" if i + 1 == r.current else "○")
	if collapsed:
		return "%s %s" % [name.left(1), pips]
	var state: String = PartyRoad.STATE_NAMES[r.state]
	if r.state == PartyRoad.State.WATCHING:
		state = "Watching %s" % watched_name
	var text: String = "%s · %s" % [name, hero]
	if pips != "":
		text += " · " + pips
	text += " · " + state
	if eyes > 0:
		text += " · 👁 %d" % eyes
	return text


func _offers() -> Array[int]:
	var out: Array[int] = []
	if app.net.role != NetSession.Role.HOST:
		return out
	for r: PartyRoad.Row in app.lobby.party.rows:
		if app.lobby.party.can_start_without(r.peer_id, app.lobby.now()):
			out.append(r.peer_id)
	return out


func _chip(r: PartyRoad.Row, collapsed: bool) -> Control:
	var box: HBoxContainer = HBoxContainer.new()
	box.name = "Chip%d" % r.peer_id
	var row: LobbyState.Player = app.lobby.state.find(r.peer_id)
	var name: String = row.display_name if row != null else app.lobby.names_of([r.peer_id])[0]
	var hero: String = ""
	if row != null and app.codex != null:
		var cls: ClassData = app.codex.find_class(row.class_id)
		hero = cls.display_name if cls != null else String(row.class_id)
	var watched: String = app.lobby.names_of([r.watching])[0] if r.watching != 0 else ""
	var b: Button = UiKit.button(chip_text(name, hero, r, app.lobby.party.watchers_of(r.peer_id), watched, collapsed), func() -> void: _watch(r.peer_id))
	b.name = "Watch"
	b.flat = true
	box.add_child(b)
	if not collapsed and _offers().has(r.peer_id):
		var sw: Button = UiKit.button("Start without %s" % name, func() -> void:
			app.ask_confirm("Start the night without %s? They keep their road and join between fights." % name, func() -> void: app.lobby.start_without(r.peer_id)))
		sw.name = "StartWithout"
		box.add_child(sw)
	return box


func _watch(peer: int) -> void:
	var me: int = app.lobby.local_peer_id()
	if peer == me:
		app.lobby.local_watch(0)
	else:
		app.lobby.local_watch(peer)
