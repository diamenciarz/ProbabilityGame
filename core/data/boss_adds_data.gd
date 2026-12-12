class_name BossAddsData
extends Resource
## Adds one boss phase spends a share of the encounter's add budget on.
## Several enemy types split that share into equal threat. One type spends
## as much of the share as its threat divides.

@export var enemies: Array[EnemyData] = []
## Percent of the encounter's add budget this phase spends. The last phase
## that has adds receives whatever the earlier phases did not take.
@export var threat_percent: int = 100
## Surface `batch` monsters every this many Bells, starting at `first_bell`.
## 0 means the phase queues them when it begins (see `surface_bells`).
@export var every_bells: int = 0
@export var first_bell: int = 0
@export var batch: int = 1
## Spread the mix over this many Bells from the phase break. 0 when the
## phase uses `every_bells` instead.
@export var surface_bells: int = 0
