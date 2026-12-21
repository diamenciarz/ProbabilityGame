class_name MapNodeData
extends Resource
## One stop on a campaign district map.

enum Kind { FIGHT, BOSS }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.FIGHT
## Fight objective (core rules 10.1). A named `building` with the default
## Defend stays Defend; an empty building with Defend is treated as Clear.
@export var objective: EncounterData.Objective = EncounterData.Objective.DEFEND
## Building the fight defends or holds.
@export var building: String = ""
## Share of a standard fight's threat this stop is authored at, for the map.
## The tide counts are the mix; Battle does not read this number.
@export var threat_percent: int = 100
@export var arena: ArenaData
## Tide ids, in order, from the night's tide list.
@export var tide_ids: PackedStringArray = PackedStringArray()
@export_multiline var blurb: String = ""
## Protect citizens: how many start on the board. 0 uses the encounter default.
@export var citizen_count: int = 0
## Destroy: target HP, Bells on the timer. 0 HP means the node is not Destroy.
@export var destroy_hp: int = 0
@export var destroy_bells: int = 0
@export var destroy_elite: bool = false
