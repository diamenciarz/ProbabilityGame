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
## The hero's own objects on the board in the beats each one names
## (out-the-door.md: a lamp, a wheel, lambs at the work spots and in the
## stacked lane).
@export var objects: Array[RoadObjectData] = []
## Beat 6's neighbour for a hero whose simple cards cannot hit an ally (the
## carter, out-the-door.md beat 6), or null for the beat's own neighbour.
@export var ally: SummonData
## The carter stops on this hex of the ally path (its index) instead of going
## home; reaching it counts as home. -1 walks the whole path.
@export var ally_stop: int = -1
## The carter's flask: at each Bell, this much damage to every unit within 1
## of the monster nearest the carter, the hero included. 0 = none.
@export var ally_flask: int = 0
## Per-beat overrides, by beat index (1-based; index 0 unused). Empty keeps
## the beat's own line.
@export var street_lines: PackedStringArray = PackedStringArray()
@export var hint_texts: PackedStringArray = PackedStringArray()


func street_line(index: int, fallback: String) -> String:
	return street_lines[index] if index < street_lines.size() and street_lines[index] != "" else fallback


func hint_text(index: int, fallback: String) -> String:
	return hint_texts[index] if index < hint_texts.size() and hint_texts[index] != "" else fallback


## The kit's objects for Out the Door beat `index`.
func objects_for(index: int) -> Array[RoadObjectData]:
	var out: Array[RoadObjectData] = []
	for o: RoadObjectData in objects:
		if o.beat == index:
			out.append(o)
	return out
