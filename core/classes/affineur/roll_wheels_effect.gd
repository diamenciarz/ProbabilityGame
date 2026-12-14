class_name RollWheelsEffect
extends EffectHandler
## EffectData.Kind.ROLL_WHEELS (Bowl, Turn the Wheels). A wheel rolls hex by
## hex until it has rolled its distance or the next hex holds a unit, a wall,
## a building, the canal or the map edge. A unit there is struck.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ROLL_WHEELS

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, ctx: Battle.PlayContext) -> void:
	var hexes: int = e.amount + (ctx.push_bonus if ctx != null else 0)
	if e.radius <= 0:
		var anchor: Unit = battle.unit(ctx.anchor_id) if ctx != null else null
		if anchor == null or not anchor.alive:
			return
		var away: int = HexCoord.direction_between(source.hex, anchor.hex)
		roll(battle, e, source, anchor, away, hexes, ctx)
		return
	var dir: int = posmod(ctx.direction if ctx != null and ctx.direction >= 0 else 0, 6)
	var wheels: Array[Unit] = battle._movement._own_summons(source, e.summon_id, e.radius)
	# The wheel furthest along the direction rolls first, so it does not block the others.
	var behind: Vector2i = source.hex - HexCoord.DIRECTIONS[dir] * 64
	wheels.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: int = HexCoord.distance_v(a.hex, behind)
		var db: int = HexCoord.distance_v(b.hex, behind)
		return a.id < b.id if da == db else da > db)
	for w: Unit in wheels:
		if w.alive:
			roll(battle, e, source, w, dir, hexes, ctx)


## Where `wheel` stops rolling `hexes` along `dir`, how far it went and what it strikes. Pure.
static func plan(battle: Battle, wheel: Unit, dir: int, hexes: int) -> Array:
	var pos: Vector2i = wheel.hex
	var struck: Unit = null
	var travelled: int = 0
	for k: int in hexes:
		var nxt: Vector2i = pos + HexCoord.DIRECTIONS[posmod(dir, 6)]
		var occ: Unit = battle.board.unit_at(nxt)
		if occ != null and occ != wheel:
			struck = occ
			break
		if battle.board.is_solid(nxt) or battle.board.is_water(nxt):
			break
		pos = nxt
		travelled += 1
	return [pos, travelled, struck]


static func roll(battle: Battle, e: EffectData, source: Unit, wheel: Unit, dir: int, hexes: int, ctx: Battle.PlayContext) -> void:
	var p: Array = plan(battle, wheel, dir, hexes)
	var to: Vector2i = p[0]
	var travelled: int = p[1]
	var struck: Unit = p[2]
	if travelled > 0:
		battle.board.place(wheel, to)
		var ev: BattleEvent = battle._emit(battle.T.MOVED, wheel.id, -1, travelled)
		ev.hex = to
	if struck == null or not struck.on_board():
		return
	if battle.parries(source, struck):
		battle._damage._parry(source, struck, battle._card_in_play)
		return
	var dmg: int = e.value + e.per_hex_damage * travelled + (ctx.damage_bonus if ctx != null else 0)
	battle._deal_damage(source, struck, dmg, source.id, true, &"roll")
	if e.status != &"" and struck.on_board() and struck.team != source.team:
		battle._apply_status(struck, battle.rules.status(e.status), 1, source)
