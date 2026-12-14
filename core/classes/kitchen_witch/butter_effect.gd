class_name ButterEffect
extends EffectHandler
## EffectData.Kind.BUTTER. A radius of -1 butters every hex of the card's
## area (ctx.hexes: Boil-Over's ring round the cauldron) instead of the
## target's hex.

func kind() -> EffectData.Kind:
	return EffectData.Kind.BUTTER

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	if source == null:
		return
	if e.radius < 0:
		if ctx != null and not ctx.hexes.is_empty():
			battle.lay_butter(source, ctx.hexes)
		return
	if target.on_board():
		battle.lay_butter(source, [target.hex])
