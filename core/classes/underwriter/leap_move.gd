class_name LeapMove
extends TravelMove
## MoveData.Verb.LEAP.

func verb() -> MoveData.Verb:
	return MoveData.Verb.LEAP

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	for h: Vector2i in host.battle.board.hexes():
		var dist: int = HexCoord.distance_v(u.hex, h)
		if dist >= 1 and dist <= reach and host.battle.board.is_free(u, h):
			out.append(host._choice(h, [h]))
	return out
