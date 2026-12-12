class_name ButterEffect
extends EffectHandler
## EffectData.Kind.BUTTER.

func kind() -> EffectData.Kind:
	return EffectData.Kind.BUTTER

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if source != null and target.on_board():
		battle.lay_butter(source, [target.hex])
