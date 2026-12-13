class_name SwapWithPlayerEffect
extends EffectHandler
## EffectData.Kind.SWAP_WITH_PLAYER. The caster and the target trade hexes.
## Telegraphs stay on the hex, so each takes the other's place in them.

func kind() -> EffectData.Kind:
	return EffectData.Kind.SWAP_WITH_PLAYER


func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if source == null or target == null or source == target:
		return
	if not source.on_board() or not target.on_board():
		return
	battle._movement._swap(source, target)
