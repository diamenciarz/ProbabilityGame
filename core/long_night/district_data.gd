class_name DistrictData
extends RefCounted
## A night's Long Night entry: arenas, home roster and boss, built from NightData.

var id: StringName = &""
var display_name: String = ""
var night: int = 1
var home_roster: PackedStringArray = PackedStringArray()
var boss_id: StringName = &""
var fight_nodes: Array[MapNodeData] = []
var boss_node: MapNodeData
var rhythm: bool = false
var leviathan_surge: bool = false


static func from_night(night_data: NightData, night_number: int, roster: PackedStringArray, boss: StringName) -> DistrictData:
	var d := DistrictData.new()
	d.night = night_number
	d.home_roster = roster
	d.boss_id = boss
	if night_data == null:
		return d
	d.rhythm = night_data.rhythm
	d.leviathan_surge = night_data.leviathan_surge
	if night_data.map != null:
		d.id = night_data.map.id
		d.display_name = night_data.map.display_name
		for node: MapNodeData in night_data.map.nodes:
			if node == null:
				continue
			if node.kind == MapNodeData.Kind.BOSS:
				d.boss_node = node
			else:
				d.fight_nodes.append(node)
	if d.display_name == "":
		d.display_name = night_data.display_name
	return d


func fight_arenas() -> Array[ArenaData]:
	var out: Array[ArenaData] = []
	for node: MapNodeData in fight_nodes:
		if node.arena != null:
			out.append(node.arena)
	return out
