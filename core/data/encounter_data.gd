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
## Night 5: the Bell uses per-Bell offsets, Tuning Weights and Detune.
@export var rhythm: bool = false
## Night 5 fights before the finale: Surge every 6 Bells, and a Mooring
## Throw when a Bell rings badly out.
@export var leviathan_surge: bool = false
## Finale: song table, clean Bells, Slumber meter and the dual win.
@export var rhythm_goal: RhythmGoalData
## Off-board actor (the Leviathan). Null when the fight has none.
@export var off_board: EnemyData
## Protect citizens: how many choristers start on the board.
@export var citizen_count: int = 0
## Protect citizens: HP of each citizen at Fathom 0.
@export var citizen_hp: int = 6
## Destroy: HP of the target object, scaled like an elite when `destroy_elite`.
@export var destroy_hp: int = 0
@export var destroy_elite: bool = false
## Destroy: Bells until the fight is lost if the target still stands.
@export var destroy_bells: int = 0
## Brass Weight shifts the next Bell earlier when true; Iron does the opposite.
## Set by the night, or drawn from the fight seed when unset.
@export var brass_early: bool = true
@export var weight_signs_set: bool = false
## Long Night: `counts` are the mix already scaled for this party. Battle
## does not multiply them by the party threat curve or Fathom.
@export var skip_party_scale: bool = false
## Long Night threat budget. 0 keeps the standard budget.
@export var threat_budget_override: int = 0
## Long Night surfacing Bells. 0 keeps `RulesData.surfacing_bells`.
@export var surfacing_bells_override: int = 0
## Long Night Deepening: extra intent damage on top of Fathom's steps.
@export var deepening: int = 0
## Long Night Deeper boss HP, as a percent of the campaign boss HP. 100 is
## the campaign fight.
@export var boss_hp_percent: int = 100
