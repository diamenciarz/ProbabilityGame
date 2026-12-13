class_name BagRarityData
extends Resource
## One bag rarity class (docs/rules/dice.md 8.5, art guide 24.7). A bag's class
## is the last entry of `BagGenData.rarity_classes` whose `min_score` the bag's
## score reaches.

@export var id: StringName = &""
@export var display_name: String = ""
## Lowest hidden score of the class.
@export var min_score: int = 0
## Rivets on the tag, 1 to 6; they carry the class in grayscale.
@export_range(1, 6) var rivets: int = 1
## Art id of the tag and drawstring set (`assets/dice/rarity/`).
@export var tag: StringName = &""
## Art id of the reveal sting.
@export var reveal_sound: StringName = &""
