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
## That reset melts butter on the hero's hex and the six adjacent hexes (Overheat).
@export var at_max_melts_butter: bool = false
## Every this many gauge points add 1 damage to the hero's Arts cards (0 = none).
@export var arts_damage_per: int = 0
## At or above this value, the hero loses `drain_hp` at every Bell while
## they can act. 0 means off.
@export var drain_at: int = 0
## HP lost at every Bell while the gauge is at or above `drain_at`.
@export var drain_hp: int = 0
## At max the gauge takes hold: at the next Bell the hero declares this intent
## (aimed at the nearest unit; see IntentData.spares_allies) and cannot act until it
## resolves; then the gauge returns to 0. Null = reset at once.
@export var take_hold_intent: IntentData
