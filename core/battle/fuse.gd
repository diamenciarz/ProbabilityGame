class_name Fuse
extends RefCounted
## One lit Fuse (core rules 5.9): card effects, fused drawbacks, or both,
## waiting on simulated ticks.

var id: int = 0
## Lighting order. Same-tick Fuses resolve in this order.
var order: int = 0
var caster_id: int = -1
var card: CardData
var slot: int = -1
var lit_tick: int = 0
var lit_bell: int = 0
## Tick the card's effects resolve. Unused once `effects_done`.
var resolve_tick: int = 0
var anchor: CardData.FuseAnchor = CardData.FuseAnchor.SET
var direction: int = -1
var kick_dir: int = -1
## Last hex of a Carried caster or a Clung unit.
var origin: Vector2i = Vector2i.ZERO
## SET: the hex whose becoming canal snuffs the Fuse (the first aimed hex).
var aim_hex: Vector2i = Vector2i.ZERO
var clung_id: int = -1
var single_target: bool = false
var sealed: bool = false
## Offsets from the anchor, Carried and Clung. Empty for Set.
var offsets: Array[Vector2i] = []
## Absolute hexes for a Set Fuse.
var hexes: Array[Vector2i] = []
var ctx: Battle.PlayContext
var drawbacks: Array[DrawbackData] = []
var drawback_due: Array[int] = []
var drawback_paid: Array[bool] = []
var effects_done: bool = false
## A charge socket was empty at play. Gutters at `gutter_tick`.
var charge_pending: bool = false
var gutter_tick: int = -1
## Set while this Fuse's effects are resolving, so a Down it causes
## skips the drawbacks without a second snuff of the effects.
var resolving: bool = false
var cancel_rest: bool = false
