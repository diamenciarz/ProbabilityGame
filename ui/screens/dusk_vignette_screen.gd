extends MenuScreen
## The dusk vignette before a later night's story intro (onboarding.md 5):
## one painted shot per hero in the party, then the party together at the
## meeting spot, from the night's DuskVignetteData. A missing painting still
## falls back to a plain title card. Not played: each shot turns by itself,
## Continue turns it early and Skip or Back leaves. When it ends it closes
## and the story intro underneath goes on.
##
## Args: "night" (int); "heroes" (class ids for a shot each, in party order).

var data: DuskVignetteData
var heroes: Array[StringName] = []
## Shot being shown: 0 .. heroes.size() - 1 for the heroes, heroes.size() for the party together.
var index: int = 0
var seconds_left: float = 0.0
## Shots turn by themselves (tests switch this off).
var auto_advance: bool = true
var _image: TextureRect
var _card: Label
var _caption: Label
var _count: Label
var _done: bool = false


func build() -> void:
	data = DuskVignetteData.for_night(int(args.get("night", 0)))
	for id: Variant in args.get("heroes", []):
		heroes.append(StringName(str(id)))
	var c: VBoxContainer = layout("Dusk", false)
	_count = UiKit.dim("")
	_count.name = "ShotCount"
	c.add_child(_count)
	var art: AspectRatioContainer = AspectRatioContainer.new()
	art.name = "ShotArt"
	art.ratio = 16.0 / 9.0
	art.custom_minimum_size = Vector2(0, 420)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(art)
	var stage: Panel = Panel.new()
	stage.name = "Stage"
	art.add_child(stage)
	_image = TextureRect.new()
	_image.name = "ShotImage"
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_image)
	_card = UiKit.header("")
	_card.name = "ShotCard"
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_card)
	_caption = UiKit.para("")
	_caption.name = "Caption"
	c.add_child(_caption)
	var skip: Button = UiKit.button("Skip", finish)
	skip.name = "Skip"
	footer.add_child(skip)
	var next: Button = UiKit.button("Continue", advance)
	next.name = "Continue"
	footer.add_child(next)
	if data == null:
		finish.call_deferred()
		return
	_show()


func shot_count() -> int:
	return heroes.size() + 1


func _process(delta: float) -> void:
	if _done or data == null or not auto_advance or app.top() != self:
		return
	seconds_left -= delta
	if seconds_left <= 0.0:
		advance()


func advance() -> void:
	if _done:
		return
	if index + 1 >= shot_count():
		finish()
		return
	index += 1
	_show()


func finish() -> void:
	if _done:
		return
	_done = true
	if app.top() == self:
		app.pop()
	if app.net_flow != null:
		app.net_flow.catch_up()


func handle_back() -> bool:
	finish()
	return true


func _show() -> void:
	seconds_left = data.seconds_per_shot(heroes.size())
	_count.text = "Shot %d of %d" % [index + 1, shot_count()]
	var tex: Texture2D
	var card: String
	var line: String
	if index < heroes.size():
		var id: StringName = heroes[index]
		var cls: ClassData = app.codex.find_class(id) if app.codex != null else null
		var hero_name: String = cls.display_name if cls != null else String(id).capitalize()
		tex = data.shots.get(id, null)
		card = hero_name
		line = data.caption_for(id, hero_name)
	else:
		tex = data.together_shot
		card = "Together"
		line = data.meeting_spot
	_image.texture = tex
	_card.visible = tex == null
	_card.text = card
	_caption.text = line
