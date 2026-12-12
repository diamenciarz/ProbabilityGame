class_name DashMove
extends TravelMove
## MoveData.Verb.DASH.

func verb() -> MoveData.Verb:
	return MoveData.Verb.DASH

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	for dir: int in 6:
		var path: Array[Vector2i] = []
		for k: int in range(1, reach + 1):
			var c: Vector2i = u.hex + HexCoord.DIRECTIONS[dir] * k
			if not host.battle.board.can_stand(u, c):
				break
			path.append(c)
			if host.battle.board.unit_at(c) == null:
				out.append(host._choice(c, path.duplicate()))
	return out
