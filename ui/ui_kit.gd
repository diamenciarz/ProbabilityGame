class_name UiKit
extends RefCounted
## Small helpers that build plain Controls. Screens never set colours, fonts or
## style boxes themselves: everything is styled by the one Theme the app root
## carries (see MenuApp.THEME_PATH). Type variations are named so the art
## Theme can style them; without it they fall back to the base type.

## Meta key a Control carries when F1, Select or right-click should open its
## Codex entry. The value is a Codex key such as "card/jab".
const CODEX_META: StringName = &"codex_key"


## A one-line label. Use para() for text that should wrap.
static func label(text: String, variation: StringName = &"") -> Label:
	var l: Label = Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	return l


## A wrapping paragraph that fills the width it is given (rules text).
static func para(text: String, variation: StringName = &"RulesText") -> Label:
	var l: Label = label(text, variation)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 200
	return l


static func header(text: String) -> Label:
	return label(text, &"HeaderLabel")


static func dim(text: String) -> Label:
	return label(text, &"DimLabel")


static func button(text: String, on_pressed: Callable = Callable()) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	return b


static func vbox(separation: int = 12) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override(&"separation", separation)
	return v


static func hbox(separation: int = 12) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override(&"separation", separation)
	return h


static func panel() -> PanelContainer:
	return PanelContainer.new()


static func scroll(content: Control) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(content)
	return s


## A button that opens a Codex entry when pressed; F1, Select and right-click
## on it also open the entry.
static func codex_link(text: String, key: String, app: MenuApp) -> Button:
	var b: Button = button(text)
	b.set_meta(CODEX_META, key)
	b.pressed.connect(app.open_codex.bind(key))
	tag_codex(b, key, app)
	return b


## Marks any Control so F1, Select and right-click open `key` in the Codex.
static func tag_codex(c: Control, key: String, app: MenuApp) -> void:
	c.set_meta(CODEX_META, key)
	c.gui_input.connect(func(event: InputEvent) -> void:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			app.open_codex(key))


## A plain round placeholder icon until art exists. Silhouettes are this icon
## drawn with SILHOUETTE modulate.
static func placeholder_icon(tint: Color = Color(0.72, 0.6, 0.38)) -> Texture2D:
	var size: int = 64
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(size, size) * 0.5
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= size * 0.46:
				var shade: float = 1.0 - 0.35 * d / (size * 0.46)
				img.set_pixel(x, y, Color(tint.r * shade, tint.g * shade, tint.b * shade, 1.0))
	return ImageTexture.create_from_image(img)


## Modulate that turns an icon into a dark silhouette (Locked entries).
const SILHOUETTE: Color = Color(0.05, 0.05, 0.07, 1.0)


## A labelled slider row. Returns the HSlider.
static func slider_row(parent: Container, text: String, min_v: float, max_v: float, step: float, value: float, on_change: Callable) -> HSlider:
	var row: HBoxContainer = hbox()
	var l: Label = label(text)
	l.custom_minimum_size.x = 320
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size.x = 360
	s.focus_mode = Control.FOCUS_ALL
	var readout: Label = label(str(int(value)))
	s.value_changed.connect(func(v: float) -> void:
		readout.text = str(int(v))
		on_change.call(v))
	row.add_child(s)
	row.add_child(readout)
	parent.add_child(row)
	return s


static func check_row(parent: Container, text: String, value: bool, on_change: Callable) -> CheckButton:
	var cb: CheckButton = CheckButton.new()
	cb.text = text
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.button_pressed = value
	cb.focus_mode = Control.FOCUS_ALL
	cb.toggled.connect(on_change)
	parent.add_child(cb)
	return cb


static func option_row(parent: Container, text: String, options: PackedStringArray, selected: int, on_change: Callable) -> OptionButton:
	var row: HBoxContainer = hbox()
	var l: Label = label(text)
	l.custom_minimum_size.x = 200
	row.add_child(l)
	var ob: OptionButton = OptionButton.new()
	ob.fit_to_longest_item = false
	ob.clip_text = true
	ob.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size.x = 160
	for o: String in options:
		ob.add_item(o)
	ob.selected = clampi(selected, 0, maxi(options.size() - 1, 0))
	ob.focus_mode = Control.FOCUS_ALL
	ob.item_selected.connect(on_change)
	row.add_child(ob)
	parent.add_child(row)
	return ob


## Lets every one-line Label under `root` wrap, so a narrow column never
## grows wider than the window for a long line.
static func wrap_labels(root: Node) -> void:
	for n: Node in root.find_children("*", "Label", true, false):
		var l: Label = n as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.clip_text:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = maxf(l.custom_minimum_size.x, 120.0)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Frees every child of `c` at once (removed from the tree immediately).
static func clear(c: Node) -> void:
	for child: Node in c.get_children():
		c.remove_child(child)
		child.queue_free()
