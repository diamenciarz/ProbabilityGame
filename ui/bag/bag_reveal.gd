class_name BagReveal
extends VBoxContainer
## The bag reveal (docs/ui/menus.md, Bag pool; art guide 24.7). A new bag
## arrives closed, tag face down. The tag flips over (0.6 s) and a rivet stamps
## in with a rising chime for each rivet; the drawstring then loosens and the
## dice grids slide out. Eldritch dims the screen edges for a moment. `skip()`
## (any key or click) jumps to the end. With reduced motion the tag is face up
## at once and only the chimes play.
##
## The tag, drawstring, flash and sting come from `BagRevealArt` per rarity;
## each is null until the art lands, and then a plain tag, a plain cord and
## silence stand in. The reveal never errors on missing art.

signal finished

const FLIP_SECONDS: float = 0.6
const RIVET_SECONDS: float = 0.18
const LOOSEN_SECONDS: float = 0.25
const SLIDE_SECONDS: float = 0.3
const DIM_SECONDS: float = 0.5

var bag: BagData
var rarity: BagRarityData
var reduced_motion: bool = false
var done: bool = false
## Pitch of the first chime; each rivet is a step above the last.
var chime_pitch: float = 1.0

var tag_panel: PanelContainer
var tag_face: Control
var tag_back: Control
var rivet_row: HBoxContainer
var glow_rect: TextureRect
var drawstring: Control
var dice: Control
var edge_dim: ColorRect
var player: AudioStreamPlayer
var _tween: Tween
var _revealed_rivets: int = 0


## A reveal of `p_bag`. `p_rarity` is its class from `BagGenData` (null draws a
## plain class-less tag).
static func create(p_bag: BagData, p_rarity: BagRarityData, p_reduced_motion: bool) -> BagReveal:
	var r: BagReveal = BagReveal.new()
	r.bag = p_bag
	r.rarity = p_rarity
	r.reduced_motion = p_reduced_motion
	r.name = "Reveal_" + String(p_bag.id)
	r._build()
	return r


func rarity_id() -> StringName:
	return rarity.id if rarity != null else bag.rarity


func rivet_count() -> int:
	return rarity.rivets if rarity != null else 1


func _build() -> void:
	add_theme_constant_override(&"separation", 6)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 12)
	add_child(head)
	tag_panel = PanelContainer.new()
	tag_panel.name = "Tag"
	tag_panel.custom_minimum_size = Vector2(84, 64)
	tag_panel.pivot_offset = Vector2(42, 32)
	head.add_child(tag_panel)
	tag_back = UiKit.dim("?")
	tag_back.name = "TagBack"
	tag_face = _build_tag_face()
	tag_panel.add_child(tag_back)
	tag_panel.add_child(tag_face)
	var info: VBoxContainer = UiKit.vbox(2)
	head.add_child(info)
	var title: Label = UiKit.label(bag.name)
	title.name = "BagName"
	info.add_child(title)
	var cls: Label = UiKit.dim("%s · %s s" % [_class_name(), str(bag.cooldown_seconds)])
	cls.name = "BagClass"
	info.add_child(cls)
	drawstring = _build_drawstring()
	add_child(drawstring)
	dice = BagDiceGrid.for_bag(bag)
	add_child(dice)
	player = AudioStreamPlayer.new()
	player.name = "Sting"
	add_child(player)
	_show_closed()


func _class_name() -> String:
	return rarity.display_name if rarity != null else String(bag.rarity).capitalize()


## The tag face: the class's tag art, or a plain plate with the class name and
## a dot per rivet.
func _build_tag_face() -> Control:
	var art: Texture2D = BagRevealArt.tag(rarity_id())
	var box: VBoxContainer = UiKit.vbox(0)
	box.name = "TagFace"
	if art != null:
		var pic: TextureRect = TextureRect.new()
		pic.name = "TagArt"
		pic.texture = art
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(36, 60)
		box.add_child(pic)
		var glow: Texture2D = BagRevealArt.glow(rarity_id())
		if glow != null:
			glow_rect = TextureRect.new()
			glow_rect.name = "TagGlow"
			glow_rect.texture = glow
			glow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			glow_rect.custom_minimum_size = Vector2(36, 60)
			glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glow_rect.modulate.a = 0.6
			box.add_child(glow_rect)
	else:
		var l: Label = UiKit.dim(_class_name())
		l.name = "TagName"
		box.add_child(l)
	rivet_row = HBoxContainer.new()
	rivet_row.name = "Rivets"
	rivet_row.add_theme_constant_override(&"separation", 3)
	for i: int in rivet_count():
		var dot: Label = UiKit.dim("●")
		dot.name = "Rivet%d" % i
		rivet_row.add_child(dot)
	box.add_child(rivet_row)
	return box


