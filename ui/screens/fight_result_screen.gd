extends MenuScreen
## Win or lose screen after a fight: the outcome and the fight's stats
## (time, HP lost, cards played). A Standard fight goes back to the
## menu; a fight in a night carries on to the next fight (win) or the night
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
		["Damage dealt", str(int(stats.get("damage_dealt", 0)))],
		["Monsters defeated", str(int(stats.get("monsters_killed", 0)))],
	]:
		grid.add_child(UiKit.label(str(row[0])))
		var v: Label = UiKit.label(str(row[1]))
		v.name = str(row[0]).replace(" ", "")
		grid.add_child(v)
	_bookkeeping(stats)
	if app.net_flow.follows_host():
		# A client in a network game: the host continues for everyone.
		var wait: Label = UiKit.dim("Waiting for the host to continue")
		wait.name = "WaitingForHost"
		footer.add_child(wait)
		return
	if bool(args.get("quick", true)) and app.net_flow.in_game():
		var lobby_button: Button = UiKit.button("Back to lobby", func() -> void:
			app.lobby.end_fight(won)
			app.return_to(&"net_lobby"))
		lobby_button.name = "BackToLobby"
		footer.add_child(lobby_button)
		var again_net: Button = UiKit.button("Fight again", func() -> void:
			app.lobby.end_fight(won)
			app.pop()
			app.push(&"fight"))
		again_net.name = "FightAgain"
		footer.add_child(again_net)
	elif bool(args.get("quick", true)):
		var b: Button = UiKit.button("Back to menu", func() -> void: app.to_title())
		b.name = "BackToMenu"
		footer.add_child(b)
		var again: Button = UiKit.button("Fight again", func() -> void:
			app.pop()
			app.push(&"fight"))
		again.name = "FightAgain"
		footer.add_child(again)
	else:
		if app.session.campaign != null and not won:
			var retry: Button = UiKit.button("Retry", _retry)
			retry.name = "Retry"
			footer.add_child(retry)
		var cont: Button = UiKit.button("Continue", _continue)
		cont.name = "Continue"
		footer.add_child(cont)


## Night totals the night summary reads.
func _bookkeeping(stats: Dictionary) -> void:
	var s: MenuSession = app.session
	s.stats["Damage"] = int(s.stats.get("Damage", 0)) + int(stats.get("damage_dealt", 0))
	var r: Dictionary = stats.get("result", {})
	var rows: Array = r.get("heroes", [])
	if won:
		s.run_hp.after_fight(rows, app.rules)
	if not rows.is_empty():
		s.stats["Answers"] = int(s.stats.get("Answers", 0)) + int((rows[0] as Dictionary).get("answers", 0))
	# A campaign night counts a cleared fight node, not each tide. The run
	# updates those totals when the tide that ends the node is won.
	if s.campaign != null:
		return
	if won:
		s.fight_number += 1
		s.fights_won += 1


func _continue() -> void:
	var run: CampaignRun = app.session.campaign
	if run != null:
		if won:
			run.on_tide_cleared()
			_sync_campaign(run)
			app.record_fight(run, true)
			_after_campaign_win(run.phase)
		else:
			app.record_fight(run, false)
			run.abandon()
			app.pop()
			app.push(&"night_summary", {"won": false})
		return
	if app.net != null and app.net.role == NetSession.Role.HOST:
		app.lobby.end_fight(won)
	if won:
		app.return_to(&"deck_view")
	else:
		app.pop()
		app.push(&"night_summary", {"won": false})


func _retry() -> void:
	var run: CampaignRun = app.session.campaign
	if run == null or not app.session.hosting:
		return
	run.retry()
	app.pop()
	app.push(&"fight")


func _sync_campaign(run: CampaignRun) -> void:
	var s: MenuSession = app.session
	s.fights_won = run.fights_cleared
	s.fight_number = run.fights_cleared
	s.buildings_saved = run.buildings_saved


func _after_campaign_win(next: CampaignRun.Phase) -> void:
	if next == CampaignRun.Phase.TIDE:
		app.pop()
		return
	if next == CampaignRun.Phase.MAP:
		app.return_to(&"tallow_map")
		return
	if next == CampaignRun.Phase.OUTRO:
		app.pop()
		app.push(&"story_intro", {"sequence": "outro"})
		return
	app.pop()
	app.push(&"night_summary", {"won": true})
