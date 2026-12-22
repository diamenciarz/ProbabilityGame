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
##
## A sequence with a road break (StorySequenceData.road_before_panel) sends
## the local player down their Road at Dusk before that panel when their hero
## has a road to walk (onboarding.md 3.1); Skip does not skip the road.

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
## The local player's road has been walked (or was not needed) this sequence.
var road_walked: bool = false
## Host of a network game: on the last panel until every player has arrived
## from their road (onboarding.md 3.3).
var _waiting_for_party: bool = false
## Seconds left of the party together at the meeting spot (onboarding.md
## 3.3) before the night begins; below 0 when it is not playing.
var _together_left: float = -1.0
var _together_done: bool = false


func build() -> void:
	_which = str(args.get("sequence", ""))
	_sequence = _sequence_from_args()
	var dusk: Variant = dusk_heroes()
	if dusk != null:
		_open_dusk.call_deferred(dusk)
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
	# The host waits for this player from the start, so a host who skips ahead
	# cannot begin the night before this player has walked.
	if _sequence.road_before_panel >= 0:
		var legs: Array[RoadBook.Leg] = _road_legs()
		if not legs.is_empty():
			_report_road(true)
		if _networked():
			app.lobby.local_road_start(RoadBook.plan_beats(legs))


func _process(delta: float) -> void:
	if _sequence == null or _canvas == null or _done or app.top() != self:
		return
	if _together_left >= 0.0:
		_together_left -= delta
		if _together_left < 0.0:
			_finish()
		return
	if _waiting_for_party:
		var walking: PackedStringArray = _party_walking()
		if walking.is_empty():
			_waiting_for_party = false
			_start_together()
		else:
			_count.text = PartyRoad.waiting_text(walking)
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


## A sequence with its own cue owns the music; one without keeps the menu track.
func music_mode() -> StringName:
	if _sequence != null and AssetLookup.story_music(_sequence.id) != null:
		return MusicController.OWN
	return MusicController.MENU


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


## The night this story belongs to.
func night() -> int:
	return int(args.get("night", app.session.night))


## The heroes who get a shot in the dusk vignette before this intro
## (onboarding.md 5), or null when no vignette plays: only a night's intro
## (or its placeholder) from Night 2 on, when the night has a DuskVignetteData.
## The local hero walks their road instead when they have one to walk.
func dusk_heroes() -> Variant:
	if night() < 2 or not (_which == "intro" or _which == "") or DuskVignetteData.for_night(night()) == null:
		return null
	var ids: Array[StringName] = _party_ids()
	var mine: ClassData = _local_class()
	if mine != null and not _road_legs().is_empty():
		ids.erase(mine.id)
	return ids


## Opens the dusk vignette over this intro, once it is on top (a frame after
## it was pushed); not when the intro has already closed.
func _open_dusk(heroes: Array[StringName]) -> void:
	if is_inside_tree() and app.top() == self:
		app.push(&"dusk_vignette", {"night": night(), "heroes": heroes})


func _sequence_from_args() -> StorySequenceData:
	if _which == "long_night" or _which == "long_night_end":
		return _long_night_sequence(_which == "long_night_end")
	var run: CampaignRun = app.session.campaign
	if run == null or _which == "":
		return null
	return run.sequence_named(_which)


func _long_night_sequence(ending: bool) -> StorySequenceData:
	var seq := StorySequenceData.new()
	seq.id = &"long_night_end" if ending else &"long_night"
	seq.display_name = "The Long Night"
	var panel := StoryPanelData.new()
	if ending:
		var run: LongNightRun = app.session.long_night
		var wave: int = run.waves_cleared if run != null else app.session.fights_won
		var district: String = run.ended_district if run != null and run.ended_district != "" else "the quay"
		panel.caption = "The night ended on wave %d in %s." % [maxi(wave, 1), district]
		panel.picture = "The Bell falters and the tide takes the quay."
	else:
		panel.caption = "Keep the Bell ringing until dawn."
		panel.picture = "The party stands the Long Night on the quay."
	seq.panels = [panel]
	return seq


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


