class_name DiceGroupData
extends Resource
## A dice group: dice rolled together as one action, sharing one cooldown.
## Saved under res://data/dice_groups/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var dice: Array[DiceData] = []
## Element each die is attuned to, parallel to `dice`. Empty for dice
## without Essence faces.
@export var attunements: Array[StringName] = []
@export_range(0.0, 60.0, 0.5, "or_greater") var cooldown_seconds: float = 4.0


func attunement(index: int) -> StringName:
	return attunements[index] if index < attunements.size() else &""
