extends MenuScreen
## Story panels for a campaign night. Night 1 reads its panels from the
## night's StorySequenceData (intro, boss approach, outro). Other nights keep
## the placeholder until they have a sequence of their own. Skip and Back
## both leave the sequence.

var _sequence: StorySequenceData
var _which: String = ""
var _index: int = 0
var _done: bool = false
var _picture: Label
var _caption: Label
var _count: Label


func build() -> void:
	_which = str(args.get("sequence", ""))
	_sequence = _sequence_from_args()
	if _sequence == null or _sequence.panels.is_empty():
		_build_placeholder()
		return
	var title: String = _sequence.display_name if _sequence.display_name != "" else "Story"
	var c: VBoxContainer = layout(title, false)
	_count = UiKit.dim("")
	_count.name = "PanelCount"
	c.add_child(_count)
	_picture = UiKit.para("")
	_picture.name = "Picture"
	c.add_child(_picture)
	_caption = UiKit.para("")
	_caption.name = "Caption"
	c.add_child(_caption)
	if _which == "intro":
		var party: Label = UiKit.dim(_party_line())
		party.name = "Party"
		c.add_child(party)
	var skip: Button = UiKit.button("Skip", _finish)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Continue", _advance))
	_show_panel()


func handle_back() -> bool:
	if _sequence != null:
		_finish()
		return true
	return false


func _sequence_from_args() -> StorySequenceData:
	var run: CampaignRun = app.session.campaign
	if run == null or _which == "":
		return null
	return run.sequence_named(_which)


func _build_placeholder() -> void:
	var night: int = int(args.get("night", 1))
	var c: VBoxContainer = layout("Night %d" % night)
	c.add_child(UiKit.para("The Bell tolls over Lockhaven and the canals stir. Placeholder intro for night %d; story text arrives with the campaign." % night))
	var skip: Button = UiKit.button("Skip", _placeholder_continue)
	skip.name = "Skip"
	footer.add_child(skip)
	footer.add_child(UiKit.button("Continue", _placeholder_continue))


func _placeholder_continue() -> void:
	app.session.start_lobby(app.settings.get_string("network", "player_name"))
	app.push(&"lobby")


func _show_panel() -> void:
	var panel: StoryPanelData = _sequence.panels[_index]
	_count.text = "Panel %d of %d" % [_index + 1, _sequence.panels.size()]
	_picture.text = panel.picture
	_caption.text = panel.caption


func _advance() -> void:
	if _index + 1 >= _sequence.panels.size():
		_finish()
		return
	_index += 1
	_show_panel()


func _finish() -> void:
	if _done:
		return
	_done = true
	var run: CampaignRun = app.session.campaign
	if run == null:
		_placeholder_continue()
		return
	if _which == "outro":
		run.finish_outro()
		app.pop()
		app.push(&"night_summary", {"won": true})
		return
	if _which == "approach":
		run.finish_approach()
		app.pop()
		app.push(&"deck_view")
		return
	run.finish_intro()
	app.pop()
	app.push(&"tallow_map")


func _party_line() -> String:
	var names: PackedStringArray = PackedStringArray()
	for p: Dictionary in app.session.players:
		var id := StringName(str(p.get("class_id", "")))
		if id == &"" or app.codex == null:
			continue
		var cls: ClassData = app.codex.find_class(id)
		if cls != null:
			names.append(cls.display_name)
	if names.is_empty() and app.session.chosen_class != null:
		names.append(app.session.chosen_class.display_name)
	if names.is_empty():
		return ""
	return "On the bridge: " + ", ".join(names)
