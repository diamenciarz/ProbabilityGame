class_name SinkMove
extends TravelMove
## MoveData.Verb.SINK.

func verb() -> MoveData.Verb:
	return MoveData.Verb.SINK

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	for h: Vector2i in host.battle.board.hexes():
		var dist: int = HexCoord.distance_v(u.hex, h)
		if dist < 1 or dist > reach or not host.battle.board.is_free(u, h):
			continue
		if host.battle.board.is_water(h) or host.battle.board.beside_canal(h) or not host._beside_status(h, md.landing_status).is_empty():
			out.append(host._choice(h, [h]))
	return out
