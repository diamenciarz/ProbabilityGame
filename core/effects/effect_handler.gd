class_name EffectHandler
extends RefCounted
## One EffectData.Kind. EffectRegistry calls apply after the effect's option
## and element gates have passed.

func kind() -> EffectData.Kind:
	return EffectData.Kind.DAMAGE


func apply(_battle: Battle, _e: EffectData, _source: Unit, _target: Unit, _ctx: Battle.PlayContext) -> void:
	pass
