class_name SummonData
extends Resource
## A summon or object placed by a Calls card. Saved under res://data/summons/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: int = 1
## Lasts this many Bells (0 = until destroyed).
@export var duration_bells: int = 0
@export var move: int = 0
## Max alive per hero.
@export var cap: int = 1
## Declared every Bell. Null for objects that do not attack.
@export var intent: IntentData
## Each Bell, every ally adjacent to it heals this much (Simmer's cauldron).
@export var bell_heal_adjacent_allies: int = 0
## Each Bell, every hero adjacent to it gains this many Essence faces of the
## element socketed when it was placed.
@export var bell_faces_adjacent_heroes: int = 0
