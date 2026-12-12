class_name MoveHandler
extends RefCounted
## One MoveData.Verb. choices lists where the Move can land. execute runs
## after BattleMovement has paid the cost.

func verb() -> MoveData.Verb:
	return MoveData.Verb.GLIDE


func choices(_host: BattleMovement, _u: Unit, _md: MoveData, _bonus: int) -> Array[Battle.MoveChoice]:
	var none: Array[Battle.MoveChoice] = []
	return none


func execute(_host: BattleMovement, _u: Unit, _md: MoveData, _c: Battle.MoveChoice, _ctx: Battle.PlayContext, _other: Unit, _toss: bool) -> void:
	pass
