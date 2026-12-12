extends Control
## Placeholder main screen. Replaced by the real menu once gameplay exists.

@onready var _version_label: Label = %VersionLabel


func _ready() -> void:
	var version: Dictionary = Engine.get_version_info()
	_version_label.text = "Godot %s - scaffold build, no gameplay yet" % version.get("string", "?")
