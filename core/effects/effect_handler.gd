class_name EffectHandler
extends RefCounted
## One EffectData.Kind. EffectRegistry calls apply after the effect's option
## and element gates have passed.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE


func apply(_battle: Battle, _e: EffectData, _source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	pass


## Where this effect would move `target`, or null if it does not move them.
## Push and Pull use the same numbers as apply, then the movement plan.
func forecast(_battle: Battle, _e: EffectData, _source: Unit, _target: Unit, _ctx: Battle.PlayContext, _shift: PathForecast.Shift = null) -> PathForecast:
	return null