func _start_long_night() -> void:
	var s: MenuSession = app.session
	if s.long_night == null:
		var unlocked: PackedInt32Array = LongNightGenerator.unlocked_nights(s.save)
		var seed: int = s.fight_seed if s.fight_seed >= 0 else (s.save.rng_seed if s.save != null and s.save.rng_seed != 0 else randi())
		if s.save != null and s.save.rng_seed == 0:
			s.save.rng_seed = seed if seed != 0 else 1
		var sights: Dictionary = {}
		for key: Variant in app.unlocks.sightings:
			var k: String = str(key)
			sights[k.trim_prefix("enemy/")] = int(app.unlocks.sightings[key])
		s.long_night = LongNightRun.start(maxi(s.players.size(), 1), s.fathom, seed, unlocked, sights)
	s.long_night.finish_intro()
	s.quick_fight = false
	s.campaign = null
	if s.save != null and s.hosting:
		s.save.long_night = s.long_night.to_dict()
		s.save.fathom = s.fathom
		if s.campaign_slot >= 0:
			s.save.save_to(CampaignSave.slot_path(s.campaign_slot))
	app.pop()
	app.push(&"wave_preview")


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
	if _index + 1 == _sequence.road_before_panel and _walk_road(_advance):
		return
	_index += 1
	_show_panel()


## In a network game, tells the host this player is walking (or has arrived).
func _report_road(walking: bool) -> void:
	if app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null:
		app.lobby.set_local_on_road(walking)


func _networked() -> bool:
	return app.net != null and app.net.role != NetSession.Role.OFFLINE and app.lobby != null


## Host: players still on their road (walking, paused or disconnected, and
## anyone who has not reached the roads yet). A walker who leaves the game or
## is started without stops counting. Empty outside a network game.
func _party_walking() -> PackedStringArray:
	if app.net == null or app.net.role != NetSession.Role.HOST or app.lobby == null:
		return PackedStringArray()
	var party: PartyRoad = app.lobby.party
	var peers: Array[int] = party.waiting_for()
	for row: LobbyState.Player in app.lobby.state.players:
		var r: PartyRoad.Row = party.row(row.peer_id)
		if (r == null and party.active()) or (row.on_road and r == null):
			if not peers.has(row.peer_id):
				peers.append(row.peer_id)
	return app.lobby.names_of(peers)


## The party together at the meeting spot for 10 s before the night begins,
## when anyone walked a road with the party (onboarding.md 3.3).
func _start_together() -> void:
	_together_done = true
	if not _networked() or not app.lobby.party.active():
		_finish()
		return
	_together_left = PartyRoad.TOGETHER_SECONDS
	_count.text = "Together at the meeting spot"


## The local player's road legs (none when nothing is left to walk).
func _road_legs() -> Array[RoadBook.Leg]:
	var hero: ClassData = _local_class()
	if hero == null:
		return []
	return RoadBook.load_default().plan(app.unlocks, hero.id)


## The local player's hero, for the road.
func _local_class() -> ClassData:
	var s: MenuSession = app.session
	if s.chosen_class != null:
		return s.chosen_class
	var id := StringName(str(s.local_player().get("class_id", "")))
	return app.codex.find_class(id) if app.codex != null and id != &"" else null


## Starts the local player's road when one is due before the next panel, and
## calls `then` once they arrive. False when there is nothing to walk.
func _walk_road(then: Callable) -> bool:
	if road_walked or _sequence == null or _sequence.road_before_panel < 0 or _index >= _sequence.road_before_panel:
		return false
	road_walked = true
	var hero: ClassData = _local_class()
	var legs: Array[RoadBook.Leg] = _road_legs()
	if legs.is_empty():
		return false
	_elapsed = 0.0
	_stop_music()
	var done: Callable = func() -> void:
		_report_road(false)
		_index = _sequence.road_before_panel - 1
		then.call()
	app.push(&"road", {"class_data": hero, "legs": legs, "on_done": done, "autoplay": app.session.autoplay})
	return true


func _finish() -> void:
	if _done:
		return
	if _walk_road(_finish):
		return
	if _waiting_for_party or _together_left > 0.0:
		return
	var walking: PackedStringArray = _party_walking()
	if not walking.is_empty():
		_waiting_for_party = true
		_index = _sequence.panels.size() - 1 if _sequence != null else _index
		if _sequence != null:
			_show_panel()
		_count.text = PartyRoad.waiting_text(walking)
		return
	if not _together_done and _networked() and app.net.role == NetSession.Role.HOST and app.lobby.party.active():
		_start_together()
		return
	if _networked() and app.net.role == NetSession.Role.HOST and app.lobby.party.active():
		app.lobby.end_roads()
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
	if _which == "long_night":
		_start_long_night()
		return
	if _which == "long_night_end":
		app.pop()
		app.push(&"night_summary", {"won": false})
		return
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
