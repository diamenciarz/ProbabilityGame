class_name ClassData
extends Resource
## A hero class (classes/overview.md). Saved under res://data/classes/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: int = 20
@export var class_dice: DiceGroupData
@export var satchel_dice: DiceGroupData
## Bags after the first, in belt order. The first bag is satchel_dice.
@export var extra_bags: Array[DiceGroupData] = []
## 0 = rules default.
@export var tray_size: int = 0
@export var gauge: GaugeData
@export var push_immune: bool = false
## May stand in canal hexes and takes no canal damage.
@export var canal_walker: bool = false
## Fine Print: hexes within which this class sees the intent a monster
## plans to declare at the next Bell. 0 means the class has none.
@export var fine_print_range: int = 0
## When this class redirects an aimed intent and no other monster stands in
## that aim, the hit lands on the monster that made it for this percent of
## its monster damage. Rounded down, the same way Brace halves damage
## (`damage * percent / 100`). 0 leaves a redirect that hits nobody.
@export var redirect_self_percent: int = 0
## HP lost on every second Move that ends in a canal hex. The first, third
## and so on are free. 0 means off. The Lockkeeper's is 1.
@export var canal_swim_cost: int = 0
## HP lost at every Bell for each Crack still in the Tray. 0 means off.
@export var crack_interest_self: int = 0
## Cracks stay in the Tray. `crack_debt_hp` and `crack_debt_time` choose
## which parts of Backlash still apply. Off uses the gauge's Crack rules,
## or ordinary Backlash when the class has no gauge.
@export var crack_debt: bool = false
## With `crack_debt`, a Crack still deals Backlash HP.
@export var crack_debt_hp: bool = false
## With `crack_debt`, a Crack still adds the Backlash cooldown.
@export var crack_debt_time: bool = false
## HP healed when an intent this hero redirected resolves. 0 means off.
@export var redirect_heal: int = 0
## Ward gained each time this hero redirects an aimed intent. It lasts
## until the next Bell, like any Ward. 0 means off.
@export var redirect_ward: int = 0
## Resonance: seconds removed from the Satchel cooldown at every Bell. 0 = off.
@export var resonance_seconds: float = 0.0
## Hand slots (keepsakes included).
@export var hand_size: int = 5
## Keepsake cards: each fills one hand slot permanently and returns to it
## after its cooldown. Never in the deck.
@export var keepsakes: Array[CardData] = []
## Starter deck (keepsakes not counted). Arts, Rites and Calls mixed.
@export var deck: Array[CardData] = []
## The class's own Move (core rules 3.1). Without one the hero uses the
## rules' step.
@export var move: MoveData

## Hero clock ids. The Move clock is always present. A dice slot is present
## only when this class has that group.
const MOVE_GROUP: StringName = &"move"
const CLASS_DICE_GROUP: StringName = &"class_dice"
const SATCHEL_GROUP: StringName = &"satchel"


## Move, then each dice group this class actually has.
func group_ids() -> Array[StringName]:
	var ids: Array[StringName] = [MOVE_GROUP]
	ids.append_array(dice_group_ids())
	return ids


## Dice clocks for this class, class group then bags in belt order.
func dice_group_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if class_dice != null:
		ids.append(CLASS_DICE_GROUP)
	ids.append_array(bag_ids())
	return ids


## Bags in belt order. The first is the Satchel group.
func bag_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if satchel_dice != null:
		ids.append(SATCHEL_GROUP)
	for i: int in extra_bags.size():
		if extra_bags[i] != null:
			ids.append(bag_group_id(i + 1))
	return ids


## `0` is the Satchel. Later bags are `bag_2`, `bag_3`, and so on.
static func bag_group_id(index: int) -> StringName:
	if index <= 0:
		return SATCHEL_GROUP
	return StringName("bag_%d" % (index + 1))


func is_bag(group_id: StringName) -> bool:
	return bag_ids().has(group_id)


## What a Lantern Ghost may still roll: every bag, when the class has one.
func ghost_dice_groups() -> Array[StringName]:
	return bag_ids()


func dice_group(group_id: StringName) -> DiceGroupData:
	if group_id == CLASS_DICE_GROUP:
		return class_dice
	if group_id == SATCHEL_GROUP:
		return satchel_dice
	for i: int in extra_bags.size():
		if bag_group_id(i + 1) == group_id:
			return extra_bags[i]
	return null
