class_name RoadGoalData
extends Resource
## One counter a Road at Dusk beat must reach (onboarding.md 7: `win` and
## `gold`). RoadRunner keeps every counter while the beat runs; a beat succeeds
## once every `win` goal holds, and earns its Gold lamp when every `gold` goal
## also holds at that moment. RoadRunner.COUNTERS lists the names; the fields
## below narrow the counters that read them.
##
## Counters: all_down (every monster down and no wave still to come), spots
## (work spots stood beside), charges (Force basic uses), covers (Ward basic
## uses), bag_reloads, card_plays (`card`, `min_hits`, `kills`, `with_face`,
## `force_at_least`, `rolls_at_least`), class_moves (`move_id`, `min_hits`,
## `out_of_telegraph`), dodged (telegraphs on the hero left before they
## landed), answers, skid_hits (skidding monsters that hit something),
## status_combo (monsters carrying every one of `statuses` at once),
## overheats (`min_hits`), ally_home, no_hp_lost, ally_untouched, hp_above
## (`percent` of max HP still left), events (Battle events of type `event`,
## narrowed by `key`, `actor_role`, `target_role` and `min_amount`), hits
## (damage the hero's cards and Moves deal to monsters: `card`, `enemy`,
## `statuses`, `min_amount`), kills (monsters the hero's hits kill: `card`,
## `enemy`, `statuses`, `gauge_at_least`).
##
## `card_plays` with `statuses` counts only the hits on monsters carrying all
## of them; `stacks_at_least` asks that many stacks of each. A goal with
## `at_most` 0 or more also fails once its counter passes it ("never").

@export var counter: StringName = &""
@export var at_least: int = 1
## The counter may be at most this (-1 = no cap).
@export var at_most: int = -1
@export var card: StringName = &""
@export var move_id: StringName = &""
## Monsters one play, Move or Overheat must hit.
@export var min_hits: int = 0
## The play must kill a monster.
@export var kills: bool = false
## The play must carry at least one socketed face.
@export var with_face: bool = false
## A socketed face must carry at least this much Force.
@export var force_at_least: int = 0
## The socketed faces must come from at least this many different rolls.
@export var rolls_at_least: int = 0
## The Move must start inside a monster telegraph and end outside it.
@export var out_of_telegraph: bool = false
@export var statuses: Array[StringName] = []
@export var percent: int = 0
## Stacks of each of `statuses` the monster must carry (0 = any).
@export var stacks_at_least: int = 0
## events: the BattleEvent.Type name ("PUSHED", "SWAPPED").
@export var event: StringName = &""
## events: the event's key must be this (empty = any).
@export var key: StringName = &""
## events: who the event's actor and target must be: hero, monster, summon
## (the hero's own), ally (the neighbour) or empty for anyone.
@export var actor_role: StringName = &""
@export var target_role: StringName = &""
## events: the event's amount must be at least this; hits: one hit's damage.
@export var min_amount: int = -1000000
## hits and kills: the monster's enemy id ("lamprey").
@export var enemy: StringName = &""
## kills: the hero's gauge (Corruption) at the kill.
@export var gauge_at_least: int = 0
