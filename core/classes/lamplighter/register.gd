extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(CarrySummonEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(JumpMove.new())
