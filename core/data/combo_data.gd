class_name ComboData
extends Resource
## A combo (elements.md). Fires when a hit carrying the detonator element
## lands on a unit holding the primer element's lasting status. The other
## order fizzles.

@export var id: StringName = &""
@export var display_name: String = ""
## Element whose lasting status primes the target.
@export var primer: StringName = &""
## Element of the hit that fires the combo.
@export var detonator: StringName = &""
## Statuses kept instead of consumed (by status id).
@export var keeps: Array[StringName] = []
@export var effects: Array[EffectData] = []


func matches(primer_element: StringName, detonator_element: StringName) -> bool:
	return primer_element == primer and detonator_element == detonator
