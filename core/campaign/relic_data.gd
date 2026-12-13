class_name RelicData
extends Resource
## A passive that lasts the rest of the night. `effect` is the rules hook.
## The hooks apply to the hero who holds the relic (`RelicEffects`).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var flavour: String = ""
@export var effect: StringName = &""
## Integer hooks (stars, bonus damage, a Ward face).
@export var amount: int = 0
@export var party_only: bool = false
