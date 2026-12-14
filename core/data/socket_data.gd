class_name SocketData
extends Resource
## A socket on a card (core rules 5.5). Faces from the Tray fill sockets.
##
## A socket reads one symbol: FORCE, MOTION, WARD or SPRING. ANY takes any
## face and reads every common symbol. RARE is the card's rare slot; every
## card has one without listing it, so RARE is only written to give it
## extra effects.

enum Kind { FORCE, MOTION, WARD, SPRING, ANY, RARE }

@export var kind: Kind = Kind.FORCE
## A "needs" socket must be filled or the card cannot be played.
@export var required: bool = false
## Fuse cards. Faces filled at play are locked; the sim does not take a face later.
@export var open: bool = false
## An open socket the Fuse needs. Empty when the final pulse begins, it gutters.
@export var charge: bool = false
## Lowest Force accepted on the face ("[F] 2+" is 2). 0 accepts any face that fits.
@export var min_force: int = 0
## Damage added per Force on the face (2 for "+2 per Force").
@export var damage_per_force: int = 0
## WARD and ANY sockets: you gain this much Ward per Ward on the face. -1 uses the rules' socket_ward.
@export var ward_per_ward: int = -1
## SPRING and ANY sockets: the card's slot locks this much less per Spring, never below half its cooldown.
## Ignored on a Rite with bonus_bells (it lasts longer instead).
@export var spring_seconds: float = 2.0
## Filled, the card's drawbacks are not paid (the face pays the price).
@export var waives_drawbacks: bool = false
## Filled with a Motion face: the hero's next class Move this Bell is a Step
## (dice 1.2): no cooldown, no cost, with that face counted in its [M] socket.
@export var grants_step: bool = false
## With grants_step on a projectile card: the shot waits and launches from
## where the hero lands after that Step (or where they stand at the next Bell).
@export var launch_after_step: bool = false
## Projectile cards: the shot starts this many hexes further along its line per count (Will-o'-the-Wick's [M]).
@export var bonus_muzzle: int = 0
## Bonuses below are per count of the symbol the socket reads (ANY and RARE: once).
@export var bonus_push: int = 0
@export var bonus_area: int = 0
## Hexes added to the card's range per count (Binding Contract's [M]).
@export var bonus_range: int = 0
## Damage added to every hit a Binding Contract shares, per count (its [F]).
@export var bonus_shared_damage: int = 0
@export var bonus_bells: int = 0
@export var bonus_summon_hp: int = 0
## Extra coin tosses, keeping the best (Double or Nothing).
@export var bonus_tosses: int = 0
## Extra stacks of the placed object's Bump status (Rusted Lock Gate).
@export var bonus_bump_stacks: int = 0
## Raises a chosen intent rotation's limit to at least this many steps.
@export var rotation_up_to: int = 0
## Moves: the anchor's cost and the Move's always-paid drawbacks are skipped
## (Wick Jump's and Lock Swim's [W]).
@export var waives_move_cost: bool = false
## Replaces the Rite's status while this socket is filled.
@export var rite_status_override: StatusData
## Allies the card would hit take no damage from it (Arc the Wick's [W]).
@export var spare_allies: bool = false
## Summons placed by the card: their nibbles apply at least this many stacks (Lamb in a Crate's [M]).
@export var summon_nibble_stacks: int = 0
## Summons placed by the card burst when killed: this damage to every
## adjacent unit, and `summon_death_status` on adjacent monsters (Wind a Lamb's [F] 2+).
@export var summon_death_burst: int = 0
@export var summon_death_status: StringName = &""
## Extra effects applied to each unit hit (or self if on_self).
@export var effects: Array[EffectData] = []
## Apply `effects` once per count of the symbol the socket reads instead of once.
@export var effects_per_count: bool = false


## The symbol this socket reads, or &"" for ANY and RARE.
func symbol() -> StringName:
	match kind:
		Kind.FORCE:
			return Face.FORCE
		Kind.MOTION:
			return Face.MOTION
		Kind.WARD:
			return Face.WARD
		Kind.SPRING:
			return Face.SPRING
	return &""


## Whether face `f` may go in this socket (core rules 5.5).
func fits(f: Face) -> bool:
	if f == null or f.is_blank():
		return false
	match kind:
		Kind.ANY:
			return f.force() >= min_force
		Kind.RARE:
			return f.has_rare()
	return f.has(symbol()) and (kind != Kind.FORCE or f.force() >= min_force)


## How many steps the face gives this socket: the count of the symbol it reads.
func steps(f: Face) -> int:
	if f == null:
		return 0
	if kind == Kind.ANY or kind == Kind.RARE:
		return 1
	# A Force threshold ([F] 2+) is met or not: its bonus counts once.
	if kind == Kind.FORCE and min_force > 0:
		return 1
	return f.count(symbol())
