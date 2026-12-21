class_name ArenaData
extends Resource
## A fight map. Hexes within `radius` of (0, 0) are street unless listed.

@export var id: StringName = &""
@export var radius: int = 5
## District art set (AssetLookup.district_tile): tiles and a backdrop under
## res://assets/tiles/<district>/. Empty: the shared tiles.
@export var district: StringName = &""
@export var streets: Array[Vector2i] = []
@export var canal: Array[Vector2i] = []
@export var walls: Array[Vector2i] = []
## Objective hexes. Each blocks movement and lines and has its own HP.
@export var buildings: Array[Vector2i] = []
## Canal hexes where monsters surface.
@export var wellsprings: Array[Vector2i] = []
@export var hero_spawns: Array[Vector2i] = []
## Where monsters present at Bell 0 start, in order.
@export var monster_spawns: Array[Vector2i] = []
