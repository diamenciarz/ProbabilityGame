class_name Unit
extends RefCounted
## Anything that stands on a hex: hero, monster, summon or object.

enum Team { HEROES, MONSTERS }
enum Kind { HERO, MONSTER, SUMMON }

var id: int = 0
var team: Team = Team.HEROES
var kind: Kind = Kind.HERO
var name: StringName = &""
var hex: Vector2i = Vector2i.ZERO
var hp: int = 1
var max_hp: int = 1
var ward: int = 0
var rind: int = 0
var alive: bool = true
var canal_born: bool = false
## Steps, pushes and pulls stay on canal and wellspring hexes. An edge stop deals no Bump.
var canal_bound: bool = false
var push_immune: bool = false
var canal_walker: bool = false
var move: int = 0
var statuses: Dictionary[StringName, StatusInstance] = {}
var damaged_since_bell: bool = false

# Monsters and summons
var enemy: EnemyData
var summon: SummonData
## Wave that placed this monster. -1 when the fight is a single wave.
var wave: int = -1
var owner_id: int = -1
## Summons: id of the card that created it (per-card damage stats).
var summon_card: StringName = &""
## Summons: element socketed when it was placed (Simmer).
var bells_left: int = 0
## Objects spanning 2 hexes: the other segment's id (one HP pool).
var link_id: int = -1
## Witness pair: the other clerk's id. -1 when unpaired.
var partner_id: int = -1
## Auditor Indemnity: add ids this boss is co-signed with.
var indemnity_ids: Array[int] = []
## Bump status stacks set when placed (Rusted Lock Gate).
var bump_stacks: int = 0
## Summons: nibbles apply at least this many stacks (Lamb in a Crate's [M]).
var nibble_stacks: int = 0
## Summons: burst when killed for this damage to every adjacent unit, and
## `death_status` on adjacent monsters (Wind a Lamb's [F] 2+).
var death_burst: int = 0
var death_status: StringName = &""
## Objects: damage dealt at each Bell to the weakest adjacent monster (Butter Churn's dasher).
var bell_damage: int = 0
## Enrage: extra damage on this monster's next intent to resolve.
var enrage: int = 0
var last_snap_bell: int = -1000
## Guards (core rules 6.5): Riposte held until the next Bell (null = none),
## Riposte owed at the next Bell (AFTER_SNAP), and the Barnacle shell left.
var riposte: GuardData
var riposte_due: bool = false
var shell: int = 0
var shell_guard: GuardData
## Alternating intents: true when the alternate intent is next.
var alternate_next: bool = false
## Index into EnemyData.phases. 0 for a monster with no phases.
var phase_index: int = 0
var facing: int = 0
## Routine in progress (core rules 6.6). Null between routines.
var routine: RoutineData
var routine_step: int = 0
var routine_waits: int = 0
## Hero the routine is committed to. -1 until an attack step names one.
var routine_target_id: int = -1
## Facing locked by same_facing, including a rotation a hero gave the previous step.
var routine_facing: int = 0
## Marked centre reused by a same_hexes step. Rings do not include this hex.
var routine_centre: Vector2i = Vector2i.ZERO
var routine_has_centre: bool = false
## Next routine index for a boss phase, which plays its list in order.
var routine_order: int = 0
var last_routine_id: StringName = &""
## Live intent that belongs to the current step. -1 when the step has no intent.
var routine_intent_uid: int = -1
## The previous routine step increased the distance to the nearest hero.
var retreated_last_step: bool = false

## Night 5 Tuning Weight: seconds this Weight adds to the next Bell.
var tuning_shift: float = 0.0
## Tick until which this Weight cannot move the Bell again.
var tuning_settle_until: int = 0
## Protect citizens: walks to the exit and never acts.
var citizen: bool = false
## Destroy objective target.
var destroy_target: bool = false
## Off-board actor (the Leviathan): no hex, cannot be targeted or killed.
var off_board: bool = false
## Precentor at 0 HP: brought home, fight continues until the meter is full.
var kneeling: bool = false

# Heroes
var hero: HeroState


func is_hero() -> bool:
	return kind == Kind.HERO


## On the board and targetable (not dead, not a Lantern Ghost, not off-board).
func on_board() -> bool:
	return alive and not off_board and (hero == null or not hero.ghost)


## Can act and be targeted by monster AI.
func active() -> bool:
	return alive and (hero == null or (not hero.downed and not hero.ghost))


## Heavy, or held in place by a status (Rind Wrap): pushes and pulls do nothing.
func immovable() -> bool:
	if push_immune:
		return true
	for inst: StatusInstance in statuses.values():
		if inst.data.immovable:
			return true
	return false


func has_status(status_id: StringName) -> bool:
	return statuses.has(status_id)


func stacks(status_id: StringName) -> int:
	return statuses[status_id].stacks if statuses.has(status_id) else 0


## Sum of a numeric StatusData field over all statuses.
func status_sum(field: StringName) -> int:
	var total: int = 0
	for inst: StatusInstance in statuses.values():
		var v: int = inst.data.get(field)
		total += v
	return total
