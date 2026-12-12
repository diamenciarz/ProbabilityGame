class_name TerrainEffect
extends EffectHandler
## EffectData.Kind.TERRAIN.

func kind() -> EffectData.Kind:
	return EffectData.Kind.TERRAIN

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var credit: int = source.id if source != null else -1
	var td: StatusData = battle.rules.status(e.status)
	var set_hexes: Array[Vector2i] = []
	for h: Vector2i in battle.board.hexes():
		if HexCoord.distance_v(h, target.hex) <= e.radius:
			battle.board.terrain[h] = td
			battle.board.terrain_bells[h] = e.amount
			set_hexes.append(h)
	var te: BattleEvent = battle._emit(battle.T.TERRAIN_SET, credit, target.id, e.amount, e.status)
	te.hexes = set_hexes
