class_name BattleEvent
extends RefCounted
## One thing that happened in a Battle. Scenes animate from these and the
## network layer forwards them.

enum Type {
	BATTLE_STARTED, BATTLE_ENDED, BELL, HALF_BELL, COMMAND_REJECTED,
	DICE_ROLLED, FACE_ADDED, FACE_SPENT, FACE_DISCARDED, FACE_CHANGED,
	BACKLASH, DOUBLES, JACKPOT,
	CARD_PLAYED, RITE_STARTED, RITE_ENDED,
	COOLDOWN_STARTED, COOLDOWN_READY,
	MOVED, PUSHED, BUMPED, DROWNED,
	DAMAGE, HEAL, WARD_GAINED, RIND_GAINED,
	STATUS_APPLIED, STATUS_REMOVED, VENT, BURST,
	TELEGRAPH_STARTED, TELEGRAPH_DELAYED, TELEGRAPH_ROTATED, TELEGRAPH_CANCELLED, TELEGRAPH_RESOLVED,
	SUMMONED, UNIT_DIED, SUMMON_EXPIRED, SURFACED, WELLSPRING_BUBBLING,
	TURNABOUT, GAUGE_CHANGED, GAUGE_MAXED,
	DOWNED, REVIVE_STARTED, REVIVED, GHOST, LAST_BREATH, TERRAIN_SET,
	CARD_DRAWN, ANSWER, PAUSED, RESUME_COUNTDOWN, RESUMED,
	CLASS_MOVE, BUTTER_LAID, BUTTER_MELTED, GLIDED, SKIDDED,
	ENRAGED, BELL_MOVED, COIN_TOSSED, SWAPPED,
	RIPOSTE_RAISED, RIPOSTE_ENDED, PARRIED, SHELL_ABSORBED, SHELL_BROKEN,
	BUILDING_DAMAGED, BUILDING_FELL, PHASE_CHANGED, FLED,
	COOLDOWN_REFUND, BUMP_AVOIDED,
	WAVE_ADVANCED,
	## A routine's tell: key is the routine id, amount is the tell in ticks,
	## detail is the display name and caption.
	ROUTINE_TELL,
	## A routine ended. detail is finished, waited, broken, died or phase.
	ROUTINE_ENDED,
	## A hero Fuse was lit. amount is its duration in ticks, key is the card.
	FUSE_LIT,
	## A Fuse's card effects resolved. amount is how many units they hit.
	FUSE_RESOLVED,
	## Snuffed: nothing resolves. detail is downed, ghost, ended or canal.
	FUSE_SNUFFED,
	## A charge socket was empty when the final pulse began.
	FUSE_GUTTERED,
	## A single-target Clung Fuse lost its unit. detail is anchor.
	FUSE_FIZZLED,
	## The card's main number gained answer_main_bonus. actor is the hero,
	## key is the card, hex is one telegraph hex the play hit, moved or
	## shielded, amount is the bonus. Once per play. Not part of the state hash.
	ANSWER_TRIGGERED,
	## The first time a telegraph becomes answered. actor is the hero whose
	## play emitted ANSWER_TRIGGERED inside it, amount is the intent uid,
	## key is the intent id. Once per telegraph. Not part of the state hash.
	TELEGRAPH_ANSWERED,
	## Game speed (docs/design/game-speed.md). SPEED_QUEUED: a change waits
	## for the next Bell; SPEED_CHANGED: it applies. amount is the percent.
	SPEED_QUEUED, SPEED_CHANGED,
	## A face moved from the Tray into the selected card's socket (amount is
	## the face uid, target the socket index, key the card). FACE_UNSOCKETED:
	## the faces went back to the Tray untouched (amount is how many).
	FACE_SOCKETED, FACE_UNSOCKETED,
	## A Force face's basic use (Charge). actor is the hero, amount is the
	## Charge now banked for the next card.
	CHARGE,
	## Fall Back (core rules 5.8): actor fell back `amount` hexes to `hex`.
	FELL_BACK,
	## A hero projectile (projectiles 5). amount is the projectile id, key the
	## card, hex where it is now. LAUNCHED: it appeared on the muzzle hex.
	## STEPPED: it moved one hex. HIT: it hit `target` and is gone. GONE: it
	## ended without hitting (detail: range, wall or clash).
	PROJECTILE_LAUNCHED, PROJECTILE_STEPPED, PROJECTILE_HIT, PROJECTILE_GONE,
	## A monster shot was turned round by a hero (projectiles 4.5). actor is the
	## hero, amount the projectile id, key the intent, hex where it is.
	PROJECTILE_TURNED,
	## A monster split on a big hit (EnemyData.split_into). actor is who hit,
	## target the monster that split (gone), amount how many halves came up.
	UNIT_SPLIT,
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
## DAMAGE: HP a reduction status kept off this hit, per source card
## (Banked Coals). Not part of `amount`.
var prevented: Array[Dictionary] = []
## DAMAGE: the attacker's hit bonus folded into `amount` (Keen Eye), per
## source card. The HP lost is unchanged.
var dealt_bonus: Array[Dictionary] = []
## DAMAGE to a flocked lamb: HP that lamb lost, credited to the Flocking card.
var flock_taken: int = 0
var flock_card: StringName = &""
var flock_hero: int = -1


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
	# ANSWER_TRIGGERED always names its hex, including (0, 0).
	if hex != Vector2i.ZERO or type == Type.ANSWER_TRIGGERED:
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
	if not prevented.is_empty():
		d["prevented"] = prevented.duplicate(true)
	if not dealt_bonus.is_empty():
		d["dealt_bonus"] = dealt_bonus.duplicate(true)
	if flock_taken > 0:
		d["flock_taken"] = flock_taken
		if flock_hero >= 0:
			d["flock_hero"] = flock_hero
		if flock_card != &"":
			d["flock_card"] = String(flock_card)
	return d