func _build_drawstring() -> Control:
	var art: Texture2D = BagRevealArt.drawstring(rarity_id())
	if art != null:
		var pic: TextureRect = TextureRect.new()
		pic.name = "Drawstring"
		pic.texture = art
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(120, 10)
		return pic
	var cord: ColorRect = ColorRect.new()
	cord.name = "Drawstring"
	cord.color = Color(0.62, 0.55, 0.42)
	cord.custom_minimum_size = Vector2(120, 3)
	return cord


## Closed: tag face down, no rivets, drawstring tight, dice hidden.
func _show_closed() -> void:
	tag_back.visible = true
	tag_face.visible = false
	for dot: Node in rivet_row.get_children():
		(dot as CanvasItem).modulate.a = 0.0
	_revealed_rivets = 0
	drawstring.scale = Vector2(1, 1)
	dice.modulate.a = 0.0


## Everything shown.
func _show_final() -> void:
	tag_panel.scale = Vector2.ONE
	tag_back.visible = false
	tag_face.visible = true
	for dot: Node in rivet_row.get_children():
		(dot as CanvasItem).modulate.a = 1.0
	_revealed_rivets = rivet_count()
	drawstring.modulate.a = 0.55
	dice.modulate.a = 1.0
	dice.position.x = 0.0
	if edge_dim != null:
		edge_dim.visible = false
	_finish()


func _finish() -> void:
	if done:
		return
	done = true
	finished.emit()


## Plays the reveal. With reduced motion the tag is face up at once and only
## the chimes play (one per rivet, in a row).
func play() -> void:
	if done:
		return
	if reduced_motion:
		_show_final()
		for i: int in rivet_count():
			_chime(i)
		return
	_flash()
	_dim_edges()
	_tween = create_tween()
	_tween.tween_property(tag_panel, "scale:x", 0.0, FLIP_SECONDS / 2.0)
	_tween.tween_callback(func() -> void:
		tag_back.visible = false
		tag_face.visible = true)
	_tween.tween_property(tag_panel, "scale:x", 1.0, FLIP_SECONDS / 2.0)
	for i: int in rivet_count():
		_tween.tween_callback(_stamp.bind(i))
		_tween.tween_interval(RIVET_SECONDS)
	_tween.tween_property(drawstring, "modulate:a", 0.55, LOOSEN_SECONDS)
	_tween.tween_property(dice, "modulate:a", 1.0, SLIDE_SECONDS)
	_tween.tween_callback(_finish)
	_pulse_glow()


## The glow pulses slowly (4 s, Eldritch 6 s); still with reduced motion.
func _pulse_glow() -> void:
	if glow_rect == null or reduced_motion or not is_inside_tree():
		return
	var period: float = 6.0 if rarity_id() == &"eldritch" else 4.0
	var t: Tween = glow_rect.create_tween().set_loops()
	t.tween_property(glow_rect, "modulate:a", 0.25, period / 2.0)
	t.tween_property(glow_rect, "modulate:a", 0.6, period / 2.0)


## Any key or click (the screen calls it): jump to the end.
func skip() -> void:
	if done:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_show_final()


func _stamp(i: int) -> void:
	(rivet_row.get_child(i) as CanvasItem).modulate.a = 1.0
	_revealed_rivets = i + 1
	_chime(i)


## A rising chime per rivet: the class's sting, one pitch step higher each
## time. Silent when the art registry has no sting.
func _chime(i: int) -> void:
	var sting: AudioStream = BagRevealArt.sting(rarity_id())
	if sting == null or player == null or not is_inside_tree():
		return
	player.stream = sting
	player.pitch_scale = chime_pitch * pow(1.0594631, float(i))
	player.play()


## The class's flash scene, if any, over the tag.
func _flash() -> void:
	var scene: PackedScene = BagRevealArt.vfx(rarity_id())
	if scene == null:
		return
	var node: Node = scene.instantiate()
	if node == null:
		return
	tag_panel.add_child(node)


## Eldritch dims the screen edges for a moment (plain, with or without art).
func _dim_edges() -> void:
	if rarity_id() != &"eldritch" or not is_inside_tree():
		return
	if edge_dim == null:
		edge_dim = ColorRect.new()
		edge_dim.name = "EdgeDim"
		edge_dim.color = Color(0, 0, 0, 0)
		edge_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edge_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(edge_dim)
		edge_dim.top_level = true
		edge_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge_dim.visible = true
	var t: Tween = create_tween()
	t.tween_property(edge_dim, "color:a", 0.5, DIM_SECONDS / 2.0)
	t.tween_property(edge_dim, "color:a", 0.0, DIM_SECONDS / 2.0)
	t.tween_callback(func() -> void: edge_dim.visible = false)
