class_name ModifierData
extends Resource
## An Omen, Easing, Burden or Boon (core rules 12, 16.7).

enum Kind { OMEN, EASING, BURDEN, BOON }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.OMEN
## Reward change in percent (+20, -25 ...).
@export var reward_percent: int = 0
## 0 = unchanged.
@export var bell_seconds: float = 0.0
@export var extra_wellsprings: int = 0
@export var undamaged_monster_heal: int = 0
@export var no_revive: bool = false
## Percent of damage hero cards deal to allies (100 = full).
@export var friendly_damage_percent: int = 100
@export var no_harmful_ally_status: bool = false
## Real-time speed in percent; ignored by the headless simulation.
@export var game_speed_percent: int = 100
@export var face_lifetime_seconds: float = 0.0
@export var revive_seconds: float = 0.0
@export var revive_hp: int = 0
## Per-player: cooldown length in percent (115 = 15% longer).
@export var cooldown_percent: int = 100
## Bad Luck: the last face of each of the player's dice counts as a Blank.
@export var last_face_blank: bool = false
@export var max_hp_percent: int = 100
