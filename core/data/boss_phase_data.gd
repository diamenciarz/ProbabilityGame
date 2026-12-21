class_name BossPhaseData
extends Resource
## One phase of a boss (Night 1: Old Gloam). The boss enters this phase when
## its HP is strictly below `hp_below_percent` (`hp * 100 < percent * max_hp`).

@export var id: StringName = &""
@export var display_name: String = ""
## The phase is active once HP is below this percent of max HP.
@export var hp_below_percent: int = 100
@export var intent: IntentData
@export var alternate_intent: IntentData
@export var snap_intent: IntentData
@export var guards: Array[GuardData] = []
## Declared at once when the phase begins. Null on the starting phase.
## Unused when `routines` is set: the first routine's first step is the opening.
@export var opening_intent: IntentData
## Played in listed order. The first starts at the phase break (or at Bell 0).
@export var routines: Array[RoutineData] = []
@export var adds: BossAddsData
## Stops further surfacing and drops adds that have not come up yet.
@export var seal_wellsprings: bool = false
## The next phase waits until this phase's Mould shatters, even if HP has
## already dropped (the Unrung stays Moulded until a body breaks the mould).
@export var hold_until_mould_break: bool = false
