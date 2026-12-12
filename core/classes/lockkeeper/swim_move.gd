class_name SwimMove
extends TravelMove
## MoveData.Verb.SWIM.

func verb() -> MoveData.Verb:
	return MoveData.Verb.SWIM

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	if host.battle.board.is_water(u.hex):
		var parent: Dictionary[Vector2i, Vector2i] = {u.hex: u.hex}
		var frontier: Array[Vector2i] = [u.hex]
		for step: int in reach:
			var nxt_frontier: Array[Vector2i] = []
			for h: Vector2i in frontier:
				for d: int in 6:
					var n: Vector2i = h + HexCoord.DIRECTIONS[d]
					var v: Unit = host.battle.board.unit_at(n)
					if parent.has(n) or not host.battle.board.is_water(n) or not host.battle.board.can_stand(u, n) or (v != null and not v.canal_born):
						continue
					parent[n] = h
					nxt_frontier.append(n)
					if v == null:
						var path: Array[Vector2i] = [n]
						while parent[path[0]] != u.hex:
							path.push_front(parent[path[0]])
						out.append(host._choice(n, path))
			frontier = nxt_frontier
	for c: Battle.MoveChoice in host._fallback_choices(u, md.fallback_range_hexes):
		if not host.battle.board.is_water(u.hex) or not host.battle.board.is_water(c.dest):
			out.append(c)
	return out
