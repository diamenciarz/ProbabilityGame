class_name DrawbackData
extends Resource
## A drawback keyword on a card or Move cost (core rules 5.8).

enum Kind {
	SPOIL, ## After the sockets are filled, discard the `amount` oldest Tray faces.
	JAM,   ## The next hand slot cannot be played for `amount` seconds.
}

@export var kind: Kind = Kind.SPOIL
@export var amount: int = 1
