class_name CardData
extends Resource
## A card (core rules 5, 16.4). Saved as .tres under res://data/cards/.

## Card category. Rites are passives (at most 2 running), Calls are summons and combo cards.
enum Group { ARTS, RITES, CALLS }
## Where a Fuse waits (core rules 5.9). Ignored when `fuse_seconds` is 0.
enum FuseAnchor { SET, CARRIED, CLUNG }
enum Target {
	SELF,          ## The player.
	UNIT,          ## One unit within range.
	ALLY_OR_SELF,  ## One hero within range.
	LINE,          ## A line of `area` hexes from the player in a direction.
	RADIUS,        ## Every unit within `area` of the player.
	ADJACENT,      ## Every unit adjacent to the player.
	EMPTY_HEX,     ## An empty walkable hex within range (summons).
	HEX,           ## Any hex within range, occupied or not (terrain).
	TRIANGLE,      ## Three touching hexes: one within range and the two beside it towards the chosen direction (Rennet).
	SUMMON_LINE,   ## The hexes between two of the player's `anchor_summon` objects, or (with `line_from_player`) the player and one (lamp lines).
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var group: Group = Group.ARTS
## The card's own cooldown: its hand slot stays locked this long after it is played.
@export_range(0.0, 60.0, 0.5, "or_greater") var cooldown_seconds: float = 3.0
## Pays sink_base + sink_per_face_value × the summed value of the faces it takes.
@export var sink: bool = false
@export var target: Target = Target.UNIT
@export_range(0, 20, 1, "or_greater") var range_hexes: int = 1
## Line length or radius.
@export var area: int = 0
## UNIT cards: also target the monster nearest the chosen one within
## `range_hexes` of the player (Binding Contract). Needs both.
@export var second_monster: bool = false
## UNIT cards with `second_monster`: play without a second monster when none is in range.
@export var second_optional: bool = false
## UNIT cards: the target must lie on one of the six straight lines from the player.
@export var straight_line: bool = false
## Fall Back N (core rules 5.8): after the card resolves (a Fuse card: as it is
## played) the player is pushed N hexes directly away from the target, or stays
## put when the landing hex is unsafe. 0 = none.
@export var fall_back: int = 0
## LINE cards: launch a projectile along the chosen direction instead of hitting
## the line now (projectiles 5). It flies this many hexes from the muzzle, the
## hex beside the player, and the card's effects land on the first unit it hits.
@export var projectile_range: int = 0
## The actor's gauge must be at least this (0 = no check).
@export var gauge_min: int = 0
## HEX cards: the target hex and the hexes beside it in the play's direction and
## the next one clockwise, 3 touching hexes. Without a Fuse, units on them are hit.
@export var triangle: bool = false
## UNIT cards: the target must have a live aimed intent that covers a hero (Claim Denied).
@export var needs_intent_on_hero: bool = false
## ALLY_OR_SELF cards: the target's Tray must hold a face (Collateral).
@export var needs_target_face: bool = false
@export var effects: Array[EffectData] = []
@export var sockets: Array[SocketData] = []
## RITES: status applied to the targets for `duration_bells`.
@export var rite_status: StatusData
@export var duration_bells: int = 0
## CALLS: summon placed on the target hex.
@export var summon: SummonData
## Choices the player makes when playing (Adjust the Odds: Flip, Reroll,
## Gift). Effects with a matching `option` apply.
@export var options: PackedStringArray = PackedStringArray()
## Drawback keywords (core rules 5.8), at most 2.
@export var drawbacks: Array[DrawbackData] = []
## Fuse N (core rules 5.9). 0 resolves the card's effects at once.
@export var fuse_seconds: float = 0.0
@export var fuse_anchor: FuseAnchor = FuseAnchor.SET
## CLUNG: empty clings to the target; otherwise the target must be this summon.
@export var fuse_clung_summon: StringName = &""
## CLUNG area around the unit. 0 is that unit alone.
@export var fuse_area_radius: int = 0
## CLUNG area: the hexes around the unit without the unit's own hex (Boil-Over).
@export var fuse_area_ring: bool = false
## The player's own object the card works through (a lamp): a UNIT card must
## target one, a SUMMON_LINE card draws its lines between them, and any other
## card needs one within `anchor_range` (Carry the Flame lifts it, a projectile
## card launches beside it). Empty = none.
@export var anchor_summon: StringName = &""
## Hexes from the player the anchor must be within (non-UNIT cards). 0 = anywhere.
@export var anchor_range: int = 0
## At least this many of the player's `anchor_summon` objects must be on the board (Gas Curfew). 0 = no check.
@export var anchor_count: int = 0
## SUMMON_LINE: lines may also run from the player to one of the objects (Arc the Wick).
@export var line_from_player: bool = false
## UNIT cards: hit every hero and monster within this many hexes of the target instead of the target (Mantle Glare). 0 = the target.
@export var area_around_target: int = 0
## UNIT cards: the direction picked at play is kept, so a push goes that way (Floodgate Hook).
@export var keeps_direction: bool = false
## The player must stand in a canal hex to play it (Bow Wave).
@export var needs_canal: bool = false
## Fall Back when the card's Fuse ends instead of when it is lit (Sluice Timer).
@export var fall_back_at_fuse: bool = false
## Heat (core rules 8.1): the card melts the butter on every hex it hits or crosses.
@export var heat: bool = false
## CARRIED: stay lit when the caster enters the canal.
@export var fuse_sealed: bool = false
@export var icon: Texture2D

@export_group("Anchors and sequences")
## RADIUS and ADJACENT cards: the area centres on the anchor, which is not
## hit; the player is hit like any other unit (Grater).
@export var anchor_area: bool = false
## HP the anchor loses when the card is played (Grater shaves the wheel).
@export var anchor_hp_cost: int = 0
## UNIT cards: hits up to this many different monsters in order, the first
## taking the first number, and so on (Plain Hunt). Only the last hit gets
## socket damage, Charge and the Answer bonus, and only it gets the card's
## other effects. Command target_ids picks them; missing picks are the
## nearest other monsters in range, ahead of the picked ones.
@export var sequence_damage: PackedInt32Array = PackedInt32Array()
## UNIT cards: only a monster may be chosen.
@export var target_monsters_only: bool = false
## ALLY_OR_SELF cards: a summon may be chosen only if it is the player's own
## summon with this id (Brine Wash: a wheel). Empty allows any ally.
@export var ally_summon: StringName = &""
## SELF cards with an anchor: the units hit are up to this many monsters
## adjacent to any of the player's anchor summons, nearest the player first
## (Steam Bleat).
@export var beside_summons: int = 0
## CALLS summons: HP and Bells instead of the summon's own (0 keeps them).
@export var summon_hp: int = 0
@export var summon_bells: int = 0
## CALLS summons: damage to every adjacent monster when it lands, and to
## whatever stands on the chosen hex if it is taken by then (Lamb in a Crate).
@export var land_damage: int = 0


func base_damage() -> int:
	var total: int = 0
	for e: EffectData in effects:
		if e.kind == EffectData.Kind.DAMAGE:
			total += e.amount
	return total
