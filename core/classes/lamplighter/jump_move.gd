class_name JumpMove
extends TravelMove
## MoveData.Verb.JUMP.

func verb() -> MoveData.Verb:
	return MoveData.Verb.JUMP

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var lamps: Array[Unit] = host._own_summons(u, md.anchor_summon, md.anchor_range + bonus)
	lamps.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp > b.hp or (a.hp == b.hp and a.id < b.id))
	var seen: Dictionary[Vector2i, bool] = {}
	for lamp: Unit in lamps:
		for d: int in 6:
			var n: Vector2i = lamp.hex + HexCoord.DIRECTIONS[d]
			if seen.has(n) or not host.battle.board.is_free(u, n):
				continue
			seen[n] = true
			var c: Battle.MoveChoice = host._choice(n, Board.hex_line(u.hex, n))
			c.other_id = lamp.id
			out.append(c)
	if lamps.is_empty():
		out = host._fallback_choices(u, md.fallback_range_hexes)
	return out
