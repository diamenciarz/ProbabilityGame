class_name TideData
extends Resource
## One wave of a campaign fight, at 1 player and Fathom 0.
## `enemy_ids` are catalogue keys. A missing id uses the tide list's fallback.

@export var id: StringName = &""
@export var display_name: String = ""
@export var lesson: String = ""
@export var enemy_ids: PackedStringArray = PackedStringArray()
@export var counts: PackedInt32Array = PackedInt32Array()
## Sum of the authored monsters' threat, at 1 player.
@export var threat: int = 0
## Authored length in Bells. The fight ends when the roster is defeated or
## the battle times out; this value is not a separate timer.
@export var max_bells: int = 8
