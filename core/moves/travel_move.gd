class_name TravelMove
extends MoveHandler
## The shared landing of Dash, Jump, Swim, Beat, Leap and Sink.
## A Star pays for a Leap; anything else tosses a coin for the landing hex.

func execute(host: BattleMovement, u: Unit, md: MoveData, c: Battle.MoveChoice, ctx: Battle.PlayContext, _other: Unit, toss: bool) -> void:
	var from: Vector2i = u.hex
	if md.melts_butter:
		host._melt_butter(c.path)
	if not c.fallback:
		for hx: Vector2i in c.path:
			var v: Unit = host.battle.board.unit_at(hx)
			if v == null or v == u or not v.on_board():
				continue
			if md.verb == MoveData.Verb.SWIM and v.canal_born:
				var travel: int = HexCoord.direction_between(from, hx)
				host._push(v, travel + 1, 1, u.id)
			elif md.path_damage > 0 or md.path_status != &"":
				host._move_hit(u, md, v, md.path_damage, ctx)
	var land: Vector2i = c.dest
	var held: Unit = host.battle.board.unit_at(land)
	if held != null and held != u and held.on_board():
		# A unit shouldered aside on the way can end up on the landing hex
		# (Lock Swim past a Canal-born unit): stop at the last free hex of
		# the path instead of sharing a hex with it.
		land = from
		for hx: Vector2i in c.path:
			if hx != c.dest and host.battle.board.is_free(u, hx):
				land = hx
	if toss:
		var heads: bool = host.battle.rng.range_int(0, 1) == 1
		host.battle._emit(host.battle.T.COIN_TOSSED, u.id, u.id, 1 if heads else 0, md.id)
		if not heads:
			var spots: Array[Vector2i] = []
			for d: int in 6:
				var n: Vector2i = c.dest + HexCoord.DIRECTIONS[d]
				if host.battle.board.is_free(u, n):
					spots.append(n)
			if not spots.is_empty():
				land = spots[host.battle.rng.pick_index(spots.size())]
	if u.active():
		host._move(u, land)
		for v: Unit in host._beside_status(land, md.landing_status):
			host.battle._apply_status(v, host.battle.rules.status(md.landing_status), 1, u, -1, md.id)
