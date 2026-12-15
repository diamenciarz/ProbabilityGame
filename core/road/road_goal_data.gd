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
## (`percent` of max HP still left).

@export var counter: StringName = &""
@export var at_least: int = 1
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
