class_name DrawbackData
extends Resource
## A drawback keyword on a card or Move cost (core rules 5.8). Recoil
## lands after the card resolves; the others as it is played.

enum Kind {
	ENRAGE, ## Each monster hit: if alive at its next intent, that intent deals +`amount`.
	RECOIL, ## The player takes `amount` damage (Ward and Rind absorb it).
	CORRUPTION, ## The player's gauge rises by `amount`.
	BACKFIRE, ## Always fused: the player and every adjacent unit take `amount` damage.
}

@export var kind: Kind = Kind.ENRAGE
@export var amount: int = 1
## Paid this long after the play instead of at once. 0 uses the card's Fuse,
## or `backfire_seconds` for Backfire.
@export var fuse_seconds: float = 0.0
