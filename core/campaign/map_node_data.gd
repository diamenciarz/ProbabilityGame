class_name MapNodeData
extends Resource
## One stop on a campaign district map.

enum Kind { FIGHT, WORKSHOP, BOSS }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.FIGHT
## Building the fight defends. Empty for a workshop.
@export var building: String = ""
## Share of a standard fight's threat this stop is authored at, for the map.
## The tide counts are the mix; Battle does not read this number.
@export var threat_percent: int = 100
@export var arena: ArenaData
## Tide ids, in order, from the night's tide list. Empty for a workshop.
@export var tide_ids: PackedStringArray = PackedStringArray()
@export_multiline var blurb: String = ""
