class_name EncounterData
extends Resource
## A fight's monster mix at base budget (1 player, Fathom 0).

enum Objective { CLEAR, DEFEND, HOLD, PROTECT_CITIZENS, DESTROY }

@export var id: StringName = &""
@export var display_name: String = ""
## Fight objective (core rules 10.1). Defend is the default so a fixture
## arena that lists buildings still gives them HP.
@export var objective: Objective = Objective.DEFEND
## Parallel arrays: monster type and count in the base mix.
@export var enemies: Array[EnemyData] = []
@export var counts: PackedInt32Array = PackedInt32Array()
## Elite added to the mix; each one replaces its threat in the mix.
@export var elite: EnemyData
## Elites by player count; index 0 is 1 player. The last entry covers larger parties.
@export var elites_by_players: PackedInt32Array = PackedInt32Array([0, 0, 1, 1, 2, 2])
## Arena by player count; index 0 is 1 player. The last entry covers larger parties.
@export var arenas: Array[ArenaData] = []
## When true, `counts` are the mix at 1 player and Fathom 0. They scale with
## the party threat multiplier and Fathom only, and are not topped up to the
## standard threat budget. Campaign tides set this.
@export var exact_mix: bool = false
## Boss spawned at Bell 0. Its phases name the adds. The mix above is not used.
@export var boss: EnemyData
## Percent of the 1-player threat spent on the boss's adds (Old Gloam: 50).
## The resulting list is repeated once per player. Fathom scales the
## 1-player threat first. The party threat curve does not.
@export var add_threat_percent: int = 0
## Bells from Bell 0 before the next wave is due. 0 means no bell cap.
## Used when `next_waves` is not empty. The boss fight leaves both empty.
@export var max_bells: int = 0
## Waves that follow the opening mix inside the same fight. Empty for a
## one-wave fight (the standard encounter, a boss, a test).
@export var next_waves: Array[WaveData] = []
