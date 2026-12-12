class_name MoveOption
extends RefCounted
## What a hero's Move can do right now, for the view (Battle.move_option()).
## The class Move from its MoveData, or the rules' Step for a class without
## one. Pure data: building it changes nothing in the Battle.

var id: StringName = &""
var display_name: String = ""
var description: String = ""
## True for a class Move (MoveData), false for the rules' Step.
var is_class_move: bool = false
## Motion face paying for it (-1 = the Move's own cooldown and cost).
var face_uid: int = -1
## Empty when the Move can be made now, otherwise why not.
var reason: String = ""
## Hexes the hero may end on.
var destinations: Array[Vector2i] = []
## For a class Move: hexes it passes over on the way to each destination.
var paths: Dictionary[Vector2i, Array] = {}
## Text of what it costs, built from data.
var cost_text: String = ""
