extends MenuScreen
## The Tallow Reach chart. Nodes, blurbs and the current stop all come from
## the night's map resource. Begin enters whatever the run says is next.

var _summary: Label
var _list: VBoxContainer
var _begin: Button


func build() -> void:
	var title := "Campaign"
	var run: CampaignRun = app.session.campaign
	if run != null and run.content != null and run.content.night != null and run.content.night.map != null:
		title = run.content.night.map.display_name
	layout(title, false)
	_summary = UiKit.para("")
	content.add_child(_summary)
	_list = UiKit.vbox(8)
	content.add_child(UiKit.scroll(_list))
	_begin = UiKit.button("Begin", _begin_node)
	_begin.name = "Begin"
	footer.add_child(_begin)


func on_shown() -> void:
	_fill()
	focus_first()


func has_unsaved_choice() -> bool:
	return app.session.campaign != null


func _fill() -> void:
	UiKit.clear(_list)
	var run: CampaignRun = app.session.campaign
	if run == null or run.content == null or run.content.night == null or run.content.night.map == null:
		_summary.text = "No campaign map is loaded."
		_begin.disabled = true
		return
	var map: DistrictMapData = run.content.night.map
	_summary.text = map.summary
	for i: int in map.nodes.size():
		var node: MapNodeData = map.nodes[i]
		var state: String = "Later"
		if i < run.node_index:
			state = "Cleared"
		elif i == run.node_index:
			state = "Next"
		var text: String = "%s — %s" % [node.display_name, state]
		if node.building != "":
			text += " · " + node.building
		if state == "Next" and node.blurb != "":
			text += "\n" + node.blurb
		if state == "Next" and not node.tide_ids.is_empty() and run.content.night.tides != null:
			var tide_names: PackedStringArray = PackedStringArray()
			for tide_id: String in node.tide_ids:
				var tide: TideData = run.content.night.tides.tide(StringName(tide_id))
				tide_names.append(tide.display_name if tide != null else tide_id)
			text += "\nTides: " + ", ".join(tide_names)
		var line: Label = UiKit.label(text)
		line.name = "Node_" + String(node.id)
		_list.add_child(line)
	var current: MapNodeData = run.current_node()
	_begin.text = current.display_name if current != null else "Begin"
	_begin.disabled = run.phase != CampaignRun.Phase.MAP or current == null or not app.session.hosting
	if not app.session.hosting:
		_begin.tooltip_text = "The host begins the next fight"


func _begin_node() -> void:
	var run: CampaignRun = app.session.campaign
	if run == null or not app.session.hosting:
		return
	var next: CampaignRun.Phase = run.begin_from_map()
	if next == CampaignRun.Phase.APPROACH:
		app.push(&"story_intro", {"sequence": "approach"})
	elif next == CampaignRun.Phase.TIDE:
		app.push(&"deck_view")
	elif next == CampaignRun.Phase.OUTRO:
		app.push(&"story_intro", {"sequence": "outro"})
