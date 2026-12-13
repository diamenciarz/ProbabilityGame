class_name DiceData
extends Resource
## A die type. Saved as .tres under res://data/dice/ (dice rules 2).
##
## Every die is a d6: exactly six faces, each equally likely. Each face maps
## symbol ids to counts, such as {"force": 2} or {"force": 1, "hook": 1};
## a Blank is {"blank": 1}.

const FACE_COUNT: int = 6
const MAX_BLANKS: int = 4
const MAX_RARE_FACES: int = 1
const BLANK: String = "blank"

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


## True for a Blank face: it carries the Blank symbol and nothing else.
static func is_blank_face(spec: Dictionary) -> bool:
	return spec.has(BLANK)


func blank_count() -> int:
	var n: int = 0
	for spec: Dictionary in faces:
		if spec.has(BLANK):
			n += 1
	return n


## True for a face with a rare symbol or `count_min` or more of one common symbol.
func is_bright(index: int, count_min: int = Face.BRIGHT_COUNT_MIN) -> bool:
	return Face.from_spec(faces[index]).is_bright(count_min)


## Every rule this die breaks (dice rules 1 to 3); empty when it is valid.
func problems(rules: RulesData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if id == &"":
		out.append("no id")
	if faces.size() != FACE_COUNT:
		out.append("%d faces, a die has exactly %d" % [faces.size(), FACE_COUNT])
	var rare_faces: int = 0
	for i: int in faces.size():
		var spec: Dictionary = faces[i]
		var problem: String = _face_problem(spec, rules)
		if problem != "":
			out.append("face %d: %s" % [i, problem])
		elif Face.from_spec(spec).has_rare():
			rare_faces += 1
	if blank_count() > MAX_BLANKS:
		out.append("%d Blank faces, at most %d" % [blank_count(), MAX_BLANKS])
	if rare_faces > MAX_RARE_FACES:
		out.append("%d rare faces, at most %d" % [rare_faces, MAX_RARE_FACES])
	return out


## What is wrong with one face spec, or "" if nothing is.
static func _face_problem(spec: Dictionary, rules: RulesData) -> String:
	if spec.is_empty():
		return "no symbols (a Blank is {\"blank\": 1})"
	var rares: int = 0
	var commons: int = 0
	for key: Variant in spec:
		if not key is String:
			return "symbol key %s is not a string" % str(key)
		var s: SymbolData = rules.symbol(StringName(key as String))
		if s == null:
			return "unknown symbol %s" % key
		if not spec[key] is int or int(spec[key]) < 1:
			return "%s count %s is not a whole number of 1 or more" % [key, str(spec[key])]
		if s.kind == SymbolData.Kind.RARE:
			rares += 1
		elif s.kind == SymbolData.Kind.COMMON:
			commons += 1
	if spec.has(BLANK):
		return "" if spec.size() == 1 and int(spec[BLANK]) == 1 else "a Blank is {\"blank\": 1} and nothing else"
	if rares > 1:
		return "more than one rare symbol"
	if rares == 1 and commons == 0:
		return "a rare symbol must share its face with a common one"
	return ""
