extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(DamageFromGaugeEffect.new())
	EffectRegistry.register(GaugeSetEffect.new())
	EffectRegistry.register(VentEffect.new())
	EffectRegistry.register(TurnToMeEffect.new())
	EffectRegistry.register(BleedGaugeEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(DashMove.new())
