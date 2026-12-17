extends MenuScreen
## Title screen (menus.md, Title screen). Instances the art-dressed scene at
## MenuApp.TITLE_SCENE_PATH when it exists and wires its buttons by unique
## name (%PlayButton, %CodexButton, %SettingsButton, %CreditsButton,
## %QuitButton, %VersionLabel, %NoticeLabel). Without it, builds a plain
## placeholder with the same names. All navigation lives here, not in the
## art scene.

## The Bell tolls on the title screen every RulesData.bell_seconds.
signal bell_tolled

const BUTTONS: PackedStringArray = ["PlayButton", "CodexButton", "SettingsButton", "CreditsButton", "QuitButton"]
const BELL_PATH: String = "res://assets/sfx/bell_toll.wav"

var art_scene_used: bool = false
var _bell: Timer
var bell_player: AudioStreamPlayer


func crumb() -> String:
	return "Title"


func build() -> void:
	var root: Control = null
	if ResourceLoader.exists(MenuApp.TITLE_SCENE_PATH):
		var packed: PackedScene = load(MenuApp.TITLE_SCENE_PATH) as PackedScene
		if packed != null:
			root = packed.instantiate() as Control
			art_scene_used = root != null
	if root == null:
		root = _placeholder()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if "motion_enabled" in root:
		root.set(&"motion_enabled", not app.settings.get_bool("accessibility", "reduced_motion"))
	add_child(root)
	_wire(root, "PlayButton", func() -> void: app.push(&"play"))
	_wire(root, "CodexButton", func() -> void: app.open_codex())
	_wire(root, "SettingsButton", func() -> void: app.push(&"settings"))
	_wire(root, "CreditsButton", func() -> void: app.push(&"credits"))
	_wire(root, "QuitButton", func() -> void: get_tree().quit())
	var version: Label = root.find_child("VersionLabel", true, false) as Label
	if version != null:
		version.text = version_text()
	var notice: Label = root.find_child("NoticeLabel", true, false) as Label
	if notice != null:
		notice.text = notice_text()
	bell_player = AudioStreamPlayer.new()
	bell_player.name = "Bell"
	bell_player.bus = &"Bell"
	var stream: AudioStream = load(BELL_PATH) as AudioStream
	if stream != null:
		bell_player.stream = stream
	add_child(bell_player)
	_bell = Timer.new()
	_bell.name = "BellTimer"
	_bell.wait_time = app.rules.bell_seconds if app.rules != null else 4.0
	_bell.timeout.connect(_toll)
	add_child(_bell)
	_bell.start()
	_toll()


## One toll: the signal, then the Bell bus (volume is the Bell slider).
func _toll() -> void:
	bell_tolled.emit()
	if bell_player != null and bell_player.stream != null:
		bell_player.play()


func button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _wire(root: Node, button_name: String, action: Callable) -> void:
	var b: BaseButton = root.find_child(button_name, true, false) as BaseButton
	if b == null:
		push_warning("Title screen has no %s" % button_name)
		return
	b.pressed.connect(action)


static func version_text() -> String:
	var v: String = BuildVersion.current()
	return "Build %s" % (v if v != "" else "dev") + " · Godot %s" % str(Engine.get_version_info().get("string", "?"))


func notice_text() -> String:
	if app.unlocks.format_version < UnlockState.FORMAT_VERSION:
		return "Your save uses an older format and will be converted."
	return ""


func _placeholder() -> Control:
	var root: Control = Control.new()
	var bg: Panel = Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center: VBoxContainer = UiKit.vbox(16)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	center.custom_minimum_size = Vector2(480, 0)
	root.add_child(center)
	var title: Label = UiKit.label(MenuApp.GAME_TITLE, &"TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	for n: String in BUTTONS:
		var b: Button = UiKit.button(n.trim_suffix("Button"))
		b.name = n
		b.unique_name_in_owner = true
		center.add_child(b)
	var corner: VBoxContainer = UiKit.vbox(4)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -24
	corner.offset_bottom = -48
	for n: String in ["VersionLabel", "NoticeLabel"]:
		var l: Label = UiKit.dim("")
		l.name = n
		l.unique_name_in_owner = true
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		corner.add_child(l)
	root.add_child(corner)
	return root


func on_shown() -> void:
	var play: Button = button("PlayButton")
	if play != null:
		play.grab_focus()
