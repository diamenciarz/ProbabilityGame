class_name MoveRegistry
extends RefCounted
## Verb -> handler. A new class Move is a file in core/classes/<class>/ plus
## one line in that class's register.gd.

static var _by_verb: Dictionary[int, MoveHandler] = {}
static var _loaded: bool = false


static func register(handler: MoveHandler) -> void:
	_by_verb[int(handler.verb())] = handler


static func choices(host: BattleMovement, u: Unit, md: MoveData, bonus: int) -> Array[Battle.MoveChoice]:
	_ensure()
	var key: int = int(md.verb)
	if not _by_verb.has(key):
		var none: Array[Battle.MoveChoice] = []
		return none
	return _by_verb[key].choices(host, u, md, bonus)


static func execute(host: BattleMovement, u: Unit, md: MoveData, c: Battle.MoveChoice, ctx: Battle.PlayContext, other: Unit, toss: bool) -> void:
	_ensure()
	var key: int = int(md.verb)
	if _by_verb.has(key):
		_by_verb[key].execute(host, u, md, c, ctx, other, toss)


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	ClassHandlers.register_moves()
