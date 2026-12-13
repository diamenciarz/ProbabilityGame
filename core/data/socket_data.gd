class_name SocketData
extends Resource
## A socket on a card (core rules 5.2). Faces from the Tray fill sockets.

enum Kind { PIPS, ESSENCE, MOTION, WARD, ANY, STAR, CRACK }

@export var kind: Kind = Kind.PIPS
## For ESSENCE: a specific element ("" = any Essence).
@export var element: StringName = &""
## A "needs" socket must be filled or the card cannot be played.
@export var required: bool = false
## Fuse cards. Faces filled at play are locked; the sim does not take a face later.
@export var open: bool = false
## An open socket the Fuse needs. Empty when the final pulse begins, it gutters.
@export var charge: bool = false
## For PIPS: the boost only applies when the face shows at least this value.
@export var min_pips: int = 0
## PIPS: add the face's value to the card's damage.
@export var add_pips_to_damage: bool = false
## PIPS or ANY: +this much card damage per Force on the face (RulesData.pips_force).
@export var damage_per_force: int = 0
## WARD or ANY: Ward gained per Ward face. -1 uses the rules' socket_ward.
@export var ward_per_ward: int = -1
## Filled, the card's drawbacks are not paid (the die pays the price).
@export var waives_drawbacks: bool = false
## Filled with a Motion face: the hero's next class Move this Bell is a Step
## (dice 1.1): no cooldown, no cost, with that face counted in its [M] socket.
@export var grants_step: bool = false
## ESSENCE: hit every unit with the face's element.
@export var apply_face_element: bool = false
@export var bonus_push: int = 0
@export var bonus_area: int = 0
@export var bonus_bells: int = 0
@export var bonus_summon_hp: int = 0
## Extra coin tosses, keeping the best (Double or Nothing).
@export var bonus_tosses: int = 0
## Extra stacks of the placed object's Bump status (Rusted Lock Gate).
@export var bonus_bump_stacks: int = 0
## Raises a chosen intent rotation's limit to at least this many steps.
@export var rotation_up_to: int = 0
## Moves: the anchor's cost and the Move's always-paid drawbacks are skipped
## (Wick Jump's [E:Gaslight], Lock Swim's [E:Brine]).
@export var waives_move_cost: bool = false
## Replaces the Rite's status while this socket is filled.
@export var rite_status_override: StatusData
## Extra effects applied to each unit hit (or self if on_self).
@export var effects: Array[EffectData] = []
