class_name HeroState
extends RefCounted
## Hero-only state on a Unit: clocks, Tray, hands, gauge, downed state, stats.

const GROUPS: Array[StringName] = [&"step", &"class_dice", &"satchel", &"arts", &"rites", &"calls"]
const DICE_GROUPS: Array[StringName] = [&"class_dice", &"satchel"]
const CARD_GROUPS: Array[StringName] = [&"arts", &"rites", &"calls"]

var class_data: ClassData
var player_id: int = 0
var groups: Dictionary[StringName, GroupState] = {}
var hands: Dictionary[StringName, CardHand] = {}
var tray: Array[Face] = []
var tray_size: int = 6
var gauge: int = 0
## Running Rites, oldest first: card id -> status id is kept on the rite record.
var rites: Array[RiteRecord] = []
var cooldown_percent: int = 100
var blanks_are_cracks: bool = false
var downed: bool = false
var ghost: bool = false
var bleed_bells: int = 0
var last_breath: bool = false
var turnabout_this_bell: int = 0
## Revive channel: target id and tick it completes (-1 = none).
var channel_target: int = -1
var channel_end: int = -1

# Stats
var damage_dealt: int = 0
var damage_taken: int = 0
var healing_done: int = 0
var cards_played: int = 0
var rolls: int = 0
var faces_rolled: int = 0
var faces_expired: int = 0
var times_downed: int = 0


func group(id: StringName) -> GroupState:
	return groups[id]


func hand(id: StringName) -> CardHand:
	return hands[id]


func dice_group_data(id: StringName) -> DiceGroupData:
	return class_data.class_dice if id == &"class_dice" else class_data.satchel_dice


func find_face(uid: int) -> Face:
	for f: Face in tray:
		if f.uid == uid:
			return f
	return null


class RiteRecord:
	var card_id: StringName
	var status_id: StringName
	var target_ids: Array[int] = []
