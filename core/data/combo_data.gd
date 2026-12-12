class_name ComboData
extends Resource
## A combo between two elements (elements.md). Fires when a hit carrying one
## element lands on a unit holding the other element's status.

@export var id: StringName = &""
@export var display_name: String = ""
@export var element_a: StringName = &""
@export var element_b: StringName = &""
## Statuses kept instead of consumed (by status id).
@export var keeps: Array[StringName] = []
@export var effects: Array[EffectData] = []


func matches(a: StringName, b: StringName) -> bool:
	return (a == element_a and b == element_b) or (a == element_b and b == element_a)
