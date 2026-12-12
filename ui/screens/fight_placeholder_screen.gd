extends MenuScreen
## PLACEHOLDER for the fight scene, which is not built yet. Lets the menu
## flow be walked end to end: win the fight (reward pick, Workshop), end the
## night (night summary), or pause (pause menu). Winning records the standard
## encounter's enemies as seen, so Codex unlocks can be tried out.

const ENCOUNTER_KEY: String = "encounter/standard"


func build() -> void:
	var c: VBoxContainer = layout("Fight %d (placeholder)" % (app.session.fight_number + 1), false)
	c.add_child(UiKit.label("PLACEHOLDER: the fight scene is not built yet. Use these buttons to walk the menu flow."))
	var win: Button = UiKit.button("Win fight", win_fight)
	win.name = "WinFight"
	c.add_child(win)
	for row: Array in [["NightWon", "Night won", end_night.bind(true)], ["NightLost", "Night lost", end_night.bind(false)], ["Pause", "Pause", open_pause]]:
		var b: Button = UiKit.button(str(row[1]), row[2])
		b.name = str(row[0])
		c.add_child(b)


func win_fight() -> void:
	var s: MenuSession = app.session
	s.fight_number += 1
	s.fights_won += 1
	s.renown_earned += 10
	s.stats["Damage"] = int(s.stats["Damage"]) + 100
	_record_sightings()
	app.push(&"reward_pick")


func end_night(won: bool) -> void:
	var s: MenuSession = app.session
	if won:
		s.fights_won += 1
		s.buildings_saved += 3
		s.renown_earned += 25
		_record_sightings()
	app.push(&"night_summary", {"won": won})


func _record_sightings() -> void:
	var enc: CodexEntry = app.codex.get_entry(ENCOUNTER_KEY)
	if enc == null:
		return
	var keys: PackedStringArray = PackedStringArray([ENCOUNTER_KEY])
	keys.append_array(enc.links.get("Enemies", PackedStringArray()))
	for k: String in keys:
		var before: UnlockState.State = app.codex.state_of(k)
		app.unlocks.record_sighting(k)
		if app.codex.state_of(k) != before and not app.session.unlocks_gained.has(k):
			app.session.unlocks_gained.append(k)
	app.save_unlocks()


func open_pause() -> void:
	app.push(&"pause_menu")


func on_pause_pressed() -> bool:
	open_pause()
	return true


## Esc in a fight opens the pause menu instead of leaving.
func handle_back() -> bool:
	open_pause()
	return true
