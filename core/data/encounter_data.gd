class_name EncounterData
extends Resource
## A fight's monster mix at base budget (1 player, Fathom 0).

@export var id: StringName = &""
@export var display_name: String = ""
## Parallel arrays: monster type and count in the base mix.
@export var enemies: Array[EnemyData] = []
@export var counts: PackedInt32Array = PackedInt32Array()
## From this many players up, one elite replaces its threat in the mix.
@export var elite: EnemyData
@export var elite_from_players: int = 3
## Arena by player count; index 0 is 1 player. The last entry covers larger parties.
@export var arenas: Array[ArenaData] = []
