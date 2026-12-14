class_name TowEffect
extends EffectHandler
## EffectData.Kind.TOW (Tow Rope): pull the target up to `amount` hexes
## towards the actor, stopping against a unit in the way or beside the actor.
## A monster takes `per_hex_damage` per hex moved. An ally takes none, and the
## pull stops short of any canal hex they would end on.

func kind() -> EffectData.Kind:
	return EffectData.Kind.TOW


func _hexes(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> int:
	var n: int = e.amount + (ctx.main_bonus(EffectData.Kind.TOW) if ctx != null else 0)
	if target.team != source.team or target.canal_walker:
		return n
	# An ally is never left in the canal: shorten the pull until it ends on the street.
	while n > 0:
		var p: BattleMovement.PullPlan = battle._movement._plan_pull(target, source, n)
		if p.path.is_empty() or not battle.board.is_water(p.path[p.path.size() - 1]):
			return n
		n -= 1
	return 0


func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if source == null or target == null or not target.on_board():
		return
	var n: int = _hexes(battle, e, source, target, ctx)
	if n <= 0:
		return
	var start: Vector2i = target.hex
	battle._movement._pull(target, source, n)
	var moved: int = HexCoord.distance_v(start, target.hex) if target.on_board() else 0
	if e.per_hex_damage > 0 and moved > 0 and target.on_board() and target.team != source.team:
		battle._deal_damage(source, target, moved * e.per_hex_damage, source.id, false, &"effect")


func forecast(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext, shift: PathForecast.Shift = null) -> PathForecast:
	if source == null or target == null or not target.on_board():
		return null
	var n: int = _hexes(battle, e, source, target, ctx)
	if n <= 0:
		return null
	var f: PathForecast = battle.predict_pull(target, source, n, shift, PathForecast.Source.CARD)
	return null if f.empty() else f
