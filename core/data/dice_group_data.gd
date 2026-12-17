class_name DiceGroupData
extends Resource
## A dice group: dice rolled together as one action, sharing one cooldown.
## Saved under res://data/dice_groups/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var dice: Array[DiceData] = []
@export_range(0.0, 60.0, 0.5, "or_greater") var cooldown_seconds: float = 4.0
## True for a bag from the campaign's pool: it reloads after `cooldown_seconds`
## (docs/rules/dice.md 4.1). A class's own Satchel group leaves this false and
## reloads by the rules' bag reload table.
@export var own_cooldown: bool = false


## Seconds this group waits once every die of its roll is used or Blank, when it is a bag.
func reload_seconds(rules: RulesData) -> float:
	if own_cooldown:
		return cooldown_seconds
	return BagPrice.reload_seconds(rules, dice.size())
