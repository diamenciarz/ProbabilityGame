class_name RelicData
extends Resource
## A passive that lasts the rest of the night. `effect` is the rules hook.
## `volley_window_seconds` widens the next fight's Volley window. The other
## hooks apply to the hero who holds the relic (`RelicEffects`).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var flavour: String = ""
@export var effect: StringName = &""
## Integer hooks (stars, bonus damage, a Ward face).
@export var amount: int = 0
## Hooks measured in seconds (`volley_window_seconds`).
@export var seconds: float = 0.0
@export var party_only: bool = false
