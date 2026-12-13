class_name Intent
extends RefCounted
## A declared telegraph waiting to resolve (core rules 6).

var uid: int = 0
var owner_id: int = -1
var data: IntentData
## Order number badge, per Bell.
var order: int = 0
var declared_tick: int = 0
var declared_bell: int = 0
## Resolves on this Bell (Standard, Slow) or on the half-Bell after it (Snap).
var due_bell: int = 0
## When set, the intent resolves on this tick instead of the Bell. -1 keeps the Bell.
var due_tick: int = -1
var snap: bool = false
## AIMED: facing direction 0..5. MARKED: unused.
var facing: int = 0
## Further facings of the same aimed shape, from the same stand hex.
var strike_facings: Array[int] = []
## Redirect with no other monster: percent of monster damage dealt to the maker. 0 = off.
var self_hit_percent: int = 0
## MARKED: fixed hexes.
var marked_hexes: Array[Vector2i] = []
var damage: int = 0
var push: int = 0
var lulled: bool = false
## True once a hero's play emitted ANSWER_TRIGGERED on one of this
## telegraph's hexes. The first time, the fight emits TELEGRAPH_ANSWERED.
## An unanswered enemy telegraph chills every hero it hits.
var answered: bool = false
## Hero who last redirected it (Blot, rotation); credited for monster-on-monster hits.
var redirected_by: int = -1
## Card that last redirected it, credited for those hits.
var redirect_card: StringName = &""
## Extra damage to each monster hit, from an amending card.
var bonus_vs_monsters: int = 0
## `force x2` faces given to the redirecting hero if the intent hits a monster.
var reward_faces: int = 0
## Declared by the canal itself (Leviathan Surge): no owner unit.
var canal: bool = false
## Routine step that declared this intent. 0 when it is not part of a routine.
var routine_id: StringName = &""
## 1-based step index, and how many steps the routine has.
var routine_step: int = 0
var routine_steps: int = 0
## Marked centre a leap lands on.
var leap_hex: Vector2i = Vector2i.ZERO
## Grip (core rules 6.4), Dread only: ids of heroes who played a card while
## standing in its hexes.
var gripped: Dictionary[int, bool] = {}


func dread() -> bool:
	return data.dread


## Hexes the intent hits now, given its owner's current hex.
func hexes(owner_hex: Vector2i) -> Array[Vector2i]:
	if data.anchor == IntentData.Anchor.MARKED:
		return marked_hexes.duplicate()
	if self_hit_percent > 0:
		var own: Array[Vector2i] = [owner_hex]
		return own
	if strike_facings.is_empty():
		var out: Array[Vector2i] = []
		for o: Vector2i in data.offsets:
			out.append(owner_hex + HexCoord.rotate_v(o, facing))
		return out
	var seen: Dictionary = {}
	var many: Array[Vector2i] = []
	var faces: Array[int] = [facing]
	for f: int in strike_facings:
		if f != facing:
			faces.append(f)
	for f: int in faces:
		for o: Vector2i in data.offsets:
			var h: Vector2i = owner_hex + HexCoord.rotate_v(o, f)
			if seen.has(h):
				continue
			seen[h] = true
			many.append(h)
	return many


func speed_name() -> String:
	if snap:
		return "snap"
	return "slow" if data.speed == IntentData.Speed.SLOW else "standard"
