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
## The standard mix for this tide: what it fights when the party plays with
## Skip lessons (first-night.md 2.1). Same authored threat as the lesson mix,
## without singling out one idea. Empty: the lesson mix is also the standard.
@export var standard_enemy_ids: PackedStringArray = PackedStringArray()
@export var standard_counts: PackedInt32Array = PackedInt32Array()


## Enemy ids for this tide: the standard mix when `standard` and one is
## authored, else the lesson mix.
func mix_ids(standard: bool) -> PackedStringArray:
	return standard_enemy_ids if standard and not standard_enemy_ids.is_empty() else enemy_ids


## Counts parallel to `mix_ids(standard)`.
func mix_counts(standard: bool) -> PackedInt32Array:
	return standard_counts if standard and not standard_enemy_ids.is_empty() else counts
