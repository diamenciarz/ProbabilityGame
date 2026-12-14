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
## Placing one more than `cap` puts out the owner's oldest instead of being refused (lamps).
@export var cap_replaces_oldest: bool = false
## Declared every Bell. Null for objects that do not attack.
@export var intent: IntentData
## Each Bell, every ally adjacent to it heals this much (Simmer's cauldron).
@export var bell_heal_adjacent_allies: int = 0
## Each Bell, every hero adjacent to it gains this many Essence faces of the
## element socketed when it was placed.
@export var bell_faces_adjacent_heroes: int = 0
## Hexes the object spans (2: the second goes on the chosen side; one HP pool).
@export var span: int = 1
## Blocks lines: card lines and aimed intents stop at it.
@export var blocks_lines: bool = false
## Damage to every adjacent monster when it is placed.
@export var land_damage_adjacent_monsters: int = 0
## Each Bell, every monster within `bell_status_radius` gains this status.
@export var bell_status_monsters: StringName = &""
@export var bell_status_radius: int = 1
## As it lands and at each Bell, every empty adjacent hex is buttered with its
## owner's butter (Butter Churn).
@export var bell_butter_adjacent: bool = false
## Each Bell, the adjacent monster with the least HP takes 1 damage per Force
## on the face in the card's [F] socket (Butter Churn's dasher). Needs a
## socket with `damage_per_force` 1.
@export var bell_thump_from_force: bool = false
## Each Bell, butter on adjacent hexes melts (heat).
@export var melts_butter_adjacent: bool = false
## A unit bumped into it takes this much extra Bump damage...
@export var bump_extra_damage: int = 0
## ...and gains this status.
@export var bump_status: StringName = &""
@export var bump_status_stacks: int = 0
## Faces the owner gains when this summon is killed (0 = none). Running out
## of Bells does not grant them. A 2-hex object grants them once.
@export var on_death_faces: int = 0
## Symbol on those faces, one each. The tin lamb drops `motion x1`.
@export var on_death_symbol: StringName = &"motion"
