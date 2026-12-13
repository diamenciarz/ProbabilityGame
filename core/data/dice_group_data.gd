class_name DiceGroupData
extends Resource
## A dice group: dice rolled together as one action, sharing one cooldown.
## Saved under res://data/dice_groups/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var dice: Array[DiceData] = []
## The same group in symbol dice (dice rules 2), in the order of `dice`. Cooldown
## and bag rules are shared. Empty for a group with no symbol version.
@export var symbol_dice: Array[DiceData] = []
## Element each die is attuned to, parallel to `dice`. Empty for dice
## without Essence faces.
@export var attunements: Array[StringName] = []
@export_range(0.0, 60.0, 0.5, "or_greater") var cooldown_seconds: float = 4.0
## True for a bag from the campaign's pool: it reloads after `cooldown_seconds`
## (docs/rules/dice.md 4.1). A class's own Satchel group leaves this false and
## reloads by the rules' bag reload table.
@export var own_cooldown: bool = false


## Seconds this group waits after its last face is spent, when it is a bag.
func reload_seconds(rules: RulesData) -> float:
	if own_cooldown:
		return cooldown_seconds
	return BagPrice.reload_seconds(rules, dice.size())


func attunement(index: int) -> StringName:
	return attunements[index] if index < attunements.size() else &""
