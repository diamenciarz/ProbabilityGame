class_name BagData
extends Resource
## A dice bag: one dice group of a hero's Satchel (docs/rules/dice.md, section 4).
## Hand-written bags live in `data/bags/`. The campaign's pool holds them by id
## and count (`CampaignSave`).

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


## The dice group a fight rolls for this bag.
func to_group() -> DiceGroupData:
	var g: DiceGroupData = DiceGroupData.new()
	g.id = id
	g.display_name = name
	g.dice = dice.duplicate()
	var atts: Array[StringName] = []
	atts.resize(dice.size())
	atts.fill(&"")
	g.attunements = atts
	g.cooldown_seconds = cooldown_seconds
	g.own_cooldown = true
	return g
