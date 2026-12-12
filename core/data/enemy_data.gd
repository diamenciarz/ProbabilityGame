class_name EnemyData
extends Resource
## A monster type (core rules 9.1, 16.6). Saved under res://data/enemies/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: int = 1
@export var threat: int = 1
## Hexes moved per Bell.
@export var move: int = 1
@export var canal_born: bool = false
## Elites and bosses get HP scaling and may use Snap intents.
@export var elite: bool = false
## Main intent, declared every Bell (Slow ones block new declarations).
@export var intent: IntentData
## Optional Snap intent (elites only).
@export var snap_intent: IntentData
