class_name PathForecast
extends RefCounted
## Where a push, pull or skid would take one unit, without changing the fight.
## Built by BattleMovement.predict_push / predict_pull, which walk the same
## plans _push, _pull and _skid resolve with.


## Who the preview is for. The view picks a colour from this.
enum Source { ENEMY, CARD }

## Units already moved by an earlier push in the same preview, so a later
## one sees the board as the sim will.
class Shift extends RefCounted:
	## Hex -> id of the unit that left it.
	var gone: Dictionary[Vector2i, int] = {}
	## Hex -> unit now standing there.
	var here: Dictionary[Vector2i, Unit] = {}

	func commit(f: PathForecast, mover: Unit) -> void:
		if f == null or mover == null or f.empty():
			return
		var left: Array[Vector2i] = []
		for h: Vector2i in here:
			if here[h] == mover:
				left.append(h)
		for h: Vector2i in left:
			here.erase(h)
			gone[h] = mover.id
		gone[f.origin] = mover.id
		if not f.drown:
			here[f.final_hex] = mover


var source: Source = Source.ENEMY
var mover_id: int = -1
## Hex the unit starts on.
var origin: Vector2i = Vector2i.ZERO
## Hexes entered, in order. The last is the landing (the canal hex, or the
## last hex before a bump).
var path: Array[Vector2i] = []
## Direction of the last step, 0..5.
var direction: int = 0
var has_bump: bool = false
## Hex that stopped the unit (wall, unit, or the street past the canal).
var bump_hex: Vector2i = Vector2i.ZERO
## Damage the mover takes from the bump, before Ward and Rind.
var bump_damage: int = 0
var canal: bool = false
## The canal landing kills the unit.
var drown: bool = false
## Where they stand afterwards. The landing, or the street they climb onto.
## Unused when `drown` is true.
var final_hex: Vector2i = Vector2i.ZERO
## A hero is the blocker, or a hero is moved into a bump, the canal, or a
## live enemy telegraph. The view draws that path in Hostile red.
var harms_hero: bool = false


func landing() -> Vector2i:
	return path.back() if not path.is_empty() else origin


func empty() -> bool:
	return path.is_empty() and not has_bump and not canal
