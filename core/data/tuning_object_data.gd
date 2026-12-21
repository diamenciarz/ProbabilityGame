class_name TuningObjectData
extends Resource
## An object that, when hit, shifts the next Bell (Night 5 Tuning Weights).
## Night 5 draws a random sign for each Weight at night start.

@export var id: StringName = &""
@export var display_name: String = ""
## Hex the object occupies.
@export var hex: Vector2i = Vector2i.ZERO
## Seconds added to the next Bell. Sign is assigned at night start when
## `random_sign` is true; otherwise this value is used as written.
@export var amount: float = 0.5
## After a hit the Weight cannot move the Bell again for this many seconds.
@export var settle_seconds: float = 1.0
## Night 5: the sign of `amount` is drawn at night start.
@export var random_sign: bool = true
