extends MenuScreen
## Win or lose screen after a fight: the outcome and the fight's stats
## (time, HP lost, cards played, Volleys). A Standard fight goes back to the
## menu; a fight in a night carries on to the reward pick (win) or the night
## summary (loss), with the same bookkeeping as the rest of the night.
##
## Args: stats (FightSession.stats()), quick (bool), class_name (String).

var won: bool = false


func build() -> void:
	var stats: Dictionary = args.get("stats", {})
	var outcome: String = str(stats.get("outcome", "loss"))
	won = outcome == "win"
	var title: String = "Victory" if won else ("Out of time" if outcome == "timeout" else "Defeat")
	var c: VBoxContainer = layout(title, false)
	var who: String = str(args.get("class_name", ""))
	c.add_child(UiKit.dim(("%s, standard fight" % who) if not who.is_empty() else "Standard fight"))
	var grid: GridContainer = GridContainer.new()
	grid.name = "Stats"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 48)
	c.add_child(grid)
	var secs: float = float(stats.get("seconds", 0.0))
	for row: Array in [
		["Time", "%d:%02d" % [int(secs) / 60, int(secs) % 60]],
		["HP lost", str(int(stats.get("hp_lost", 0)))],
		["Cards played", str(int(stats.get("cards_played", 0)))],
		["Volleys", str(int(stats.get("volleys", 0)))],
		["Damage dealt", str(int(stats.get("damage_dealt", 0)))],
		["Monsters defeated", str(int(stats.get("monsters_killed", 0)))],
	]:
		grid.add_child(UiKit.label(str(row[0])))
		var v: Label = UiKit.label(str(row[1]))
		v.name = str(row[0]).replace(" ", "")
		grid.add_child(v)
	_bookkeeping(stats)
	if bool(args.get("quick", true)):
		var b: Button = UiKit.button("Back to menu", func() -> void: app.to_title())
		b.name = "BackToMenu"
		footer.add_child(b)
		var again: Button = UiKit.button("Fight again", func() -> void:
			app.pop()
			app.push(&"fight"))
		again.name = "FightAgain"
		footer.add_child(again)
	else:
		var cont: Button = UiKit.button("Continue", _continue)
		cont.name = "Continue"
		footer.add_child(cont)


## Night totals the reward pick and night summary read.
func _bookkeeping(stats: Dictionary) -> void:
	var s: MenuSession = app.session
	s.stats["Damage"] = int(s.stats.get("Damage", 0)) + int(stats.get("damage_dealt", 0))
	s.stats["Volleys"] = int(s.stats.get("Volleys", 0)) + int(stats.get("volleys", 0))
	var r: Dictionary = stats.get("result", {})
	var rows: Array = r.get("heroes", [])
	if not rows.is_empty():
		s.stats["Answers"] = int(s.stats.get("Answers", 0)) + int((rows[0] as Dictionary).get("answers", 0))
	if won:
		s.fight_number += 1
		s.fights_won += 1
		s.renown_earned += 10


func _continue() -> void:
	if won:
		app.pop()
		app.push(&"reward_pick")
	else:
		app.pop()
		app.push(&"night_summary", {"won": false})
