class_name WaveData
extends Resource
## One later wave of a fight, at 1 player and Fathom 0.
## Counts scale like an exact-mix encounter. `max_bells` of 0 means no bell cap.

@export var id: StringName = &""
@export var max_bells: int = 0
@export var enemies: Array[EnemyData] = []
@export var counts: PackedInt32Array = PackedInt32Array()
