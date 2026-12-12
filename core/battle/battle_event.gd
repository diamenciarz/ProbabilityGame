class_name BattleEvent
extends RefCounted
## One thing that happened in a Battle. Scenes animate from these and the
## network layer forwards them.

enum Type {
	BATTLE_STARTED, BATTLE_ENDED, BELL, HALF_BELL, COMMAND_REJECTED,
	DICE_ROLLED, FACE_ADDED, FACE_SPENT, FACE_EXPIRED, FACE_DISCARDED, FACE_CHANGED,
	BACKLASH, DOUBLES, JACKPOT,
	CARD_PLAYED, RITE_STARTED, RITE_ENDED,
	COOLDOWN_STARTED, COOLDOWN_READY,
	MOVED, PUSHED, BUMPED, DROWNED,
	DAMAGE, HEAL, WARD_GAINED, RIND_GAINED,
	STATUS_APPLIED, STATUS_REMOVED, COMBO, VENT, BURST,
	TELEGRAPH_STARTED, TELEGRAPH_DELAYED, TELEGRAPH_ROTATED, TELEGRAPH_CANCELLED, TELEGRAPH_RESOLVED,
	SUMMONED, UNIT_DIED, SUMMON_EXPIRED, SURFACED, WELLSPRING_BUBBLING,
	TURNABOUT, DUET, GAUGE_CHANGED, GAUGE_MAXED,
	DOWNED, REVIVE_STARTED, REVIVED, GHOST, LAST_BREATH, TERRAIN_SET,
	CARD_DRAWN, ANSWER, PAUSED, RESUME_COUNTDOWN, RESUMED, VOLLEY,
	COMBO_FIZZLED, SLOT_JAMMED, CLASS_MOVE, BUTTER_LAID, BUTTER_MELTED, GLIDED, SKIDDED,
	ENRAGED, DIE_EXHAUSTED, BELL_MOVED, COIN_TOSSED, SWAPPED,
	STAGGERED, BRACED, RIPOSTE_RAISED, RIPOSTE_ENDED, PARRIED, SHELL_ABSORBED, SHELL_BROKEN,
	KICKED, BUILDING_DAMAGED, BUILDING_FELL, PHASE_CHANGED, FLED,
}

var type: Type
var tick: int = 0
var actor: int = -1
var target: int = -1
var amount: int = 0
var key: StringName = &""
var hex: Vector2i = Vector2i.ZERO
var hexes: Array[Vector2i] = []
var detail: String = ""
## DAMAGE: the hero credited with the damage (-1 = none) and the card that
## caused it (empty for damage no card caused, such as a Move or Recoil).
var source_hero: int = -1
var source_card: StringName = &""
## DAMAGE: set only when the HP lost is split between sources (an Exposed
## bonus from another card, a Bump into a gate). Each entry is
## {"hero": id, "card": id, "amount": hp}; the amounts add up to `amount`.
var shares: Array[Dictionary] = []


func type_name() -> String:
	return String(Type.keys()[type]).to_lower()


func to_dict() -> Dictionary:
	var d: Dictionary = {"t": tick, "type": type_name()}
	if actor >= 0:
		d["actor"] = actor
	if target >= 0:
		d["target"] = target
	if amount != 0:
		d["amount"] = amount
	if key != &"":
		d["key"] = String(key)
	if hex != Vector2i.ZERO:
		d["hex"] = [hex.x, hex.y]
	if not hexes.is_empty():
		var hs: Array = []
		for h: Vector2i in hexes:
			hs.append([h.x, h.y])
		d["hexes"] = hs
	if not detail.is_empty():
		d["detail"] = detail
	if source_hero >= 0:
		d["source_hero"] = source_hero
	if source_card != &"":
		d["source_card"] = String(source_card)
	if not shares.is_empty():
		d["shares"] = shares.duplicate(true)
	return d
