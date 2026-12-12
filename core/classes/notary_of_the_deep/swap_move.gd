class_name SwapMove
extends MoveHandler
## MoveData.Verb.SWAP.

func verb() -> MoveData.Verb:
	return MoveData.Verb.SWAP

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	for v: Unit in host.battle.units:
		if v == u or not v.on_board() or v.link_id >= 0:
			continue
		var r: int = (md.swap_monster_range if v.team == Unit.Team.MONSTERS else md.range_hexes) + bonus
		if HexCoord.distance_v(u.hex, v.hex) <= r and host.battle.board.can_stand(u, v.hex) and host.battle.board.can_stand(v, u.hex):
			var c: Battle.MoveChoice = host._choice(v.hex, [v.hex])
			c.other_id = v.id
			out.append(c)
	return out

func execute(host: BattleMovement, u: Unit, _md: MoveData, c: Battle.MoveChoice, _ctx: Battle.PlayContext, other: Unit, _toss: bool) -> void:
	if c.fallback:
		host._move(u, c.dest)
	else:
		host._swap(u, other)
