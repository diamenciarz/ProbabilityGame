class_name EtchingData
extends Resource
## Replaces one face of a Satchel die for the rest of the night.
## An empty `allowed_dice` list means any Satchel die.

@export var id: StringName = &""
@export var display_name: String = ""
@export var remove_faces: PackedStringArray = PackedStringArray()
@export var add_face: String = ""
@export var allowed_dice: PackedStringArray = PackedStringArray()


func allows(die: DiceData) -> bool:
	if die == null:
		return false
	if allowed_dice.is_empty():
		return true
	return allowed_dice.has(String(die.id))


## Index of the first face this etching can replace, or -1.
func face_index(die: DiceData) -> int:
	if die == null:
		return -1
	for token: String in remove_faces:
		var idx: int = die.faces.find(token)
		if idx >= 0:
			return idx
	return -1


func fits(die: DiceData) -> bool:
	return allows(die) and face_index(die) >= 0
