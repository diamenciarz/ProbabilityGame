class_name EncounterData
extends Resource
## A fight's monster mix at base budget (1 player, Fathom 0).

@export var id: StringName = &""
@export var display_name: String = ""
## Parallel arrays: monster type and count in the base mix.
@export var enemies: Array[EnemyData] = []
@export var counts: PackedInt32Array = PackedInt32Array()
## Elite added to the mix; each one replaces its threat in the mix.
@export var elite: EnemyData
## Elites by player count; index 0 is 1 player. The last entry covers larger parties.
@export var elites_by_players: PackedInt32Array = PackedInt32Array([0, 0, 1, 1, 2, 2])
## Arena by player count; index 0 is 1 player. The last entry covers larger parties.
@export var arenas: Array[ArenaData] = []
