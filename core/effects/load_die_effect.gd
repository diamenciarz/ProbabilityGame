class_name LoadDieEffect
extends EffectHandler
## EffectData.Kind.LOAD_DIE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.LOAD_DIE

func apply(_battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero != null:
		target.hero.group(e.group).load_next = true
