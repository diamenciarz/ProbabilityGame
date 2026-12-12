class_name GlideMove
extends MoveHandler
## MoveData.Verb.GLIDE.

func verb() -> MoveData.Verb:
	return MoveData.Verb.GLIDE

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	for dir: int in 6:
		var line: Array[Vector2i] = host._move_line(u, md, dir, bonus)
		for k: int in line.size():
			if host.battle.board.unit_at(line[k]) != null:
				break
			out.append(host._choice(line[k], line))
	return out

func execute(host: BattleMovement, u: Unit, md: MoveData, c: Battle.MoveChoice, _ctx: Battle.PlayContext, _other: Unit, _toss: bool) -> void:
	if md.lays_butter:
		host.lay_butter(u, c.path)
	host.battle.board.place(u, c.dest)
	var e: BattleEvent = host.battle._emit(host.battle.T.GLIDED, u.id, -1, c.path.find(c.dest) + 1)
	e.hex = u.hex
	host._terrain_enter(u)
