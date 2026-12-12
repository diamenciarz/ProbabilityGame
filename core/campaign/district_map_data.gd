class_name DistrictMapData
extends Resource
## A campaign district: nodes in the order the night plays them.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var summary: String = ""
@export var nodes: Array[MapNodeData] = []
