class_name BeatMove
extends TravelMove
## MoveData.Verb.BEAT.

func verb() -> MoveData.Verb:
	return MoveData.Verb.BEAT

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	if host.battle.tick - host.battle.last_bell_tick <= host.battle.rules.seconds_to_ticks(md.beat_window_seconds):
		var reachable: Dictionary[Vector2i, int] = host.battle.board.reachable(u, reach)
		for h: Vector2i in reachable:
			if h != u.hex:
				out.append(host._choice(h, host.battle.board.path_to(h)))
	else:
		out = host._fallback_choices(u, md.fallback_range_hexes)
	return out
