class_name RoutineData
extends Resource
## A fixed sequence of 2 to 4 steps (core rules 6.6). Conditions are all
## optional. A condition left at its unset value is not checked, and every
## condition that is set must hold. The first routine of a monster sets none.

@export var id: StringName = &""
@export var display_name: String = ""
## Subtitle shown with the tell. Also the key's caption in the Codex.
@export var tell_caption: String = ""
## Share among the routines whose conditions hold. Boss phases ignore this
## and play `steps` in list order. 0 is never chosen.
@export var weight: int = 1
@export var steps: Array[RoutineStepData] = []
## Not chosen twice in a row unless it is the only routine whose conditions hold.
@export var no_repeat: bool = false
## A hero within this many hexes, after the monster's step-1 move. -1 = unset.
@export var hero_within: int = -1
## No hero within this many hexes. -1 = unset.
@export var no_hero_within: int = -1
## At least `heroes_at_least` heroes within this many hexes. -1 = unset.
@export var heroes_within: int = -1
@export var heroes_at_least: int = 2
## At least one hero within this many hexes is free of Dread. -1 = unset.
@export var dread_free_within: int = -1
## HP strictly below this percent of max HP (`hp * 100 < percent * max_hp`). 0 = unset.
@export var hp_below_percent: int = 0
## HP at least this percent of max HP. 0 = unset.
@export var hp_at_least_percent: int = 0
## At least `allies_at_least` other monsters within this many hexes. -1 = unset.
@export var allies_within: int = -1
@export var allies_at_least: int = 1
## Units of any team, other than the monster, in the first step that has
## offsets. Counted from the hex step 1's move reaches. 0 = unset.
@export var units_in_area_at_least: int = 0
@export var self_status: StringName = &""
@export var self_status_at_least: int = 1
## A Snap step of this routine is still allowed by the Snap limit when the
## routine would reach it.
@export var needs_snap: bool = false
