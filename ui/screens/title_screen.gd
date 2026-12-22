extends MenuScreen
## Title screen (menus.md, Title screen). Instances the art-dressed scene at
## MenuApp.TITLE_SCENE_PATH when it exists and wires its buttons by unique
## name (%PlayButton, %CodexButton, %SettingsButton, %CreditsButton,
## %QuitButton, %VersionLabel, %NoticeLabel, %UpdateLabel). Without it, builds
## a plain placeholder with the same names. All navigation lives here, not in
## the art scene.

const BUTTONS: PackedStringArray = ["PlayButton", "CodexButton", "SettingsButton", "CreditsButton", "QuitButton"]

var art_scene_used: bool = false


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
	_dress_title_backdrop(root)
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
	_bind_update_label(root)


func button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


## Painted night-canal backdrop when AssetLookup has it; otherwise the
## layered SVG title art or the placeholder panel stays.
func _dress_title_backdrop(root: Control) -> void:
	var tex: Texture2D = AssetLookup.title_backdrop()
	if tex == null:
		return
	var painted: TextureRect = TextureRect.new()
	painted.name = "PaintedBackdrop"
	painted.texture = tex
	painted.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painted.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painted.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painted.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(painted)
	root.move_child(painted, 0)
	var layers: Node = root.get_node_or_null("Background")
	if layers != null:
		layers.visible = false
	var shade: ColorRect = ColorRect.new()
	shade.name = "PaintedShade"
	shade.color = Color(0.0549, 0.0784, 0.1255, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	root.move_child(shade, 1)


func _wire(root: Node, button_name: String, action: Callable) -> void:
	var b: BaseButton = root.find_child(button_name, true, false) as BaseButton
	if b == null:
		push_warning("Title screen has no %s" % button_name)
		return
	b.pressed.connect(action)


static func version_text() -> String:
	var v: String = BuildVersion.display(BuildVersion.current())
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
	for n: String in ["UpdateLabel", "VersionLabel", "NoticeLabel"]:
		var l: Label = UiKit.dim("")
		l.name = n
		l.unique_name_in_owner = true
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		corner.add_child(l)
	root.add_child(corner)
	return root


func _bind_update_label(root: Control) -> void:
	var update: Label = root.find_child("UpdateLabel", true, false) as Label
	if update == null:
		update = UiKit.dim("")
		update.name = "UpdateLabel"
		update.unique_name_in_owner = true
		update.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var version: Label = root.find_child("VersionLabel", true, false) as Label
		if version != null and version.get_parent() != null:
			version.get_parent().add_child(update)
			version.get_parent().move_child(update, 0)
		else:
			root.add_child(update)
	_refresh_update_label(update)
	if app.updates != null:
		app.updates.status_changed.connect(func(_t: String) -> void:
			if is_instance_valid(update):
				_refresh_update_label(update))


func _refresh_update_label(update: Label) -> void:
	update.text = app.updates.title_status if app.updates != null else ""


func on_shown() -> void:
	var play: Button = button("PlayButton")
	if play != null:
		play.grab_focus()
