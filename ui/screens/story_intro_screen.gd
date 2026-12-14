extends MenuScreen
## Story panels for a campaign night. Night 1 reads its panels from the
## night's StorySequenceData (intro, boss approach, outro). Other nights keep
## the placeholder until they have a sequence of their own. Skip and Back
## both leave the sequence. Each panel shows its painting from AssetLookup;
## when the file is missing, the picture's description stands in for it.
## A timed panel (StoryPanelData.seconds) moves its camera slowly and turns
## to the next by itself; Continue turns it early. A sequence with a music
## cue (AssetLookup.story_music) plays it from the first panel and fades it
## out when the sequence ends.

const MUSIC_FADE: float = 1.0

var _sequence: StorySequenceData
var _which: String = ""
var _index: int = 0
var _done: bool = false
var _picture: Label
var _caption: Label
var _count: Label
var _art: AspectRatioContainer
var _image: TextureRect
var _stage: Control
## Holds the painting and the party's poses; the camera moves and scales it.
var _canvas: Control
var _elapsed: float = 0.0
var _music: AudioStreamPlayer
## Timed panels turn by themselves (tests switch this off).
var auto_advance: bool = true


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
	_art = AspectRatioContainer.new()
	_art.name = "PanelArt"
	_art.ratio = 16.0 / 9.0
	_art.custom_minimum_size = Vector2(0, 420)
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.clip_contents = true
	_stage.resized.connect(_place_party)
	_art.add_child(_stage)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_canvas)
	_image = TextureRect.new()
	_image.name = "PanelImage"
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_SCALE
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(_image)
	c.add_child(_art)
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
	_start_music()
	_show_panel()


func _process(delta: float) -> void:
	if _sequence == null or _canvas == null or _done:
		return
	_elapsed += delta
	var panel: StoryPanelData = _sequence.panels[_index]
	_apply_camera(panel)
	if auto_advance and panel.seconds > 0.0 and _elapsed >= panel.seconds:
		_advance()


## The panel's slow pan or zoom at the current time.
func _apply_camera(panel: StoryPanelData) -> void:
	var t: float = _elapsed / panel.seconds if panel.seconds > 0.0 else 0.0
	var cam: Dictionary = panel.camera(t, _stage.size)
	_canvas.size = _stage.size
	_canvas.scale = Vector2.ONE * float(cam["zoom"])
	_canvas.position = cam["offset"]


func _start_music() -> void:
	var stream: AudioStream = AssetLookup.story_music(_sequence.id)
	if stream == null:
		return
	_music = AudioStreamPlayer.new()
	_music.name = "StoryMusic"
	_music.bus = &"Music"
	_music.stream = stream
	add_child(_music)
	_music.play()


func _stop_music() -> void:
	if _music == null or not _music.playing:
		return
	var tw: Tween = _music.create_tween()
	tw.tween_property(_music, "volume_db", -60.0, MUSIC_FADE)
	tw.tween_callback(_music.stop)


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
	var tex: Texture2D = AssetLookup.story_panel(_sequence.id, _index, panel.art)
	_image.texture = tex
	_art.visible = tex != null
	_picture.visible = tex == null
	_elapsed = 0.0
	_apply_camera(panel)
	_show_party(AssetLookup.story_panel_path(_sequence.id, _index, panel.art).contains(AssetLookup.BRIDGE_PANEL))


func _advance() -> void:
	if _index + 1 >= _sequence.panels.size():
		_finish()
		return
	_index += 1
	_show_panel()


func _finish() -> void:
	if _done:
		return
	# A client in a network game stays on the last panel until the host moves on.
	if app.net_flow.follows_host():
		_index = _sequence.panels.size() - 1 if _sequence != null else _index
		if _sequence != null:
			_show_panel()
		_count.text = "Waiting for the host"
		_done = true
		return
	_done = true
	_stop_music()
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


func _party_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for p: Dictionary in app.session.players:
		var id := StringName(str(p.get("class_id", "")))
		if id != &"" and not ids.has(id):
			ids.append(id)
	if ids.is_empty() and app.session.chosen_class != null:
		ids.append(app.session.chosen_class.id)
	return ids


## The bridge panel stands each party member's class pose on it. A class
## without a pose is left off; the bridge itself still shows.
func _show_party(on: bool) -> void:
	for child: Node in _canvas.get_children():
		if child.name.begins_with("Pose_"):
			child.queue_free()
	if not on:
		return
	var ids: Array[StringName] = _party_ids()
	var n: int = mini(ids.size(), AssetLookup.BRIDGE_SLOTS.size())
	var first: int = (AssetLookup.BRIDGE_SLOTS.size() - n) / 2  # a smaller party stands in the middle
	for i: int in n:
		var tex: Texture2D = AssetLookup.class_pose(ids[i])
		if tex == null:
			continue
		var pose := TextureRect.new()
		pose.name = "Pose_%s" % ids[i]
		pose.texture = tex
		pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pose.stretch_mode = TextureRect.STRETCH_SCALE
		pose.set_meta(&"slot", first + i)
		_canvas.add_child(pose)
	_place_party()


func _place_party() -> void:
	var k: float = _stage.size.x / 1920.0
	for child: Node in _canvas.get_children():
		var pose := child as TextureRect
		if pose == null or not pose.has_meta(&"slot"):
			continue
		var s: float = AssetLookup.BRIDGE_POSE_SCALE * k
		var feet: Vector2 = AssetLookup.BRIDGE_SLOTS[int(pose.get_meta(&"slot"))] * k
		pose.size = pose.texture.get_size() * s
		pose.position = feet - AssetLookup.POSE_FEET * s
