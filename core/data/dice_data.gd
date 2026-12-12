class_name DiceData
extends Resource
## A die definition. Saved as .tres under res://data/dice/.

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
## Value shown on each face, in face order. A standard d6 is [1, 2, 3, 4, 5, 6].
@export var faces: PackedInt32Array = PackedInt32Array()
@export var icon: Texture2D


func face_count() -> int:
	return faces.size()


## Rolls this die with the given simulation RNG and returns the face value.
func roll(rng: SimRng) -> int:
	assert(not faces.is_empty(), "die %s has no faces" % id)
	return faces[rng.pick_index(faces.size())]
