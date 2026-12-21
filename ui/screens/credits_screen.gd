extends MenuScreen
## Credits: a scrolling list by role, with a skip prompt.

## Heading, then one line per credit. The audio and music rows are the
## credits table in docs/art-audio-guide.md section 37, and the fonts are its
## section 13.2; test_credits.gd checks that every row there is here.
const CREDITS: Array[Array] = [
	["Game design and direction", "Stan"],
	["Art and audio", "To be announced"],
	["Music", "\"Oppressive Gloom\", \"Darkling\", \"Constance\" and \"Ossuary 4 - Animate\" by Kevin MacLeod (incompetech.com)\nLicensed under Creative Commons: By Attribution 4.0 (CC BY 4.0)"],
	["Church bells", "Litlok (Wikimedia Commons), four French church bell recordings, edited\nLicensed under CC BY-SA 4.0"],
	["Dice rolls", "Wuzzy and RPG (OpenGameArt.org), Kenney (kenney.nl)\nCC0"],
	["Fonts", "Cinzel and Atkinson Hyperlegible (SIL Open Font License 1.1)"],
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
		for text: String in str(row[1]).split("\n"):
			var n: Label = UiKit.label(text)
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
