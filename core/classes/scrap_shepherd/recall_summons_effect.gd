class_name RecallSummonsEffect
extends EffectHandler
## EffectData.Kind.RECALL_SUMMONS (Fold the Flock): the actor's summons in
## reach move to free hexes beside the actor, nearest summon first. One
## already beside the actor stays; one with no free hex left stays.

func kind() -> EffectData.Kind:
	return EffectData.Kind.RECALL_SUMMONS

func apply(battle: Battle, e: EffectData, source: Unit, _target: Unit, ctx: Battle.PlayContext) -> void:
	var reach: int = e.amount + (ctx.range_bonus if ctx != null else 0)
	var flock: Array[Unit] = battle._movement._own_summons(source, e.summon_id, reach)
	flock.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da: int = HexCoord.distance_v(a.hex, source.hex)
		var db: int = HexCoord.distance_v(b.hex, source.hex)
		return a.id < b.id if da == db else da < db)
	for v: Unit in flock:
		if HexCoord.distance_v(v.hex, source.hex) <= 1:
			continue
		var best: Vector2i = v.hex
		var best_d: int = 1 << 30
		for i: int in 6:
			var h: Vector2i = source.hex + HexCoord.DIRECTIONS[i]
			if not battle.board.is_free(v, h):
				continue
			var d: int = HexCoord.distance_v(h, v.hex)
			if d < best_d:
				best_d = d
				best = h
		if best != v.hex:
			battle._movement._move(v, best)
