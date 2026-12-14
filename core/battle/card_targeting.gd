class_name CardTargeting
extends RefCounted
## How the card in one hand slot is aimed, for the view
## (Battle.card_targeting()). Pure data: building it changes nothing.

## What the player picks after choosing the card.
enum Pick {
	NONE,       ## Plays at once (self, radius, adjacent).
	UNIT,       ## A unit (CardData.Target.UNIT and ALLY_OR_SELF).
	HEX,        ## A hex: an empty one for summons, any for a Set Fuse or a triangle.
	DIRECTION,  ## One of six directions (lines).
}

var slot: int = -1
var card: CardData
var pick: Pick = Pick.NONE
## Empty when the card can be played now, otherwise why not.
var reason: String = ""
## Hexes the player may pick (units in range, free hexes, line hexes).
var valid_hexes: Array[Vector2i] = []
## Hexes the card would hit: for DIRECTION one list per direction 0..5,
## otherwise one list at index 0.
var area: Array[Array] = []
## Faces the sockets would take with auto-fill (null = empty socket).
var fills: Array[Face] = []
