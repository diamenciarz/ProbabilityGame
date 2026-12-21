class_name IntentData
extends Resource
## A telegraphed attack (core rules 6). Monsters and summons declare these.

enum Speed { STANDARD, SLOW, SNAP }
enum Anchor { AIMED, MARKED }

@export var id: StringName = &""
@export var speed: Speed = Speed.STANDARD
@export var anchor: Anchor = Anchor.AIMED
## AIMED: offsets relative to the owner, facing direction 0 (east).
## MARKED: offsets relative to the chosen centre hex.
@export var offsets: Array[Vector2i] = [Vector2i(1, 0)]
## MARKED: the centre must be within this many hexes of the owner.
@export var marked_range: int = 0
@export var damage: int = 0
@export var push: int = 0
## Only monsters are valid targets (summon intents).
@export var targets_monsters: bool = false
## Units on the owner's side are never hit, and a hero's take-hold intent
## aims at the nearest unit of the other side (the Half-Drowned's Corruption).
@export var spares_allies: bool = false
## Status applied to every unit hit (a lamb's nibble: Corroded).
@export var status: StringName = &""
@export var status_stacks: int = 1
## MARKED: an opening declaration centres on the hero with the most HP
## (Old Gloam's Undertoll).
@export var target_highest_hp: bool = false
## MARKED: the centre must be a hero's hex (the Dredger's Undertow).
@export var centre_on_hero: bool = false
## Pulls each unit it hits this many hexes toward the monster, after the push.
@export var pull: int = 0
## A hero it hits is Exposed.
@export var exposes: bool = false
## After the hit resolves, the monster lands on the marked centre, or the
## nearest free hex beside it when that hex is taken.
@export var leap: bool = false
## On declare, other monsters within `ward_radius` gain this much Ward.
@export var ward_allies: int = 0
@export var ward_radius: int = 2
## On declare, the monster applies this status to itself.
@export var self_status: StringName = &""
@export var self_status_stacks: int = 1
## Slow projectile (docs/rules/projectiles.md, section 4.5): on resolve the owner
## rolls a shot down its facing instead of hitting its hexes at once. The shot
## takes `damage` and `push` to the first unit it meets, of any side; the
## telegraph shows the lane. 0: an ordinary intent.
@export var projectile_range: int = 0
## Art id of the shot (AssetLookup.projectile_frames), such as rolling_keg.
@export var projectile_id: StringName = &""
## A hero hit on the shot turns it round (the Vat-Mother's kegs). A turned shot
## that reaches its owner deals `return_damage` to it and cancels its live intent.
@export var reversible: bool = false
@export var return_damage: int = 0
## Shots of this intent one owner may have rolling at once.
@export var projectile_max_live: int = 3
## Charge (the Slag Hauler): on resolve the owner walks this many hexes down
## its facing and stops at the first unit, wall or edge. The unit it meets
## takes `damage` and `push`. 0: an ordinary intent. `offsets` stay as the
## lane the telegraph shows.
@export var charge_range: int = 0
## On resolve, plates the neighbouring monster with the most HP with this
## Barnacle guard (the Riveter). Null: no plate.
@export var grant_guard: GuardData
## On resolve, lays this terrain status on every hex of the intent
## (the Unrung's slag pours). Empty: no terrain.
@export var lay_terrain: StringName = &""
## Bells the laid terrain lasts. 0: until the fight ends.
@export var lay_terrain_bells: int = 0
## Witness tape: hexes strictly between the owner and its partner, when they
## stand on a hex line at least 2 apart. Off the line, the tape hits nothing.
@export var pair_line: bool = false
## Aimed row that runs from the owner to the arena edge (the Auditor's rows).
## A building still stops the ray.
@export var wall_to_wall: bool = false
## Support intent: no hexes, does not hit. Detune is a support intent.
@export var support: bool = false
## Cancelled if the owner takes hero damage, is moved or knocked down, is
## Lulled or dies before it resolves. An interruption is an Answer.
@export var interruptible: bool = false
## Sideways push: 0 none, +1 clockwise round the owner, -1 counter-clockwise.
@export var push_turn: int = 0
## For each hex of the resolved area: if free, place this enemy; if occupied,
## the occupant takes `spawn_damage` and nothing surfaces.
@export var spawn_enemy: EnemyData
@export var spawn_damage: int = 0
## Adds `shift_bell` seconds to the offset of the note `target_note` places
## ahead (1 = the next Bell). `shift_away` adds in the direction the note
## already leans (either way if it is in tune).
@export var shift_bell: float = 0.0
@export var target_note: int = 1
@export var shift_away: bool = false
## The target monster's live intent deals × this damage and resolves first.
## 0: no empower. Downbeat uses 2.
@export var empower_intent: int = 0
## Hits units of every side (the Leviathan). Default monster intents already
## hit every unit in their hexes.
@export var hits_all_sides: bool = false
## Slow projectile whose origin is an arena-edge hex, not a unit (Mooring Throw).
@export var from_edge: bool = false
