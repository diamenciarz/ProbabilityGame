class_name PlannedIntent
extends RefCounted
## The intent a monster currently plans to declare at the next Bell
## (Fine Print, class overview). Pure data from Battle.planned_intents().


var monster_id: int = -1
var data: IntentData
## Facing after a rotate-on-declare status, the same value _declare stores.
var facing: int = 0
## MARKED: the hexes it would lock in.
var marked_hexes: Array[Vector2i] = []
## Hex the monster means to stand on when it declares.
var stand_hex: Vector2i = Vector2i.ZERO
## Declared damage, including the Fathom intent bonus.
var damage: int = 0
var push: int = 0
var snap: bool = false


## Hexes the declaration would cover from `stand_hex`, before line blocking.
func hexes() -> Array[Vector2i]:
	if data == null:
		return []
	if data.anchor == IntentData.Anchor.MARKED:
		return marked_hexes.duplicate()
	var out: Array[Vector2i] = []
	for o: Vector2i in data.offsets:
		out.append(stand_hex + HexCoord.rotate_v(o, facing))
	return out
