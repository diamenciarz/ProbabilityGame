class_name ElementData
extends Resource
## One of the eight elements (elements.md). Saved under res://data/elements/.

@export var id: StringName = &""
@export var display_name: String = ""
## Status applied to units hit by this element.
@export var status: StatusData
## If either is above 0, allies hit get this instead of the status.
@export var ally_heal: int = 0
@export var ally_rind: int = 0
## Heat: a hit of this element melts butter on the hex (core rules 8.1).
@export var melts_butter: bool = false
