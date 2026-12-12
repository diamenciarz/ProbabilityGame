extends RefCounted

static func register_effects() -> void:
	EffectRegistry.register(DamageFromGaugeEffect.new())
	EffectRegistry.register(GaugeSetEffect.new())
	EffectRegistry.register(VentEffect.new())

static func register_moves() -> void:
	MoveRegistry.register(DashMove.new())
