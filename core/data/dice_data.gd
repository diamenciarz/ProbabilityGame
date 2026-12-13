class_name DiceData
extends Resource
## A die type. Saved as .tres under res://data/dice/.
##
## A die has one of two face tables, and the fight engine reads only the first:
## - `faces` (with `face_weights`): the pip tokens the engine rolls today.
##   "1".."6" are Pips, "X" is an Essence of the die's attuned element (set per
##   die in a DiceGroupData), and "motion", "ward", "star", "blank", "crack" are
##   the other face categories.
## - `symbol_faces`: the symbol dice of dice rules 2. Every such die is a d6 of
##   six equally likely faces, each mapping symbol ids to counts, such as
##   {"force": 2} or {"force": 1, "hook": 1}; a Blank is {"blank": 1}. Dice
##   under data/dice with a `symbol_faces` table have no `faces`, and the
##   other way round.

const FACE_COUNT: int = 6
const MAX_BLANKS: int = 4
const MAX_RARE_FACES: int = 1
const BLANK: String = "blank"

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
## One token per face, in face order.
@export var faces: PackedStringArray = PackedStringArray()
## Weight of each face, by index. Whole numbers of 1 or more.
## Empty means every face weighs 1.
@export var face_weights: PackedInt32Array = PackedInt32Array()
## The six symbol faces, in face order (dice rules 2). Empty for a pip die.
@export var symbol_faces: Array[Dictionary] = []
## Body material for art and sound (iron, brass, copper, bone, moonstone, coin).
@export var material: StringName = &"iron"
@export var icon: Texture2D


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


## True for a symbol die: it has a `symbol_faces` table.
func is_symbol_die() -> bool:
	return not symbol_faces.is_empty()


## Rolls this symbol die with the simulation RNG and returns the face index, 0 to 5.
## Every face is equally likely.
func roll_symbol_index(rng: SimRng) -> int:
	assert(not symbol_faces.is_empty(), "die %s has no symbol faces" % id)
	return rng.pick_index(symbol_faces.size())


## True for a Blank face: it carries the Blank symbol and nothing else.
static func is_blank_face(spec: Dictionary) -> bool:
	return spec.has(BLANK)


## True for a face with a rare symbol (`symbols` is RulesData.symbols).
static func has_rare(spec: Dictionary, rules: RulesData) -> bool:
	for key: Variant in spec:
		var s: SymbolData = rules.symbol(StringName(key as String))
		if s != null and s.is_rare():
			return true
	return false


## True for a face with a rare symbol or `rules.bright_count_min` or more of one common symbol
## (dice rules 1.3).
static func is_bright_face(spec: Dictionary, rules: RulesData) -> bool:
	if has_rare(spec, rules):
		return true
	for key: Variant in spec:
		var s: SymbolData = rules.symbol(StringName(key as String))
		if s != null and s.kind == SymbolData.Kind.COMMON and int(spec[key]) >= rules.bright_count_min:
			return true
	return false


func is_bright(index: int, rules: RulesData) -> bool:
	return is_bright_face(symbol_faces[index], rules)


## How many of the symbol die's faces are Blank.
func blank_count() -> int:
	var n: int = 0
	for spec: Dictionary in symbol_faces:
		if is_blank_face(spec):
			n += 1
	return n


## Every rule this symbol die breaks (dice rules 1 to 3); empty when it is valid.
func symbol_problems(rules: RulesData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if id == &"":
		out.append("no id")
	if not faces.is_empty() or not face_weights.is_empty():
		out.append("has pip faces as well as symbol faces")
	if symbol_faces.size() != FACE_COUNT:
		out.append("%d faces, a die has exactly %d" % [symbol_faces.size(), FACE_COUNT])
	var rare_faces: int = 0
	for i: int in symbol_faces.size():
		var spec: Dictionary = symbol_faces[i]
		var problem: String = _face_problem(spec, rules)
		if problem != "":
			out.append("face %d: %s" % [i, problem])
		elif has_rare(spec, rules):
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
