class_name RotateIntentsEffect
extends EffectHandler
## EffectData.Kind.ROTATE_INTENTS.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ROTATE_INTENTS

func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var max_steps: int = maxi(e.max_rotation, ctx.rotation_up_to) if ctx != null and e.max_rotation > 0 else e.max_rotation
	for it: Intent in battle._intents._rotate_intents(target, e.amount, source, max_steps):
		it.bonus_vs_monsters += e.bonus_vs_monsters
		it.reward_faces = maxi(it.reward_faces, e.reward_faces)
