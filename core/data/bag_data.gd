class_name BagData
extends Resource
## A dice bag: one dice group of a hero's Satchel (docs/rules/dice.md, section 4).
## The starter bag is written by hand in `data/bags/`; every other bag is
## generated (`BagGenerator`) and kept in the campaign save. The campaign's
## pool holds bags by id and count (`CampaignSave`).

## Rarity classes, lowest first. Set from `score` and stored with the bag.
const RARITIES: Array[StringName] = [&"hedge", &"tinkered", &"hexed", &"gilded", &"aetherbound", &"eldritch"]
const MIN_SCORES: Array[int] = [0, 1400, 1650, 1850, 2050, 2400]
## The starter bag: every hero can always take it and it never runs out.
const STARTER_ID: StringName = &"starter"
const COOLDOWN_MIN: float = 2.5
const COOLDOWN_MAX: float = 9.0
const DICE_MAX: int = 3
const COLOURS: Array[StringName] = [&"soot", &"russet", &"ochre", &"mustard", &"moss", &"woad", &"prussian", &"mulberry"]
const PATTERNS: Array[StringName] = [&"checks", &"stripes", &"chevrons", &"dots", &"waves", &"diamonds", &"crosshatch", &"scales"]

@export var id: StringName = &""
## The name shown wherever the bag appears.
@export var name: String = ""
## 1 to 3 dice.
@export var dice: Array[DiceData] = []
@export_range(2.5, 9.0, 0.1) var cooldown_seconds: float = 4.0
## Hidden score; never shown.
@export var score: int = 1200
@export var rarity: StringName = &"hedge"
@export var colour: StringName = &"soot"
@export var pattern: StringName = &"checks"
@export var wear: int = 0


## Rarity class for a score: the last class whose minimum the score reaches.
static func rarity_for_score(p_score: int) -> StringName:
	var out: StringName = RARITIES[0]
	for i: int in RARITIES.size():
		if p_score >= MIN_SCORES[i]:
			out = RARITIES[i]
	return out


func is_starter() -> bool:
	return id == STARTER_ID


## Every rule this bag breaks; empty when it is valid.
func problems() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if id == &"":
		out.append("no id")
	if name == "":
		out.append("no name")
	if dice.is_empty() or dice.size() > DICE_MAX:
		out.append("%d dice, allowed 1 to %d" % [dice.size(), DICE_MAX])
	if cooldown_seconds < COOLDOWN_MIN - 0.0001 or cooldown_seconds > COOLDOWN_MAX + 0.0001:
		out.append("cooldown %s outside %s to %s" % [str(cooldown_seconds), str(COOLDOWN_MIN), str(COOLDOWN_MAX)])
	if not RARITIES.has(rarity):
		out.append("unknown rarity %s" % rarity)
	if not COLOURS.has(colour):
		out.append("unknown colour %s" % colour)
	if not PATTERNS.has(pattern):
		out.append("unknown pattern %s" % pattern)
	return out


## Id of a generated bag: a hash of what the bag is, so the same bag is the
## same id wherever and whenever it is generated.
func content_id() -> StringName:
	var text: String = "%.1f|%d" % [cooldown_seconds, score]
	for die: DiceData in dice:
		var rows: PackedStringArray = PackedStringArray()
		for f: Dictionary in die.symbol_faces:
			var keys: Array = f.keys()
			keys.sort()
			var parts: PackedStringArray = PackedStringArray()
			for k: Variant in keys:
				parts.append("%s%d" % [str(k), int(f[k])])
			rows.append("+".join(parts))
		text += "|" + ",".join(rows)
	return StringName("g%08x%08x" % [text.hash(), (text + "#bag").hash()])


## The bag as plain data, for the campaign save. Generated bags are stored in
## the save, since there is no file for them under `data/bags/`.
func to_dict() -> Dictionary:
	var rows: Array = []
	for die: DiceData in dice:
		var faces: Array = []
		for f: Dictionary in die.symbol_faces:
			faces.append(f.duplicate())
		rows.append(faces)
	return {
		"id": String(id), "name": name, "cooldown": cooldown_seconds, "score": score,
		"rarity": String(rarity), "colour": String(colour), "pattern": String(pattern),
		"wear": wear, "dice": rows,
	}


## A bag from `to_dict()`, or null when `data` is not a valid generated bag.
static func from_dict(data: Variant) -> BagData:
	if not (data is Dictionary):
		return null
	var d: Dictionary = data
	var rows: Variant = d.get("dice", null)
	if not (rows is Array) or (rows as Array).is_empty() or (rows as Array).size() > DICE_MAX:
		return null
	var bag: BagData = BagData.new()
	bag.id = StringName(str(d.get("id", "")))
	bag.name = str(d.get("name", ""))
	bag.cooldown_seconds = float(d.get("cooldown", 0.0))
	bag.score = int(d.get("score", 0))
	bag.rarity = StringName(str(d.get("rarity", "")))
	bag.colour = StringName(str(d.get("colour", "")))
	bag.pattern = StringName(str(d.get("pattern", "")))
	bag.wear = int(d.get("wear", 0))
	for row: Variant in rows as Array:
		if not (row is Array) or (row as Array).size() != 6:
			return null
		var die: DiceData = DiceData.new()
		var faces: Array[Dictionary] = []
		for item: Variant in row as Array:
			if not (item is Dictionary):
				return null
			var face: Dictionary = {}
			if (item as Dictionary).is_empty():
				return null
			for k: Variant in (item as Dictionary):
				var n: Variant = (item as Dictionary)[k]
				if not ((n is int) or (n is float)) or int(n) < 1:
					return null
				face[str(k)] = int(n)
			faces.append(face)
		die.symbol_faces = faces
		die.id = &"gen_d6"
		die.display_name = "Tuned d6"
		bag.dice.append(die)
	if not bag.problems().is_empty():
		return null
	return bag


## The dice group a fight rolls for this bag. The engine rolls pip dice only, so
## a symbol die becomes a transient pip die here (`lower_face`); nothing stores it.

func to_group() -> DiceGroupData:
	var g: DiceGroupData = DiceGroupData.new()
	g.id = id
	g.display_name = name
	for die: DiceData in dice:
		g.dice.append(_pip_die(die) if die.is_symbol_die() else die)
	var atts: Array[StringName] = []
	atts.resize(dice.size())
	atts.fill(&"")
	g.attunements = atts
	g.cooldown_seconds = cooldown_seconds
	g.own_cooldown = true
	return g


## A transient pip die with the faces of symbol die `die`, lowered.
static func _pip_die(die: DiceData) -> DiceData:
	var out: DiceData = DiceData.new()
	out.id = die.id
	out.display_name = die.display_name
	out.material = die.material
	var tokens: PackedStringArray = PackedStringArray()
	for f: Dictionary in die.symbol_faces:
		tokens.append(lower_face(f))
	out.faces = tokens
	return out


## Lowers a symbol face onto the pip tokens the fight engine rolls: Force is
## that many pips, Motion and Ward their token, any rare a star, a Blank
## "blank", Spring a one-pip face. Lossy; the symbol face is what a die is.
static func lower_face(face: Dictionary) -> String:
	if DiceData.is_blank_face(face):
		return "blank"
	for s: Variant in face:
		if not ["force", "motion", "ward", "spring"].has(str(s)):
			return "star"
	if face.has("force"):
		return str(clampi(int(face["force"]), 1, 6))
	if face.has("motion"):
		return "motion"
	if face.has("ward"):
		return "ward"
	return "1"
