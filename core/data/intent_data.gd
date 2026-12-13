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
## Dread (core rules 6.4): a hero hit is Staggered unless braced, and a hero
## is targeted by at most one Dread intent at a time.
@export var dread: bool = false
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
