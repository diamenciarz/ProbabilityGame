extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(MoveSummonsEffect.new())
	EffectRegistry.register(LambsNibbleEffect.new())
	EffectRegistry.register(DestroySummonEffect.new())
	EffectRegistry.register(TendSummonsEffect.new())
	EffectRegistry.register(RecallSummonsEffect.new())
	EffectRegistry.register(GainHpEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(CrookMove.new())
