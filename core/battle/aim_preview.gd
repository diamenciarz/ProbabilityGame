class_name AimPreview
extends RefCounted
## What playing one hand slot at one hex would do, for the aiming preview
## (Battle.aim_preview(), core rules 5.8). Pure data: building it changes
## nothing in the Battle.


## What one drawback on the card would cost if the card were played now.
class DrawbackCost:
	var data: DrawbackData
	## True when it would cost nothing (core rules 5.8, "Costs nothing when").
	var free: bool = false
	## One line for the player, built from data.
	var text: String = ""
	## Jam: the slot that would lock (-1 for none) and for how long.
	var jam_slot: int = -1
	var jam_seconds: float = 0.0
	## Spoil: uids of the Tray faces it would discard.
	var spoil_faces: Array[int] = []
	## Enrage: hexes of the monsters it would enrage that survive the hit.
	var enraged_survivors: Array[Vector2i] = []
	## Kick: hexes the player would be pushed through (the last is where
	## they land), and whether that path is unsafe (a telegraph, the canal
	## or a Bump).
	var kick_path: Array[Vector2i] = []
	var kick_danger: bool = false


var slot: int = -1
var card: CardData
var hex: Vector2i = Vector2i.ZERO
## Empty when the play would be accepted now, otherwise why not
## (Battle.check_command).
var reason: String = ""
## True when `hex` is a valid aim (always true for a card with no pick).
var aimed: bool = false
## Hexes the card would hit.
var hit_hexes: Array[Vector2i] = []
## Hexes of allies the card would hurt (damage, push or pull).
var friendly_hexes: Array[Vector2i] = []
var drawbacks: Array[DrawbackCost] = []
## Hexes of guarded monsters that would hurt the player back: a Riposte that
## parries the hit, or a Barnacle shell that absorbs all of it (core rules 6.5).
var guard_hexes: Array[Vector2i] = []
## Damage those guards would deal the player.
var reflected_damage: int = 0


## The first drawback cost of `kind`, or null.
func cost_of(kind: DrawbackData.Kind) -> DrawbackCost:
	for c: DrawbackCost in drawbacks:
		if c.data.kind == kind:
			return c
	return null
