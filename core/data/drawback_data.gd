class_name DrawbackData
extends Resource
## A drawback keyword on a card or Move cost (core rules 5.8). Recoil and Kick
## land after the card resolves; the others as it is played.

enum Kind {
	SPOIL, ## After the sockets are filled, discard the `amount` oldest Tray faces.
	JAM,   ## The next hand slot cannot be played for `amount` seconds.
	ENRAGE, ## Each monster hit: if alive at its next intent, that intent deals +`amount`.
	RECOIL, ## The player takes `amount` damage (Ward and Rind absorb it).
	EXHAUST, ## The class group's die attuned to `element` sits out its next roll.
	CORRUPTION, ## The player's gauge rises by `amount`.
	KICK,  ## After the card resolves, the player is pushed `amount` hexes directly away from the target.
	BACKFIRE, ## Always fused: the player and every adjacent unit take `amount` damage.
}

@export var kind: Kind = Kind.SPOIL
@export var amount: int = 1
## EXHAUST: element of the die that sits out.
@export var element: StringName = &""
## Paid this long after the play instead of at once. 0 uses the card's Fuse,
## or `backfire_seconds` for Backfire. Kick keeps the direction from play.
@export var fuse_seconds: float = 0.0
