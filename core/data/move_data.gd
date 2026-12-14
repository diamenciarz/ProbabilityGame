class_name MoveData
extends Resource
## A class's own Move (core rules 3.1 and 16.9). Saved under res://data/moves/.
## One resource per class; the verb picks the shape, the other fields are its
## numbers and costs.

enum Verb {
	## Lay butter on `range_hexes` hexes in a straight line starting at an
	## adjacent hex, then glide to any free hex of that line.
	GLIDE,
	## To a free hex beside one of your `anchor_summon` within `anchor_range`;
	## the straight hex line crossed is the path.
	JUMP,
	## Up to `range_hexes` through connected canal, passing Canal-born units
	## (they are pushed 1 aside); otherwise `fallback_range_hexes`.
	SWIM,
	## Swap places with an ally, summon or object within `range_hexes`, or a
	## monster within `swap_monster_range`.
	SWAP,
	## Up to `range_hexes` by any free path within `beat_window_seconds` after
	## a Bell; otherwise `fallback_range_hexes`.
	BEAT,
	## Straight line up to `range_hexes`, through units, ending on a free hex.
	DASH,
	## Ride an adjacent `anchor_summon` in a straight line until it strikes
	## something, up to `range_hexes`; you end on the hex behind it.
	RIDE,
	## Swap places with one of your `anchor_summon` within `anchor_range`.
	CROOK,
	## To a free hex within `range_hexes`; a coin toss on tails lands on a
	## random free hex beside it. A Star as the cost skips the toss.
	LEAP,
	## To a free hex within `range_hexes` that is canal, beside the canal,
	## beside a unit with `landing_status`, or beside a monster when
	## `surface_beside_monsters` is set.
	SINK,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var verb: Verb = Verb.GLIDE
@export var range_hexes: int = 3
## Reach when the verb's condition is not met (no anchor, off the beat, not
## in the canal).
@export var fallback_range_hexes: int = 1
@export var cooldown_seconds: float = 3.0

@export_group("Cost")
## Cost: one face carrying this symbol (motion or ward)...
@export var cost_symbol: StringName = &""
## ...or any face but a Blank (Hedged Leap).
@export var cost_any_face: bool = false
## Paid instead when no cost face is found, or when the verb falls back
## (no anchor in reach).
@export var fallback_drawbacks: Array[DrawbackData] = []
## Paid on every Move (Drag Under's Corruption).
@export var drawbacks: Array[DrawbackData] = []
## Gauge points spent (Steam Dash's Boiler)...
@export var gauge_cost: int = 0
## ...or this much HP when the gauge is short.
@export var hp_cost_if_gauge_short: int = 0
## The anchor summon loses this much HP (lamp, cheese wheel)...
@export var anchor_hp_cost: int = 0
## ...or this many Bells of duration (lamb).
@export var anchor_bells_cost: int = 0
## The Satchel group goes on its cooldown without rolling.
@export var costs_satchel_roll: bool = false

@export_group("Shape")
## JUMP, RIDE, CROOK: the summon id the Move uses.
@export var anchor_summon: StringName = &""
## JUMP, CROOK: how far that summon may be.
@export var anchor_range: int = 0
## SWAP: range for monsters.
@export var swap_monster_range: int = 0
## SWAP: an allied hero is a target only when the Move is paid with a face
## (or a Step), not with its fallback drawbacks (Recoil, Enrage).
@export var swap_allies_need_face: bool = false
## BEAT: seconds after a Bell that count as on the beat.
@export var beat_window_seconds: float = 1.0

@export_group("Path and landing")
## Lays butter on the hexes of the line (core rules 8.1).
@export var lays_butter: bool = false
## Heat: butter on the path melts.
@export var melts_butter: bool = false
## Damage to every unit on the path, allies included.
@export var path_damage: int = 0
@export var path_status: StringName = &""
@export var path_status_stacks: int = 1
## RIDE: the struck unit takes (base + per hex travelled) * percent / 100.
@export var strike_damage: int = 0
@export var strike_damage_per_hex: int = 0
@export var strike_damage_percent: int = 100
@export var strike_status: StringName = &""
## SINK: units beside the landing hex that have this status gain 1 stack.
@export var landing_status: StringName = &""
## SINK: a hex beside any monster is also a landing hex.
@export var surface_beside_monsters: bool = false

## Sockets, as on cards. `bonus_area` adds reach; `waives_move_cost` skips
## the anchor cost and `drawbacks`; `effects` land on every unit hit.
@export var sockets: Array[SocketData] = []
