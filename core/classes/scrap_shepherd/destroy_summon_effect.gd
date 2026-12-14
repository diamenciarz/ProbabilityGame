class_name DestroySummonEffect
extends EffectHandler
## EffectData.Kind.DESTROY_SUMMON (Overwound): the summon is destroyed and
## counts as killed, so the Flock trait drops its face.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DESTROY_SUMMON

func apply(battle: Battle, _e: EffectData, source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.kind != Unit.Kind.SUMMON or not target.alive:
		return
	target.hp = 0
	battle._damage._kill(target, source.id if source != null else -1)
