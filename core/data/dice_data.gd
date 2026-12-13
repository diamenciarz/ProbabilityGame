class_name DiceData
extends Resource
## A die type. Saved as .tres under res://data/dice/.
##
## Faces are tokens: "1".."6" are Pips, "X" is an Essence of the die's
## attuned element (set per die in a DiceGroupData), and "motion", "ward",
## "star", "blank", "crack" are the other face categories (core rules 4.1).
##
## face_weights is one whole number per face. Empty means every face weighs 1,
## which is a plain die. Tuned dice use weights such as [2, 1, 1, 1, 1, 1].

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
## One token per face, in face order.
@export var faces: PackedStringArray = PackedStringArray()
## Weight of each face, by index. Whole numbers of 1 or more.
## Empty means every face weighs 1.
@export var face_weights: PackedInt32Array = PackedInt32Array()
@export var icon: Texture2D
## Symbol faces of a generated or symbol die (docs/data-formats.md DiceData):
## six entries, each a face as `{symbol id: count}`; a Blank is `{}`. Empty for
## a pip die. The fight engine rolls `faces` only; a generated die also carries
## a lossy token lowering of its faces there (`BagGenerator.lower_face`) so the
## current engine never meets an empty die.
@export var symbol_faces: Array[Dictionary] = []


func face_count() -> int:
	return faces.size()


## Rolls this die with the simulation RNG and returns the face index.
## Equal weights draw with the same call as a uniform die of this many faces.
## Any other weights draw a whole number below the total and walk the faces.
func roll_index(rng: SimRng) -> int:
	assert(not faces.is_empty(), "die %s has no faces" % id)
	if _weights_are_uniform():
		return rng.pick_index(faces.size())
	var total: int = 0
	for w: int in face_weights:
		total += w
	var draw: int = rng.range_int(0, total - 1)
	var acc: int = 0
	for i: int in faces.size():
		acc += face_weights[i]
		if draw < acc:
			return i
	return faces.size() - 1


## True when every face is equally likely: no weights, or every weight is 1.
func _weights_are_uniform() -> bool:
	if face_weights.is_empty():
		return true
	assert(face_weights.size() == faces.size(), "die %s weights do not match its faces" % id)
	var uniform: bool = true
	for w: int in face_weights:
		assert(w >= 1, "die %s has a face weight below 1" % id)
		if w != 1:
			uniform = false
	return uniform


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
