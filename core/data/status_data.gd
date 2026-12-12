class_name StatusData
extends Resource
## A status (core rules 9, elements.md). Behaviour is chosen by the fields
## set; every number is here. Saved under res://data/statuses/.

@export var id: StringName = &""
@export var display_name: String = ""
## Element whose combos this status takes part in ("" = none).
@export var element: StringName = &""
## Harmful statuses are not applied to allies under the Gentle Fire easing.
@export var harmful: bool = true
## Lasts this many Bells (0 = no timer).
@export var duration_bells: int = 0
## Applied, acted on and gone at once (Lulled, Blotted on monsters).
@export var instant: bool = false
@export var max_stacks: int = 1
@export var decay_per_bell: int = 0
@export var growth_per_bell: int = 0
@export var extra_damage_taken_per_stack: int = 0
@export var extra_damage_if_canal_born: int = 0
@export var blocks_healing: bool = false
@export var blocks_own_movement: bool = false
## Next hit gains this much damage, then the status ends.
@export var next_hit_bonus: int = 0
## Vent at this many stacks (0 = never).
@export var vent_at_stacks: int = 0
@export var vent_damage: int = 0
@export var vent_push: int = 0
@export var burst_on_death: bool = false
## Each live intent resolves this many Bells later, once per intent.
@export var delays_intents_bells: int = 0
## Rotates aimed intents this many 60° steps (on heroes: the next aimed card).
@export var rotates_aimed_steps: int = 0
## Every aimed intent declared while this status lasts is rotated.
@export var rotates_declared_steps: int = 0
## Damage taken per hit is reduced by this much.
@export var damage_taken_reduction: int = 0
## Extra gauge gained per hit taken.
@export var gauge_per_hit_taken: int = 0
## Units that damage the holder gain this status.
@export var attacker_status: StringName = &""
@export var attacker_stacks: int = 0
## While present, the named status neither decays nor grows.
@export var freezes_status: StringName = &""
## Ends when the named status ends.
@export var ends_with: StringName = &""
## Cooldowns of the holder run this much faster, in percent (25 = 1.25x).
@export var cooldown_speed_percent: int = 0
## Holder heals this much at each Bell (step 5).
@export var heal_per_bell: int = 0
## Holder's hits deal this much more damage.
@export var damage_dealt_bonus: int = 0
## Terrain statuses: Canal-born units cannot enter the hex.
@export var terrain_blocks_canal_born: bool = false
## Terrain statuses: units entering or starting a Bell on the hex gain this status.
@export var terrain_applies_status: StringName = &""
