class_name TerrainEffect
extends EffectHandler
## EffectData.Kind.TERRAIN.

func kind() -> EffectData.Kind:
	return EffectData.Kind.TERRAIN

## A radius of -1 lays it on every hex of the card's area (ctx.hexes).
func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var td: StatusData = battle.rules.status(e.status)
	var set_hexes: Array[Vector2i] = []
	var card: StringName = battle._damage._resolve_card(credit, source)
	for h: Vector2i in battle.board.hexes():
		var inside: bool = ctx != null and ctx.hexes.has(h) if e.radius < 0 else HexCoord.distance_v(h, target.hex) <= e.radius
		if inside and not battle.board.is_solid(h):
			battle.board.terrain[h] = td
			battle.board.terrain_bells[h] = e.amount
			battle.board.terrain_source[h] = [credit, card]
			set_hexes.append(h)
	var te: BattleEvent = battle._emit(battle.T.TERRAIN_SET, credit, target.id, e.amount, e.status)
	te.hexes = set_hexes
