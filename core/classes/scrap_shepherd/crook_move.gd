class_name CrookMove
extends MoveHandler
## MoveData.Verb.CROOK.

func verb() -> MoveData.Verb:
	return MoveData.Verb.CROOK

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	for lamb: Unit in host._own_summons(u, md.anchor_summon, md.anchor_range + bonus):
		if host.battle.board.can_stand(u, lamb.hex) and host.battle.board.can_stand(lamb, u.hex):
			var c: Battle.MoveChoice = host._choice(lamb.hex, [lamb.hex])
			c.other_id = lamb.id
			out.append(c)
	# The crook also vaults a fence: the fallback step is always offered (it
	# pays the fallback drawbacks), so a lamb at hand never pins her.
	out.append_array(host._fallback_choices(u, md.fallback_range_hexes))
	return out

func execute(host: BattleMovement, u: Unit, _md: MoveData, c: Battle.MoveChoice, _ctx: Battle.PlayContext, other: Unit, _toss: bool) -> void:
	if c.fallback:
		host._move(u, c.dest)
	else:
		host._swap(u, other)
