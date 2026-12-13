class_name RoutineStepData
extends Resource
## One step of a monster routine (core rules 6.6). Declared as that Bell's
## single intent. A quiet step has an intent with no offsets.

enum Kind { ATTACK, GUARD, QUIET }

@export var kind: Kind = Kind.ATTACK
@export var intent: IntentData
## Declared instead when this step is Dread and no hero in range is free of Dread.
@export var fallback_intent: IntentData
## The monster does not move before declaring this step.
@export var rooted: bool = false
## Keeps the facing of the previous step, including a rotation a hero gave it.
@export var same_facing: bool = false
## Aims at the hero step 1 targeted (or the first attack, when step 1 was quiet).
@export var same_target: bool = false
## Reuses the previous step's marked centre. Offsets are applied to that centre.
@export var same_hexes: bool = false
## The routine's payoff. Never step 1. Telemetry and the Codex read this.
@export var is_payoff: bool = false
## Old Gloam's toll big hit. The telegraph is `gloam_toll_warning_percent`
## of the normal warning, in ticks, and it resolves on that tick.
@export var toll_big_hit: bool = false
## A wind-up: play the routine's tell again when this step is declared.
@export var replay_tell: bool = false
