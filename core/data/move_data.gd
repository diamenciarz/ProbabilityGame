class_name MoveData
extends Resource
## A class's own Move (core rules 3.1 and 16.9). Saved under res://data/moves/.

enum Verb {
	## Lay butter on `range_hexes` hexes in a straight line starting at an
	## adjacent hex, then glide to any free hex of that line.
	GLIDE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var verb: Verb = Verb.GLIDE
@export var range_hexes: int = 3
@export var cooldown_seconds: float = 3.0
## Cost: one Essence face of one of these elements...
@export var cost_elements: Array[StringName] = []
## ...or a Star, when chosen explicitly.
@export var cost_star: bool = true
## Paid instead when no cost face is given or found.
@export var fallback_drawbacks: Array[DrawbackData] = []
## Lays butter on the hexes of the line (core rules 8.1).
@export var lays_butter: bool = false
## Sockets, as on cards. `bonus_area` lengthens the line.
@export var sockets: Array[SocketData] = []
