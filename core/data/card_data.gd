class_name CardData
extends Resource
## A card (ability) definition. Saved as .tres under res://data/cards/.

## Stable id used in saves, network messages and other data files.
@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Dice rolled when the card is played.
@export var dice: Array[DiceData] = []
## Cards in the same group share one cooldown.
@export var cooldown_group: StringName = &""
## Seconds the cooldown group is locked after this card executes.
@export_range(0.0, 60.0, 0.1, "or_greater") var cooldown_seconds: float = 0.0
## Seconds between the telegraph and the effect.
@export_range(0.0, 10.0, 0.1, "or_greater") var telegraph_seconds: float = 0.0
## Range in hexes. 0 means self only.
@export_range(0, 20, 1, "or_greater") var range_hexes: int = 1
@export var icon: Texture2D
