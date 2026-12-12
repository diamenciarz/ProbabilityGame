class_name AddDieEffect
extends EffectHandler
## EffectData.Kind.ADD_DIE.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ADD_DIE

func apply(_battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero != null:
		target.hero.group(e.group).extra_dice.append(e.die)
		target.hero.group(e.group).extra_elements.append(e.element)
