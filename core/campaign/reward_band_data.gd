class_name RewardBandData
extends Resource
## Which reward kinds open after a cleared fight (1-based fight number).

@export var after_fight: int = 1
@export var cards: bool = true
@export var card_choices: int = 3
@export var dice: bool = false
@export var dice_choices: int = 2
@export var etchings: bool = false
@export var etching_choices: int = 2
@export var relics: bool = false
@export var relic_choices: int = 2
