class_name RoadObjectData
extends Resource
## Objects of the hero's own that stand on the board when a beat starts
## (README section 5: a lamp, a wheel, lambs): one `summon` on each hex in
## `hexes`, owned by the hero as if their own card had placed it. In a
## RoadKitData, `beat` names the Out the Door beat it belongs to; in a
## RoadBeatData it is ignored.

@export var summon: SummonData
@export var hexes: Array[Vector2i] = []
@export var beat: int = 0
