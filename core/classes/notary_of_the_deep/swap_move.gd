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
	# A swap trades places, so the gap to that unit does not shrink. When no
	# swap stands the hero closer to a monster, take the 1-hex fallback or an
	# immovable foe out of card range is a stalemate.
	if not _closes_on_a_monster(host, u, out):
		for step: Battle.MoveChoice in host._fallback_choices(u, md.fallback_range_hexes):
			out.append(step)
	return out

func _closes_on_a_monster(host: BattleMovement, u: Unit, choices: Array[Battle.MoveChoice]) -> bool:
	var now: int = _nearest_monster(host, u.hex)
	if now >= 1000000:
		return true
	for c: Battle.MoveChoice in choices:
		if _gap_after(host, u, c) < now:
			return true
	return false


func _nearest_monster(host: BattleMovement, hex: Vector2i) -> int:
	var best: int = 1000000
	for v: Unit in host.battle.units:
		if v.alive and v.on_board() and v.team == Unit.Team.MONSTERS:
			best = mini(best, HexCoord.distance_v(hex, v.hex))
	return best


## Distance to the nearest monster after this choice. Swapping with a monster
## leaves that monster on the hero's old hex.
func _gap_after(host: BattleMovement, u: Unit, c: Battle.MoveChoice) -> int:
	var occ: Unit = host.battle.unit(c.other_id) if c.other_id >= 0 else null
	var best: int = 1000000
	for v: Unit in host.battle.units:
		if not v.alive or not v.on_board() or v.team != Unit.Team.MONSTERS:
			continue
		if occ != null and v == occ and occ.team != u.team:
			best = mini(best, HexCoord.distance_v(u.hex, occ.hex))
		else:
			best = mini(best, HexCoord.distance_v(c.dest, v.hex))
	return best


func execute(host: BattleMovement, u: Unit, _md: MoveData, c: Battle.MoveChoice, _ctx: Battle.PlayContext, other: Unit, _toss: bool) -> void:
	if c.fallback:
		host._move(u, c.dest)
	else:
		host._swap(u, other)
