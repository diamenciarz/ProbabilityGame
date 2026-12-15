class_name RoadRollData
extends Resource
## A loaded roll (onboarding.md 7: `loaded_rolls`): the next roll of `group`
## shows `faces` (one face label per die, in order: "force_2", "ward_1",
## "motion_1+force_1") instead of rolling. `at_seconds` above 0 holds the
## group's first roll until then. With `kit_faces`, the faces are the
## walker's kit's `socket_faces` (Out the Door).

## "class_dice" or a bag id ("satchel").
@export var group: StringName = &"class_dice"
@export var at_seconds: float = 0.0
@export var faces: PackedStringArray = PackedStringArray()
@export var kit_faces: bool = false
