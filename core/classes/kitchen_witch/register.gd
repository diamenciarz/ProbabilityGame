extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(ButterEffect.new())
	EffectRegistry.register(GiveSocketedFaceEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(GlideMove.new())
