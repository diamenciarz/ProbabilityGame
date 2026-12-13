extends GutTest
## Routine tells (art guide section 20) and the hero Fuse telegraph (section 22)
## resolve to files that exist, through RoutineTellArt and AssetLookup.

const MONSTERS_DOC: String = "res://docs/rules/monsters.md"


func after_each() -> void:
	AssetLookup.enabled = true


## Routine ids in the monster roster tables (the backticked id in each routine row).
func _doc_routine_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	var re: RegEx = RegEx.create_from_string("\\(`([a-z0-9_]+)`\\)")
	for line: String in FileAccess.get_file_as_string(MONSTERS_DOC).split("\n"):
		if not line.begins_with("| "):
			continue
		var m: RegExMatch = re.search(line)
		if m != null:
			ids.append(StringName(m.get_string(1)))
	return ids


func test_every_routine_in_the_roster_has_a_tell() -> void:
	var ids: Array[StringName] = _doc_routine_ids()
	assert_eq(ids.size(), 27, "27 routines in docs/rules/monsters.md")
	var table: Array[StringName] = RoutineTellArt.routine_ids()
	for id: StringName in ids:
		assert_true(table.has(id), "%s in the tell table" % id)
	assert_eq(table.size(), ids.size(), "no tells for routines the roster does not have")


func test_every_tell_resolves_to_a_pose_and_a_sound() -> void:
	for id: StringName in RoutineTellArt.routine_ids():
		var anim: StringName = RoutineTellArt.tell_anim(id)
		assert_eq(anim, StringName("tell_%s" % id), "%s pose" % id)
		var frames: SpriteFrames = RoutineTellArt.tell_frames(id)
		assert_not_null(frames, "%s frames" % id)
		if frames == null or anim == &"":
			continue
		assert_eq(frames.get_frame_count(anim), 2, "%s has a wind-up and a held frame" % id)
		assert_false(frames.get_animation_loop(anim), "%s plays once" % id)
		var idle: Vector2 = frames.get_frame_texture(&"idle", 0).get_size()
		for i: int in 2:
			assert_eq(frames.get_frame_texture(anim, i).get_size(), idle, "%s frame %d on the monster's canvas" % [id, i])
		var snd: AudioStreamWAV = RoutineTellArt.tell_sound(id) as AudioStreamWAV
		assert_not_null(snd, "%s sound" % id)
		if snd != null:
			var secs: float = snd.get_length()
			assert_between(secs, 0.29, 0.61, "%s sound is 0.3 to 0.6 s" % id)


## Each tell of one monster has its own silhouette: held frames differ from idle and from each other.
func test_tells_of_one_monster_differ_in_silhouette() -> void:
	var by_monster: Dictionary[StringName, Array] = {}
	for id: StringName in RoutineTellArt.routine_ids():
		var m := StringName(str(RoutineTellArt.tell(id)["frames"]))
		if not by_monster.has(m):
			by_monster[m] = []
		by_monster[m].append(id)
	for m: StringName in by_monster:
		var frames: SpriteFrames = AssetLookup.find(str(m)) as SpriteFrames
		var masks: Array[PackedByteArray] = [_mask(frames.get_frame_texture(&"idle", 0))]
		var names: Array[String] = ["idle"]
		for id: StringName in by_monster[m]:
			masks.append(_mask(frames.get_frame_texture(StringName("tell_%s" % id), 1)))
			names.append(str(id))
		for a: int in masks.size():
			for b: int in range(a + 1, masks.size()):
				assert_lt(_iou(masks[a], masks[b]), 0.9, "%s and %s silhouettes differ" % [names[a], names[b]])


func _mask(tex: Texture2D) -> PackedByteArray:
	var img: Image = tex.get_image().duplicate() as Image  # never resize the texture's own image
	img.resize(img.get_width() / 4, img.get_height() / 4, Image.INTERPOLATE_BILINEAR)
	var out := PackedByteArray()
	for y: int in img.get_height():
		for x: int in img.get_width():
			out.append(1 if img.get_pixel(x, y).a > 0.5 else 0)
	return out


func _iou(a: PackedByteArray, b: PackedByteArray) -> float:
	var inter: int = 0
	var union: int = 0
	for i: int in a.size():
		inter += a[i] & b[i]
		union += a[i] | b[i]
	return float(inter) / maxf(1.0, float(union))


