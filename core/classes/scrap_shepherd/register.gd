extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(MoveSummonsEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(CrookMove.new())
