class_name CollateralEffect
extends EffectHandler
## EffectData.Kind.COLLATERAL: the target hero's oldest `amount` faces leave
## the Tray and stop draining; at the next Bell they return with 1 more of
## their first symbol and a full lifetime (BattleDice.return_collateral).

func kind() -> EffectData.Kind:
	return EffectData.Kind.COLLATERAL


func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null:
		return
	battle._dice.hold_collateral(target, maxi(e.amount, 1))
