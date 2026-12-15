class_name RoadKitData
extends Resource
## One hero's kit for Out the Door (out-the-door.md, The hero's kit): the
## simple cards the shared beats deal, the faces its socket reads, and the
## lines that change per hero. A hero with no kit cannot walk Out the Door.

@export var class_id: StringName = &""
## Where the hero works at dusk, and its street (README section 1).
@export var workplace: String = ""
@export var street: String = ""
@export var keepsakes: Array[CardData] = []
@export var deck: Array[CardData] = []
## Faces the kit's socket reads, for the loaded roll of beat 3 and the start
## Tray of beat 5 ("force_2", "force_1").
@export var socket_faces: PackedStringArray = PackedStringArray()
## Starting gauge in every Out the Door beat (-1 = the class default).
@export var start_gauge: int = -1
## Per-beat overrides, by beat index (1-based; index 0 unused). Empty keeps
## the beat's own line.
@export var street_lines: PackedStringArray = PackedStringArray()
@export var hint_texts: PackedStringArray = PackedStringArray()


func street_line(index: int, fallback: String) -> String:
	return street_lines[index] if index < street_lines.size() and street_lines[index] != "" else fallback


func hint_text(index: int, fallback: String) -> String:
	return hint_texts[index] if index < hint_texts.size() and hint_texts[index] != "" else fallback
