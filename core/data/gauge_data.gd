class_name GaugeData
extends Resource
## A class gauge such as the Stoker's Boiler or the Half-Drowned's Corruption.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_value: int = 10
## Gain per point of HP lost.
@export var per_damage_taken: int = 0
## Gain per Crack rolled.
@export var per_crack: int = 0
## Cracks cause no Backlash for this class.
@export var cracks_skip_backlash: bool = false
## Cracks stay in the Tray instead of being discarded.
@export var cracks_stay_in_tray: bool = false
## Fired when the gauge reaches max_value, then the gauge resets to 0.
@export var at_max_adjacent_damage: int = 0
@export var at_max_self_damage: int = 0
