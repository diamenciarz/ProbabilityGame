class_name StatusData
extends Resource
## A status (core rules 9, elements.md). Behaviour is chosen by the fields
## set; every number is here. Saved under res://data/statuses/.

@export var id: StringName = &""
@export var display_name: String = ""
## Element that applies this status ("" = none).
@export var element: StringName = &""
## Harmful statuses are not applied to allies under the Gentle Fire easing.
@export var harmful: bool = true
## Lasts this many Bells (0 = no timer).
@export var duration_bells: int = 0
## Longest timer one application can set, in Bells (0 = no cap). Curdled stacks to 3.
@export var max_bells: int = 0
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
## When this status runs out of Bells, the unit bursts its burst_on_death
## status (Proving) at once: it and every adjacent unit take damage equal to
## the stacks (Spore Bloom).
@export var bursts_on_end: bool = false
## Extra heal_per_bell while the unit stands in or beside a canal hex.
@export var canal_heal_bonus: int = 0
## Each live intent resolves this many Bells later, once per intent.
@export var delays_intents_bells: int = 0
## Rotates aimed intents this many 60° steps (on heroes: the next aimed card).
@export var rotates_aimed_steps: int = 0
## Every aimed intent declared while this status lasts is rotated.
@export var rotates_declared_steps: int = 0
## Damage taken per hit is reduced by this much.
@export var damage_taken_reduction: int = 0
## Self-sourced hits (the holder hitting themselves, Recoil, Backlash) are
## not reduced. Overheat is one of those hits.
@export var reduction_skips_self: bool = false
## The reduction works only while the holder stands in or beside a canal hex (Oilskins).
@export var reduction_needs_canal: bool = false
## At each Bell the holder ends in a canal hex, they gain this much Ward (Oilskins).
@export var canal_bell_ward: int = 0
## On the player (a Rite): at each Bell, every monster standing between two of
## their `line_summon` objects (a lamp line) takes `line_damage` plus the Rite's
## power and gains `line_stacks` of `line_status`; with power above 0 it also
## gains `line_power_status` (Gas Curfew).
@export var line_summon: StringName = &""
@export var line_damage: int = 0
@export var line_status: StringName = &""
@export var line_stacks: int = 1
@export var line_power_status: StringName = &""
## Other living heroes within this many hexes take `damage_taken_reduction`
## less from each hit that is not their own, and the holder takes that much
## instead. 0 does not guard. Ward on the holder can absorb the redirected hit.
@export var ally_guard_range: int = 0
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
## A negative value slows them.
@export var cooldown_speed_percent: int = 0
## Holder heals this much at each Bell (step 5).
@export var heal_per_bell: int = 0
## Holder's hits deal this much more damage.
@export var damage_dealt_bonus: int = 0
## Terrain statuses: Canal-born units cannot enter the hex.
@export var terrain_blocks_canal_born: bool = false
## Terrain statuses: units entering or starting a Bell on the hex gain this status.
@export var terrain_applies_status: StringName = &""
## Terrain: a unit that enters a hex of it takes this much damage (Tap the Slag's glow).
@export var terrain_enter_damage: int = 0
## On the player: their summons' `bell_status_radius` grows by this much...
@export var summon_radius_bonus: int = 0
## ...and monsters in range also gain this status each Bell.
@export var summon_extra_status: StringName = &""
@export var summon_extra_stacks: int = 0
## On the player: units their cards damage gain this status.
@export var hits_apply_status: StringName = &""
@export var hits_apply_stacks: int = 0
## On the player: heal when a unit carrying this status dies within the radius.
@export var heal_on_death_of: StringName = &""
@export var heal_on_death_radius: int = 0
@export var heal_on_death_amount: int = 0
## On the player: their summons with at least `flock_min_adjacent` adjacent
## summons of the same kind take no Bump damage and attack for `flock_damage`
## (0 = unchanged) with `flock_status_stacks` of their status (0 = unchanged).
@export var flock_min_adjacent: int = 0
@export var flock_damage: int = 0
@export var flock_status_stacks: int = 0
@export var flock_no_bump: bool = false
## Binds two units (Binding Contract): damage dealt to one is dealt to the
## other too, credited to the binding card (no chains).
@export var shares_damage: bool = false

@export_group("Bellringer, Affineur, Scrap Shepherd")
## The unit cannot be pushed or pulled while it has this status (Rind Wrap).
@export var immovable: bool = false
## Pungent Rind: monsters within this many hexes of the hero at a Bell declare
## aimed and single-target intents at the hero when they can reach them.
@export var taunt_radius: int = 0
## Count the Changes: at each Bell, every hero within `bell_hasten_radius`
## has the locked hand slot with the most time left Hastened this many tenths of a second.
@export var bell_hasten_tenths: int = 0
@export var bell_hasten_radius: int = 0
## Bellwether: the owner's other summons move towards this summon instead of the nearest monster.
@export var leads_flock: bool = false
## At each Bell, every monster adjacent to the unit gains this status (1 stack).
@export var bell_status_adjacent_monsters: StringName = &""
## Policy: once per Bell, when the holder loses HP, they gain a face of this
## much Force (0 = off) and the status's source gains `insurer_ward_faces` Ward 1 faces.
@export var insured_force_face: int = 0
@export var insurer_ward_faces: int = 0
## The holder's gauge cannot rise above this (0 = no cap); gain past it is lost (Remember Her).
@export var gauge_cap: int = 0
## The holder's gauge costs no HP at the Bell (Remember Her).
@export var stops_gauge_drain: bool = false
