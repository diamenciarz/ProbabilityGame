class_name DiceData
extends Resource
## A die type. Saved as .tres under res://data/dice/ (dice rules 2).
##
## Every die is a d6: exactly six faces, each equally likely. Each face maps
## symbol ids to counts, such as {"force": 2} or {"force": 1, "hook": 1};
## a Blank is {"blank": 1}.

const FACE_COUNT: int = 6
const MAX_BLANKS: int = 4

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
## Six entries, in face order.
@export var faces: Array[Dictionary] = []
## Body material for art and sound (iron, brass, copper, bone, moonstone, coin).
@export var material: StringName = &"iron"
@export var icon: Texture2D


func face_count() -> int:
	return faces.size()


## Rolls this die with the simulation RNG and returns the face index.
func roll_index(rng: SimRng) -> int:
	assert(not faces.is_empty(), "die %s has no faces" % id)
	return rng.pick_index(faces.size())


## A new Face for face `index`, tied to this die.
func make_face(index: int) -> Face:
	var f: Face = Face.from_spec(faces[index])
	f.die = self
	return f


## Lowest and highest Force among the faces that carry Force, used by Flip. (0, 0) if none.
func force_range() -> Vector2i:
	var lo: int = 0
	var hi: int = 0
	for spec: Dictionary in faces:
		var n: int = int(spec.get("force", 0))
		if n > 0:
			lo = n if lo == 0 else mini(lo, n)
			hi = maxi(hi, n)
	return Vector2i(lo, hi)


func blank_count() -> int:
	var n: int = 0
	for spec: Dictionary in faces:
		if Face.from_spec(spec).is_blank():
			n += 1
	return n


## True for a face with a rare symbol or `count_min` or more of one common symbol.
func is_bright(index: int, count_min: int = Face.BRIGHT_COUNT_MIN) -> bool:
	return Face.from_spec(faces[index]).is_bright(count_min)
