class_name RoadAutoplay
extends FightAutoplay
## The road smoke's player: the batch bot, plus the few beat goals the bot
## would never go for on its own. While a beat's `spots` goal is open it
## walks to the next work spot; while `covers` or `charges` is open it taps a
## Ward or Force face for its basic use. Everything goes through the fight
## screen's input, like FightAutoplay.

var runner: RoadRunner


func _init(p_screen: FightScreen, p_bot: BotPolicy) -> void:
	super(p_screen, p_bot)
	runner = p_screen.road


func act() -> void:
	if runner != null and runner.running() and _goal_step():
		return
	super.act()


## One goal-driven action, or false to leave the tick to the bot.
func _goal_step() -> bool:
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	if u == null or not u.active():
		return false
	for g: RoadGoalData in runner.beat.win:
		if runner.count(g) >= g.at_least:
			continue
		match g.counter:
			&"spots":
				return _walk_to_spot(b, u)
			&"covers":
				if _tap(u, Face.WARD):
					return true
			&"charges":
				if _tap(u, Face.FORCE):
					return true
	return false


func _tap(u: Unit, symbol: StringName) -> bool:
	for f: Face in u.hero.tray:
		if f.has(symbol) and not f.has(Face.MOTION):
			screen.press_face(f.uid, false)
			return true
	return false


func _walk_to_spot(b: Battle, u: Unit) -> bool:
	var goal: Vector2i = Vector2i.ZERO
	var best: int = 1000
	for s: Vector2i in runner.beat.spots:
		var d: int = HexCoord.distance_v(s, u.hex)
		if d > 1 and d < best and not _visited(s):
			best = d
			goal = s
	if best == 1000:
		return false
	var mo: MoveOption = b.move_option(u)
	if not mo.reason.is_empty() or mo.destinations.is_empty():
		return true
	var pick: Vector2i = mo.destinations[0]
	for h: Vector2i in mo.destinations:
		if HexCoord.distance_v(h, goal) < HexCoord.distance_v(pick, goal):
			pick = h
	if HexCoord.distance_v(pick, goal) >= HexCoord.distance_v(u.hex, goal):
		return true
	screen.press_move()
	if screen.mode == FightScreen.Mode.MOVE:
		screen.click_hex(pick)
	if screen.mode != FightScreen.Mode.IDLE:
		screen.cancel()
	return true


func _visited(s: Vector2i) -> bool:
	return runner.visited_spot(s)
