class_name Face
extends RefCounted
## A rolled face sitting in a hero's Tray (dice rules 1).
##
## A face is a list of symbols, each with a count: `{&"force": 2}` or
## `{&"force": 1, &"hook": 1}`. A Blank has no symbols and never enters the Tray.

const FORCE: StringName = &"force"
const MOTION: StringName = &"motion"
const WARD: StringName = &"ward"
const SPRING: StringName = &"spring"
const HOOK: StringName = &"hook"
const FORK: StringName = &"fork"
const POPPET: StringName = &"poppet"
const KEY: StringName = &"key"
const BLANK: StringName = &"blank"

const COMMONS: Array[StringName] = [FORCE, MOTION, WARD, SPRING]
const RARES: Array[StringName] = [HOOK, FORK, POPPET, KEY]
## Every symbol id in label order.
const ALL: Array[StringName] = [FORCE, MOTION, WARD, SPRING, HOOK, FORK, POPPET, KEY]
## A count of this many of one common symbol makes a face bright (dice rules 1.3).
const BRIGHT_COUNT_MIN: int = 2

var uid: int = 0
## Symbol id -> count, counts of 1 or more. Empty for a Blank.
var symbols: Dictionary[StringName, int] = {}
## Die it came from (null for faces a card made). Used by Flip and Set.
var die: DiceData
var added_tick: int = 0
## Dice group whose roll put this face in the Tray. Empty for faces a card made.
var source_group: StringName = &""
## Card that held this face as Collateral, so the Bell that returns it is
## still that card's effect. Empty for every other face.
var held_card: StringName = &""


## Builds a face from a data entry such as {"force": 2} or {"blank": 1}.
static func from_spec(spec: Dictionary) -> Face:
	var f: Face = Face.new()
	f.set_spec(spec)
	return f


## A face carrying `count` of one symbol.
static func of(symbol: StringName, count: int = 1) -> Face:
	var f: Face = Face.new()
	if symbol != BLANK and count > 0:
		f.symbols[symbol] = count
	return f


## Parses a label such as "force_2+hook_1" (or "blank").
static func from_label(text: String) -> Face:
	var f: Face = Face.new()
	for part: String in text.split("+", false):
		var sym: StringName = StringName(part.get_slice("_", 0))
		var n: int = part.get_slice("_", 1).to_int() if part.contains("_") else 1
		if sym != BLANK and n > 0:
			f.symbols[sym] = f.symbols.get(sym, 0) + n
	return f


func set_spec(spec: Dictionary) -> void:
	symbols.clear()
	for k: Variant in spec:
		var sym: StringName = StringName(str(k))
		var n: int = int(spec[k])
		if sym == BLANK or n <= 0:
			continue
		symbols[sym] = symbols.get(sym, 0) + n


func count(symbol: StringName) -> int:
	return symbols.get(symbol, 0)


func has(symbol: StringName) -> bool:
	return symbols.get(symbol, 0) > 0


func force() -> int:
	return count(FORCE)


func is_blank() -> bool:
	return symbols.is_empty()


## The face's rare symbol, or &"" when it has none.
func rare() -> StringName:
	for r: StringName in RARES:
		if has(r):
			return r
	return &""


func has_rare() -> bool:
	return rare() != &""


## Total of every symbol count on the face.
func total() -> int:
	var n: int = 0
	for k: StringName in symbols:
		n += symbols[k]
	return n


## A face with a rare symbol, or 2 or more of one common symbol (dice rules 1.3).
func is_bright(count_min: int = BRIGHT_COUNT_MIN) -> bool:
	if has_rare():
		return true
	for c: StringName in COMMONS:
		if count(c) >= count_min:
			return true
	return false


## Key used to spot Doubles and Jackpots: identical bright faces share it. "" if not bright.
func match_key(count_min: int = BRIGHT_COUNT_MIN) -> String:
	return label() if is_bright(count_min) else ""


## Rough worth of a face by symbol prices, used by Load and by bots to rank faces.
func worth() -> float:
	var w: float = 0.0
	for k: StringName in symbols:
		w += SymbolData.price_of(k) * float(symbols[k])
	return w


## Art and event label: symbols in table order, "force_2+hook_1"; "blank" for a Blank.
func label() -> String:
	if symbols.is_empty():
		return "blank"
	var parts: PackedStringArray = PackedStringArray()
	for k: StringName in ALL:
		if has(k):
			parts.append("%s_%d" % [k, symbols[k]])
	for k: StringName in symbols:
		if not ALL.has(k):
			parts.append("%s_%d" % [k, symbols[k]])
	return "+".join(parts)


## Readable text: "force x2, hook x1"; "blank".
func text() -> String:
	if symbols.is_empty():
		return "blank"
	var parts: PackedStringArray = PackedStringArray()
	for k: StringName in ALL:
		if has(k):
			parts.append("%s x%d" % [k, symbols[k]])
	return ", ".join(parts)


## Adds every symbol of `other` to this face (welding, dice rules 4.5).
func weld(other: Face) -> void:
	for k: StringName in other.symbols:
		symbols[k] = symbols.get(k, 0) + other.symbols[k]


func copy_from(other: Face) -> void:
	symbols = other.symbols.duplicate()
