class_name EnemyData
extends Resource
## A monster type (core rules 9.1, 16.6). Saved under res://data/enemies/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: int = 1
@export var threat: int = 1
## Hexes moved per Bell.
@export var move: int = 1
@export var canal_born: bool = false
## Own movement, pushes and pulls stay on canal and wellspring hexes. A stop
## at that edge deals no Bump (Old Gloam's basin).
@export var canal_bound: bool = false
## Cannot be pushed or pulled (the Unrung, the Galley Press). Night 3 also
## clears its own steps.
@export var immovable: bool = false
## Elites and bosses get HP scaling and may use Snap intents.
@export var elite: bool = false
## Bosses use `phases` and elite HP scaling. The Codex labels them Boss.
@export var boss: bool = false
## Main intent, declared every Bell (Slow ones block new declarations).
@export var intent: IntentData
## Optional Snap intent (elites only). Ignored while `phases` is set; each
## phase has its own snap.
@export var snap_intent: IntentData
## Optional second intent: the monster alternates `intent` and this one,
## starting with `intent`. Unused while `routines` is set.
@export var alternate_intent: IntentData
## Fixed multi-Bell sequences (core rules 6.6). Empty: the monster still
## declares `intent`, alternating with `alternate_intent` when it has one.
@export var routines: Array[RoutineData] = []
## Riposte and Barnacle guards (core rules 6.5). A phased boss uses the
## current phase's guards instead.
@export var guards: Array[GuardData] = []
## Statuses applied as the monster is placed, parallel to `start_status_stacks`.
@export var start_statuses: Array[StatusData] = []
@export var start_status_stacks: PackedInt32Array = PackedInt32Array()
## Boss phases, in order. The first is the starting phase. Empty for other monsters.
@export var phases: Array[BossPhaseData] = []
## Party-size tables for rings, swings, toll spawns and add attention. Null for other monsters.
@export var party_scale: PartyScaleData
@export_multiline var codex_text: String = ""
@export var keywords: PackedStringArray = PackedStringArray()
## Long Night Inked affix: an aimed intent that would cover no hero rotates
## once, as it is declared, to cover one.
@export var ink_aim: bool = false
## Long Night elite affix id, or empty. Shown as an icon over the monster.
@export var elite_affix: StringName = &""

## Splits (Head of Froth): a single hit that takes at least `split_on_hit` HP
## from it, killing it or not, removes it and places `split_count` of
## `split_into` on the free hexes nearest it. Null: never splits.
@export var split_into: EnemyData
@export var split_count: int = 2
@export var split_on_hit: int = 0
## Walks to the fight's building and attacks it (Repossessor, Hold fights).
@export var prefers_buildings: bool = false
## Pairs with another of the same id (Witness clerks). The tape is `pair_line`.
@export var pairs: bool = false
## Co-signs with its nearest adds: hits on this boss are paid by the bound
## adds while the tapes stand (the Auditor's Indemnity).
@export var indemnity: bool = false
## A unit with no hex that cannot be targeted, damaged or killed, declares
## intents with origins on the arena's edge, hits units of every side and
## counts towards the attention cap (the Leviathan).
@export var off_board: bool = false


func guard(kind: GuardData.Kind) -> GuardData:
	for g: GuardData in guards:
		if g.kind == kind:
			return g
	return null


## Intents this monster can declare, each resource once. Phase intents included.
func listed_intents() -> Array[IntentData]:
	var out: Array[IntentData] = []
	var seen: Array[IntentData] = []
	_list_intent(out, seen, intent)
	_list_intent(out, seen, alternate_intent)
	_list_intent(out, seen, snap_intent)
	for phase: BossPhaseData in phases:
		_list_intent(out, seen, phase.intent)
		_list_intent(out, seen, phase.alternate_intent)
		_list_intent(out, seen, phase.snap_intent)
		if phase.opening_intent != phase.intent and phase.opening_intent != phase.alternate_intent:
			_list_intent(out, seen, phase.opening_intent)
		for routine: RoutineData in phase.routines:
			_list_routine(out, seen, routine)
	for routine: RoutineData in routines:
		_list_routine(out, seen, routine)
	return out


func _list_intent(out: Array[IntentData], seen: Array[IntentData], data: IntentData) -> void:
	if data != null and not seen.has(data):
		seen.append(data)
		out.append(data)


func _list_routine(out: Array[IntentData], seen: Array[IntentData], routine: RoutineData) -> void:
	if routine == null:
		return
	for step: RoutineStepData in routine.steps:
		if step == null:
			continue
		_list_intent(out, seen, step.intent)

