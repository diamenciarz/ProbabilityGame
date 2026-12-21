extends GutTest
## The Credits screen lists every audio and music credit in the art and audio
## guide's credits table (docs/art-audio-guide.md section 37): each row's
## source and licence.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const GUIDE: String = "res://docs/art-audio-guide.md"

var app: MenuApp


func before_each() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_all() -> void:
	Fixture.clean()


## [assets, source, licence] for each row of the guide's credits table, with
## Markdown links reduced to their text.
static func guide_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var text: String = FileAccess.get_file_as_string(GUIDE)
	var at: int = text.find("\n**Credits**\n")
	if at < 0:
		return rows
	var in_table: bool = false
	var link: RegEx = RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)")
	for line: String in text.substr(at + 1).split("\n").slice(1):
		line = line.strip_edges()
		if not line.begins_with("|"):
			if in_table:
				break
			continue
		in_table = true
		var cells: PackedStringArray = PackedStringArray()
		for c: String in line.trim_prefix("|").trim_suffix("|").split("|"):
			cells.append(link.sub(c.strip_edges(), "$1", true))
		if cells[0] == "Assets" or cells[0].begins_with("---"):
			continue
		rows.append(cells)
	return rows


func _screen_text() -> String:
	var credits: MenuScreen = app.push(&"credits")
	var parts: PackedStringArray = PackedStringArray()
	for n: Node in credits.find_children("*", "Label", true, false):
		parts.append((n as Label).text)
	return "\n".join(parts)


func test_the_guide_has_a_credits_table() -> void:
	assert_gte(guide_rows().size(), 3, "dice rolls, church bells and music")


func test_every_audio_and_music_credit_is_on_the_credits_screen() -> void:
	var shown: String = _screen_text()
	for row: PackedStringArray in guide_rows():
		assert_string_contains(shown, row[1], "source of %s" % row[0])
		assert_string_contains(shown, row[2], "licence of %s" % row[0])
