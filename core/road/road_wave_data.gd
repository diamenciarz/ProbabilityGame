class_name RoadWaveData
extends Resource
## Monsters a beat places on a Bell (onboarding.md 7: `waves`): one `enemy`
## on each hex in `hexes`, at Fathom 0 and 1-player strength. Bell 0 is placed
## before the beat's first tick.

@export var bell: int = 0
@export var enemy: EnemyData
@export var hexes: Array[Vector2i] = []
