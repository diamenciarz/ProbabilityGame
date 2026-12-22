extends MenuScreen
## Win or lose screen after a fight: the outcome and the fight's stats
## (time, HP lost, cards played). A Standard fight goes back to the
## menu; a fight in a night carries on to the next fight (win) or the night
## summary (loss), with the same bookkeeping as the rest of the night.
##
## A lost campaign fight fails the Night, and this is the retry screen
## (core rules 12.3, docs/campaign/first-night.md 3.2): the failure unlocks
## the Easings in the campaign save, the host may switch on Steady Clock or
## Gentle Fire, and Retry starts the Night again from its first fight at full
## HP. Continue ends the Night at the night summary.
##
## Args: stats (FightSession.stats()), quick (bool), class_name (String).

## The Easings the retry screen offers, in order.
const RETRY_EASINGS: Array[StringName] = [&"steady_clock", &"gentle_fire"]

var won: bool = false
## Retry screen toggles by Easing id (empty when this is not a retry screen).
var easing_toggles: Dictionary[StringName, CheckButton] = {}


func build() -> void:
	var stats: Dictionary = args.get("stats", {})
	var outcome: String = str(stats.get("outcome", "loss"))
	won = outcome == "win"
	var title: String = "Victory" if won else ("Out of time" if outcome == "timeout" else "Defeat")
	var c: VBoxContainer = layout(title, false)
	dress_screen_art(AssetLookup.outcome_backdrop(won), AssetLookup.outcome_banner(won))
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
			_retry_offer(c)
			var retry: Button = UiKit.button("Retry", _retry)
			retry.name = "Retry"
			retry.disabled = not app.session.hosting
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
	if s.long_night != null:
		s.fight_number = s.long_night.wave
		if won:
			s.fights_won = s.long_night.wave
	if not rows.is_empty():
		s.stats["Answers"] = int(s.stats.get("Answers", 0)) + int((rows[0] as Dictionary).get("answers", 0))
	if won:
		s.citizens_home += int(stats.get("citizens", 0))
		var node: MapNodeData = s.campaign.current_node() if s.campaign != null else null
		var fight_name: String = node.display_name if node != null else "Fight %d" % (s.fight_number + 1)
		s.fight_moments.append({"fight": fight_name, "moment": str(stats.get("moment", ""))})
	# A campaign night counts a cleared fight node, not each tide. The run
	# updates those totals when the tide that ends the node is won.
	if s.campaign != null:
		return
	if s.long_night != null:
		return
	if won:
		s.fight_number += 1
		s.fights_won += 1


func _continue_long_night(night: LongNightRun, stats: Dictionary) -> void:
	var s: MenuSession = app.session
	var result: Dictionary = stats.get("result", {})
	var events: Array = stats.get("events", [])
	if won:
		night.phase = LongNightRun.Phase.FIGHT
		night.on_wave_won(result, events, stats, s.save)
		s.fights_won = night.waves_cleared
		if s.save != null and s.hosting:
			s.save.long_night = night.to_dict()
			if s.campaign_slot >= 0:
				s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
		app.pop()
		if night.phase == LongNightRun.Phase.REST:
			app.push(&"rest")
		else:
			app.push(&"wave_preview")
		return
	night.phase = LongNightRun.Phase.FIGHT
	night.on_wave_lost()
	app.pop()
	app.push(&"story_intro", {"sequence": "long_night_end"})


func _continue() -> void:
	var night: LongNightRun = app.session.long_night
	if night != null:
		_continue_long_night(night, args.get("stats", {}))
		return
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


## The Night failed: it is recorded (the first failure unlocks the Easings),
## and the screen offers Steady Clock and Gentle Fire for the retry.
func _retry_offer(c: VBoxContainer) -> void:
	var s: MenuSession = app.session
	var run: CampaignRun = s.campaign
	run.on_tide_lost()
	var first: bool = false
	if s.save != null and s.hosting:
		first = not s.save.easings_unlocked
		s.save.record_failure()
		app.autosave_campaign()
	var total: int = 0
	if run.content != null and run.content.night != null and run.content.night.map != null:
		total = run.content.night.map.nodes.size()
	c.add_child(UiKit.header("Night failed"))
	c.add_child(UiKit.para("The party won %d of %d fights. Retry starts the Night again from its first fight, at full HP." % [run.fights_cleared, total]))
	if s.save != null and not s.save.easings_unlocked:
		return
	if first:
		var note: Label = UiKit.dim("The Easings are now unlocked. The host can also switch them on in the lobby.")
		note.name = "EasingsUnlocked"
		c.add_child(note)
	c.add_child(UiKit.header("Easings for the retry"))
	for id: StringName in RETRY_EASINGS:
		var m: ModifierData = _modifier(id)
		if m == null:
			continue
		var line: String = "%s: %s" % [m.display_name, easing_text(m)]
		var cb: CheckButton = UiKit.check_row(c, line, s.easings.has(id), _set_easing.bind(id))
		cb.name = "Easing_" + String(id)
		cb.disabled = not s.hosting
		UiKit.tag_codex(cb, "modifier/" + id, app)
		easing_toggles[id] = cb


## One plain line from the Easing's own numbers (core rules 12.3).
static func easing_text(m: ModifierData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if m.game_speed_percent != 100:
		parts.append("the whole game runs at %d%% speed" % m.game_speed_percent)
	if m.friendly_damage_percent != 100:
		var dmg: String = "half" if m.friendly_damage_percent == 50 else "%d%%" % m.friendly_damage_percent
		parts.append("hero cards deal %s damage to allies" % dmg)
	if m.no_harmful_ally_status:
		parts.append("and apply no harmful status to them" if m.friendly_damage_percent != 100 else "hero cards apply no harmful status to allies")
	return " ".join(parts) if not parts.is_empty() else "gentler"


func _modifier(id: StringName) -> ModifierData:
	for m: ModifierData in app.codex.modifiers:
		if m.id == id:
			return m
	return null


func _set_easing(on: bool, id: StringName) -> void:
	var list: Array[StringName] = app.session.easings
	if on and not list.has(id):
		list.append(id)
	elif not on:
		list.erase(id)


## Starts the Night again from its first fight at full HP, with the Easings
## chosen here. The campaign save stands at the first fight.
func _retry() -> void:
	var s: MenuSession = app.session
	var run: CampaignRun = s.campaign
	if run == null or not s.hosting:
		return
	run.restart_night()
	s.reset_night_totals()
	if s.save != null:
		s.save.set_position(s.night, run.node_index, run.fights_cleared)
		s.save.set_difficulty(s.fathom, s.omens, s.easings)
		app.autosave_campaign()
	if app.stack_ids().has("tallow_map"):
		app.return_to(&"tallow_map")
	else:
		app.pop()
		app.push(&"tallow_map")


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
