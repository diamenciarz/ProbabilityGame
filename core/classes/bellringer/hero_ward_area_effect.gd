class_name HeroWardAreaEffect
extends EffectHandler
## EffectData.Kind.HERO_WARD_AREA (Alarm Peal, Count the Changes' [W]).

func kind() -> EffectData.Kind:
	return EffectData.Kind.HERO_WARD_AREA

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	var covered: Dictionary[Vector2i, bool] = {}
	if e.in_telegraph_only:
		for it: Intent in battle.intents:
			if battle.hostile(it):
				for h: Vector2i in battle.intent_hexes(it):
					covered[h] = true
	for v: Unit in battle.heroes():
		if not v.active() or HexCoord.distance_v(v.hex, target.hex) > e.radius:
			continue
		if e.in_telegraph_only and not covered.has(v.hex):
			continue
		battle._damage._gain_ward(v, e.amount)
