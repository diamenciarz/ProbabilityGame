class_name Face
extends RefCounted
## A rolled face sitting in a hero's Tray (core rules 4).

enum Kind { PIPS, ESSENCE, MOTION, WARD, STAR, BLANK, CRACK }

var uid: int = 0
var kind: Kind = Kind.BLANK
var pips: int = 0
var element: StringName = &""
## Die it came from (null for bonus Stars). Used by Reroll and Flip.
var die: DiceData
var die_element: StringName = &""
var added_tick: int = 0
var expires_tick: int = 0
## Dice group whose roll put this face in the Tray (a bag or the class dice). Empty for Stars and gifted faces.
var source_group: StringName = &""


static func from_token(token: String, attuned: StringName) -> Face:
	var f: Face = Face.new()
	if token.is_valid_int():
		f.kind = Kind.PIPS
		f.pips = token.to_int()
		return f
	match token.to_lower():
		"x":
			f.kind = Kind.ESSENCE
			f.element = attuned
		"motion":
			f.kind = Kind.MOTION
		"ward":
			f.kind = Kind.WARD
		"star":
			f.kind = Kind.STAR
		"crack":
			f.kind = Kind.CRACK
		_:
			f.kind = Kind.BLANK
	return f


## Key used to spot Doubles and Jackpots; "" if the face cannot match.
func match_key(min_pips: int) -> String:
	if kind == Kind.ESSENCE:
		return "e:" + String(element)
	if kind == Kind.PIPS and pips >= min_pips:
		return "p:%d" % pips
	return ""


## Rough worth of a face, used by Load to keep the better of two rolls.
func worth() -> int:
	match kind:
		Kind.STAR:
			return 10
		Kind.PIPS:
			return pips
		Kind.ESSENCE:
			return 4
		Kind.MOTION, Kind.WARD:
			return 2
		Kind.CRACK:
			return -1
	return 0


func label() -> String:
	match kind:
		Kind.PIPS:
			return str(pips)
		Kind.ESSENCE:
			return "essence:" + String(element)
	return String(Kind.keys()[kind]).to_lower()


func copy_from(other: Face) -> void:
	kind = other.kind
	pips = other.pips
	element = other.element
