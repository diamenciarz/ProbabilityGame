class_name HeroState
extends RefCounted
## Hero-only state on a Unit: clocks, Tray, hand, gauge, downed state, stats.
## Clock ids come from the hero's class (ClassData.group_ids).

var class_data: ClassData
var player_id: int = 0
## Clocks keyed by ClassData.group_ids(): Move, then the class's dice groups.
var groups: Dictionary[StringName, GroupState] = {}
var hand: CardHand
var tray: Array[Face] = []
var tray_size: int = 6
## Faces sitting in the selected card's sockets (one entry per socket, null
## when open). They have left the Tray but are not spent until the card fires.
## `socket_slot` is that card's hand slot, or -1.
var socket_slot: int = -1
var socketed: Array[Face] = []
var gauge: int = 0
## Moves this fight that ended in a canal hex. Every second one pays
## ClassData.canal_swim_cost.
var canal_swims: int = 0
## Steps a card socket granted this Bell (SocketData.grants_step); cleared at the Bell.
var steps_ready: int = 0
## Faces held as Collateral: out of the Tray, not draining, back at the next Bell.
var escrow: Array[Face] = []
## Running Rites, oldest first.
var rites: Array[RiteRecord] = []
var cooldown_percent: int = 100
## Bad Luck: the last face of each of this hero's dice counts as a Blank.
var last_face_blank: bool = false
## Charge banked by Force basic uses, added to the next card's main number.
var charge: int = 0
var downed: bool = false
var ghost: bool = false
var bleed_bells: int = 0
var last_breath: bool = false
var turnabout_this_bell: int = 0
## Corruption took hold: the hero cannot act until this intent uid resolves
## (-1 = free; 0 = declares at the next Bell).
var held_by: int = -1
## Revive channel: target id and tick it completes (-1 = none).
var channel_target: int = -1
var channel_end: int = -1

# Stats
var damage_dealt: int = 0
## Damage this hero's statuses and objects added to another hero's hits
## (core rules 16.8 support), not counted in damage_dealt.
var support_damage: int = 0
var damage_taken: int = 0
var healing_done: int = 0
var cards_played: int = 0
var answers: int = 0
## Plays that got the Answer bonus (ANSWER_TRIGGERED, core rules 5.3).
var answer_triggers: int = 0
var moves: int = 0
## Guards (core rules 6.5).
var parried: int = 0
var guard_damage_taken: int = 0
## Per card id: [plays, damage dealt, indirect damage]. Indirect damage is the part of damage dealt that came
## after the play (statuses, redirects, Bumps, summons, Binding Contract).
var card_stats: Dictionary[StringName, Array] = {}


func card_stat(card_id: StringName) -> Array:
	if not card_stats.has(card_id):
		card_stats[card_id] = [0, 0, 0]
	return card_stats[card_id]
var rolls: int = 0
var faces_rolled: int = 0
## Faces pushed out of a full Tray (overflow). Faces never expire.
var faces_expired: int = 0
var times_downed: int = 0


func group(id: StringName) -> GroupState:
	return groups[id]


func group_ids() -> Array[StringName]:
	return class_data.group_ids()


func dice_group_ids() -> Array[StringName]:
	return class_data.dice_group_ids()


func dice_group_data(id: StringName) -> DiceGroupData:
	return class_data.dice_group(id)


func bag_ids() -> Array[StringName]:
	return class_data.bag_ids()


func bag_count() -> int:
	return bag_ids().size()


func is_bag(id: StringName) -> bool:
	return class_data.is_bag(id)


func socketed_count() -> int:
	var n: int = 0
	for f: Face in socketed:
		if f != null:
			n += 1
	return n


func find_face(uid: int) -> Face:
	for f: Face in tray:
		if f.uid == uid:
			return f
	return null


class RiteRecord:
	var card_id: StringName
	var status_id: StringName
	var target_ids: Array[int] = []
	## Objects the Rite placed; the Rite lasts while they stand.
	var summon_ids: Array[int] = []
