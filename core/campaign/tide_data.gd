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
## Bells from the Bell this wave surfaces before the next wave is due.
## 0 means no bell cap. The fight still ends only when every wave is
## defeated, the heroes fall, or the battle times out.
@export var max_bells: int = 8
