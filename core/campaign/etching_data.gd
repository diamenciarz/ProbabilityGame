class_name EtchingData
extends Resource
## Replaces one face of a Satchel die for the rest of the night.
## An empty `allowed_dice` list means any Satchel die. Faces are written as
## labels: "force_1", "motion_1", "blank".

@export var id: StringName = &""
@export var display_name: String = ""
@export var remove_faces: PackedStringArray = PackedStringArray()
@export var add_face: String = ""
@export var allowed_dice: PackedStringArray = PackedStringArray()
## The die needs at least this many Blank faces (Filled gap: 2).
@export var min_blanks: int = 0


func allows(die: DiceData) -> bool:
	if die == null:
		return false
	if die.blank_count() < min_blanks:
		return false
	if allowed_dice.is_empty():
		return true
	return allowed_dice.has(String(die.id))


## Index of the first face this etching can replace, or -1.
func face_index(die: DiceData) -> int:
	if die == null:
		return -1
	for token: String in remove_faces:
		for i: int in die.faces.size():
			if Face.from_spec(die.faces[i]).label() == token:
				return i
	return -1


## The face entry this etching adds, such as {"force": 2}.
func added_spec() -> Dictionary:
	var f: Face = Face.from_label(add_face)
	if f.is_blank():
		return {"blank": 1}
	var out: Dictionary = {}
	for k: StringName in f.symbols:
		out[String(k)] = f.symbols[k]
	return out


func fits(die: DiceData) -> bool:
	return allows(die) and face_index(die) >= 0
