extends MenuScreen
## Credits: a scrolling list by role, with a skip prompt.

const CREDITS: Array[Array] = [
	["Game design and direction", "Stan"],
	["Art and audio", "To be announced"],
	["Engine", "Godot Engine and its contributors (MIT licence)"],
	["Testing framework", "GUT, Godot Unit Test (MIT licence)"],
]

const SPEED: float = 40.0

var _scroll: ScrollContainer
var _offset: float = 0.0


func build() -> void:
	layout("Credits")
	var list: VBoxContainer = UiKit.vbox(24)
	list.add_child(Control.new())
	for row: Array in CREDITS:
		var h: Label = UiKit.header(str(row[0]))
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(h)
		var n: Label = UiKit.label(str(row[1]))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(n)
	_scroll = UiKit.scroll(list)
	content.add_child(_scroll)
	var skip: Button = UiKit.button("Skip", func() -> void: app.pop())
	skip.name = "Skip"
	footer.add_child(skip)


func _process(delta: float) -> void:
	if _scroll == null or not visible:
		return
	_offset += SPEED * delta
	_scroll.scroll_vertical = int(_offset)
