class_name AddForceFaceEffect
extends EffectHandler
## EffectData.Kind.ADD_FORCE_FACE (Futures Contract): `amount` faces of
## `value` Force in the target hero's Tray.

func kind() -> EffectData.Kind:
	return EffectData.Kind.ADD_FORCE_FACE


func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	battle._dice.add_force_faces(target, maxi(e.amount, 1), maxi(e.value, 1))
