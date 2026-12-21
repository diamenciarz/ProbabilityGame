class_name RideMove
extends MoveHandler
## MoveData.Verb.RIDE.

func verb() -> MoveData.Verb:
	return MoveData.Verb.RIDE

func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	var out: Array[Battle.MoveChoice] = []
	var reach: int = md.range_hexes + bonus
	for d: int in 6:
		var wheel: Unit = host.battle.board.unit_at(u.hex + HexCoord.DIRECTIONS[d])
		if wheel == null or not wheel.alive or wheel.owner_id != u.id or wheel.summon == null or wheel.summon.id != md.anchor_summon:
			continue
		var c: Battle.MoveChoice = Battle.MoveChoice.new()
		c.other_id = wheel.id
		var pos: Vector2i = wheel.hex
		c.path.append(pos)
		for k: int in reach:
			var nxt: Vector2i = pos + HexCoord.DIRECTIONS[d]
			var hit: Unit = host.battle.board.unit_at(nxt)
			if hit != null:
				c.strike_id = hit.id
				break
			if host.battle.board.is_solid(nxt) or host.battle.board.is_water(nxt):
				break
			pos = nxt
			c.path.append(pos)
		c.travelled = c.path.size() - 1
		c.wheel_to = pos
		c.dest = pos - HexCoord.DIRECTIONS[d]
		if c.travelled > 0:
			out.append(c)
	# A wheel you cannot roll (it would stop on the first hex) is not a ride.
	# A roll that does not stand the hero closer to a monster is the same:
	# the 1-hex fallback, or an immovable foe stays out of reach.
	if out.is_empty() or not _closes_on_a_monster(host, u, out):
		for step: Battle.MoveChoice in host._fallback_choices(u, md.fallback_range_hexes):
			out.append(step)
	return out

func _closes_on_a_monster(host: BattleMovement, u: Unit, choices: Array[Battle.MoveChoice]) -> bool:
	var now: int = 1000000
	var any: bool = false
	for v: Unit in host.battle.units:
		if v.alive and v.on_board() and v.team == Unit.Team.MONSTERS:
			any = true
			now = mini(now, HexCoord.distance_v(u.hex, v.hex))
	if not any:
		return true
	for c: Battle.MoveChoice in choices:
		var gap: int = 1000000
		for v: Unit in host.battle.units:
			if v.alive and v.on_board() and v.team == Unit.Team.MONSTERS:
				gap = mini(gap, HexCoord.distance_v(c.dest, v.hex))
		if gap < now:
			return true
	return false


func execute(host: BattleMovement, u: Unit, md: MoveData, c: Battle.MoveChoice, ctx: Battle.PlayContext, other: Unit, _toss: bool) -> void:
	if c.fallback:
		host._move(u, c.dest)
	else:
		host.battle.board.place(other, c.wheel_to)
		var we: BattleEvent = host.battle._emit(host.battle.T.MOVED, other.id, -1, c.travelled)
		we.hex = c.wheel_to
		host._move(u, c.dest)
		var struck: Unit = host.battle.unit(c.strike_id)
		if struck != null and struck.on_board():
			var dmg: int = (md.strike_damage + md.strike_damage_per_hex * c.travelled) * md.strike_damage_percent / 100
			host._move_hit(u, md, struck, dmg, ctx)
			if md.strike_status != &"" and struck.on_board() and not host.battle.parries(u, struck):
				host.battle._apply_status(struck, host.battle.rules.status(md.strike_status), 1, u)
