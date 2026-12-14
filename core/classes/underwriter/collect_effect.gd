class_name CollectEffect
extends EffectHandler
## EffectData.Kind.COLLECT (Adjust the Odds, Futures Contract): the monster
## nearest the target, within `radius` of it, takes `amount` damage plus the
## play's Force socket damage, and is hit with `element`.

func kind() -> EffectData.Kind:
	return EffectData.Kind.COLLECT


func apply(battle: Battle, e: EffectData, source: Unit, target: Unit, ctx: Battle.PlayContext) -> void:
	var m: Unit = nearest_monster(battle, target, e.radius)
	if m == null:
		return
	var amount: int = e.amount + (ctx.damage_bonus if ctx != null else 0)
	battle._deal_damage(source, m, amount, battle.credit_of(source), true, &"effect")
	if e.element != &"" and m.on_board():
		battle._effects._apply_element(source, m, e.element, 1)


## The monster nearest `around` within `reach` hexes (lowest id on a tie), or null.
static func nearest_monster(battle: Battle, around: Unit, reach: int) -> Unit:
	if around == null or not around.on_board():
		return null
	var best: Unit = null
	var best_d: int = 1000000
	for m: Unit in battle.monsters():
		var d: int = HexCoord.distance_v(around.hex, m.hex)
		if d > reach:
			continue
		if d < best_d or (d == best_d and m.id < best.id):
			best = m
			best_d = d
	return best
