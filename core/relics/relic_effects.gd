class_name RelicEffects
extends RefCounted
## Night 1 relic hooks for the hero who holds the relic.
## Ward faces and Turnabout Stars go through the effect handlers.


## Salt Pouch: each Answer adds `amount` Ward faces to this hero's Tray.
static func on_answer(battle: Battle, hero: Unit) -> void:
	var relic := _first(hero, &"answer_ward_face")
	if relic == null or relic.amount <= 0:
		return
	var e := EffectData.new()
	e.kind = EffectData.Kind.ADD_WARD_FACE
	e.amount = relic.amount
	EffectRegistry.apply(battle, e, hero, hero, null)


## Stars this hero gains from one Turnabout before the per-Bell cap.
static func turnabout_stars(battle: Battle, hero: Unit) -> int:
	var relic := _first(hero, &"turnabout_stars")
	if relic != null and relic.amount > 0:
		return relic.amount
	return battle.rules.turnabout_stars


## Grants a Turnabout, clamped so this hero still gains at most
## `turnabout_max_per_bell` Turnabout Stars this Bell.
static func grant_turnabout(battle: Battle, hero: Unit) -> void:
	if hero.hero == null:
		return
	var room: int = battle.rules.turnabout_max_per_bell - hero.hero.turnabout_this_bell
	if room <= 0:
		return
	var grant: int = mini(turnabout_stars(battle, hero), room)
	if grant <= 0:
		return
	hero.hero.turnabout_this_bell += grant
	battle._emit(battle.T.TURNABOUT, -1, hero.id, grant)
	var e := EffectData.new()
	e.kind = EffectData.Kind.ADD_STARS
	e.amount = grant
	EffectRegistry.apply(battle, e, hero, hero, null)


## Chipped Teacup: the first `amount` Cracks this fight become Stars.
## True when this Crack is spared. The caller adds the face as a Star.
static func spare_crack(hero: Unit) -> bool:
	var relic := _first(hero, &"first_crack_star")
	if relic == null or relic.amount <= 0 or hero.hero == null:
		return false
	if hero.hero.cracks_spared >= relic.amount:
		return false
	hero.hero.cracks_spared += 1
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
