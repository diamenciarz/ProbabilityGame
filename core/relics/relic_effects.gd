class_name RelicEffects
extends RefCounted
## Night 1 relic hooks for the hero who holds the relic.
## Ward faces go through the effect handlers.


## Salt Pouch: each Answer adds `amount` Ward faces to this hero's Tray.
static func on_answer(battle: Battle, hero: Unit) -> void:
	var relic := _first(hero, &"answer_ward_face")
	if relic == null or relic.amount <= 0:
		return
	var e := EffectData.new()
	e.kind = EffectData.Kind.ADD_WARD_FACE
	e.amount = relic.amount
	EffectRegistry.apply(battle, e, hero, hero, null)


## Force on this hero's Turnabout faces (Toll Coin raises it).
static func turnabout_force(battle: Battle, hero: Unit) -> int:
	var relic := _first(hero, &"turnabout_faces")
	if relic != null and relic.amount > 0:
		return relic.amount
	return battle.rules.turnabout_force


## Grants a Turnabout face, unless this hero already gained
## `turnabout_max_per_bell` of them this Bell.
static func grant_turnabout(battle: Battle, hero: Unit) -> void:
	if hero.hero == null:
		return
	if hero.hero.turnabout_this_bell >= battle.rules.turnabout_max_per_bell:
		return
	hero.hero.turnabout_this_bell += 1
	var force: int = turnabout_force(battle, hero)
	battle._emit(battle.T.TURNABOUT, -1, hero.id, force)
	battle._dice.add_force_faces(hero, 1, force)


## Chipped Teacup: the first `amount` Blanks this hero rolls each fight land
## as `force x2` at once. True when this Blank is spared.
static func spare_blank(hero: Unit) -> bool:
	var relic := _first(hero, &"first_blank_force")
	if relic == null or relic.amount <= 0 or hero.hero == null:
		return false
	if hero.hero.blanks_spared >= relic.amount:
		return false
	hero.hero.blanks_spared += 1
	return true


## Lock Wedge: extra damage on a Bump this hero is credited for.
static func bump_bonus(battle: Battle, credit: int) -> int:
	var relic := _first(battle.unit(credit), &"bump_bonus")
	if relic == null or relic.amount <= 0:
		return 0
	return relic.amount


## Mess Tin: Duet bonus when this hero completes the Duet.
static func duet_bonus(battle: Battle, hero: Unit) -> int:
	var relic := _first(hero, &"duet_bonus")
	if relic != null and relic.amount > 0:
		return relic.amount
	return battle.rules.duet_bonus


static func _first(hero: Unit, effect: StringName) -> RelicData:
	if hero == null or hero.hero == null:
		return null
	for relic: RelicData in hero.hero.relics:
		if relic.effect == effect:
			return relic
	return null