func test_routine_ui_pieces_resolve() -> void:
	for key: String in ["pip_empty", "pip_filled", "pip_lulled", "quiet_windup", "quiet_winded", "leap_arc", "boss_plate"]:
		assert_not_null(RoutineTellArt.ui_texture(key), key)
	assert_not_null(AssetLookup.icon("status_exposed"), "Exposed icon beside the Winded badge")


func test_missing_tells_fall_back() -> void:
	assert_eq(RoutineTellArt.tell_anim(&"no_such_routine"), &"")
	assert_null(RoutineTellArt.tell_sound(&"no_such_routine"))
	AssetLookup.enabled = false
	assert_eq(RoutineTellArt.tell_anim(&"spawnling_gnaw"), &"", "missing frames keep idle")
	assert_null(RoutineTellArt.tell_sound(&"spawnling_gnaw"), "missing sound stays silent")
	assert_null(AssetLookup.fuse_icon(&"hex_outline"))
	assert_eq(AssetLookup.fuse_colour(1), Color.WHITE)


func test_fuse_telegraph_resolves() -> void:
	var theme: Theme = AssetLookup.fuse_theme()
	assert_not_null(theme, "fuse theme")
	for n: String in ["hex_outline", "hex_fill", "ring_under", "ring_fill", "spark", "badge", "socket_empty", "socket_filled", "gutter_spark", "cord", "carried_ring"]:
		assert_not_null(AssetLookup.fuse_icon(StringName(n)), n)
	for slot: int in range(1, 7):
		assert_not_null(AssetLookup.fuse_icon(StringName("mark_%d" % slot)), "mark %d" % slot)
	assert_null(AssetLookup.fuse_icon(&"no_such_piece"))
	assert_not_null(AssetLookup.sfx("fuse/fuse_hiss"), "final-second hiss")


## The tint per slot is the player ring colour in art guide 4.5.
func test_fuse_colours_are_the_player_ring_colours() -> void:
	var guide: String = FileAccess.get_file_as_string("res://docs/art-audio-guide.md")
	var re: RegEx = RegEx.create_from_string("\\| (\\d) \\| [A-Za-z ]+ \\| `(#[0-9A-F]{6})` \\|")
	var found: int = 0
	for m: RegExMatch in re.search_all(guide):
		var slot: int = m.get_string(1).to_int()
		var want: String = m.get_string(2)
		assert_eq("#" + AssetLookup.fuse_colour(slot).to_html(false).to_upper(), want, "player %d" % slot)
		found += 1
	assert_eq(found, 6)


## The cord outline reads at 0.6x zoom: its tinted band is at least 7 px at 2x, over an Ink keyline.
func test_fuse_outline_survives_zoom() -> void:
	var text: String = FileAccess.get_file_as_string("res://assets/ui/telegraphs/fuse/fuse_hex_outline.svg")
	assert_true(text.contains("stroke=\"#0E1420\" stroke-width=\"14\""), "Ink keyline")
	assert_true(text.contains("stroke=\"#FFFFFF\" stroke-width=\"8\""), "tinted cord 8 px")


## A tell pose may be shrunk a little to stay on the canvas, never below 0.8 of normal size,
## and no frame is cut off at the top or sides.
func test_tell_poses_fit_the_canvas_near_full_size() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/art/gen_tells.py")
	var block: String = src.substr(src.find("FIT: dict[str, float] = {"))
	block = block.substr(0, block.find("}"))
	var re: RegEx = RegEx.create_from_string("\"([a-z0-9_]+/[01])\": ([0-9.]+)")
	for m: RegExMatch in re.search_all(block):
		assert_gte(m.get_string(2).to_float(), 0.8, "%s drawn at %s of normal size" % [m.get_string(1), m.get_string(2)])
	for id: StringName in RoutineTellArt.routine_ids():
		var frames: SpriteFrames = RoutineTellArt.tell_frames(id)
		for i: int in 2:
			var img: Image = frames.get_frame_texture(StringName("tell_%s" % id), i).get_image()
			var r: Rect2i = img.get_used_rect()
			assert_true(r.position.x > 1 and r.position.y > 1 and r.end.x < img.get_width() - 1, "%s frame %d inside the canvas %s" % [id, i, r])
