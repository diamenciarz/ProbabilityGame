class_name DiceData
extends Resource
## A die type. Saved as .tres under res://data/dice/.
##
## Faces are tokens: "1".."6" are Pips, "X" is an Essence of the die's
## attuned element (set per die in a DiceGroupData), and "motion", "ward",
## "star", "blank", "crack" are the other face categories (core rules 4.1).

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
## One token per face, in face order.
@export var faces: PackedStringArray = PackedStringArray()
@export var icon: Texture2D


func face_count() -> int:
	return faces.size()


## Rolls this die with the simulation RNG and returns the face index.
func roll_index(rng: SimRng) -> int:
	assert(not faces.is_empty(), "die %s has no faces" % id)
	return rng.pick_index(faces.size())


## Lowest and highest Pips value on the die, used by Flip. (0, 0) if none.
func pip_range() -> Vector2i:
	var lo: int = 0
	var hi: int = 0
	for token: String in faces:
		if token.is_valid_int():
			var v: int = token.to_int()
			lo = v if lo == 0 else mini(lo, v)
			hi = maxi(hi, v)
	return Vector2i(lo, hi)
