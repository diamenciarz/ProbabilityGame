class_name CampaignCatalog
extends RefCounted
## Enemy and arena resources keyed by id. Built by scanning data/ so a new
## .tres is found with no code change. Not a Node.

var enemies: Dictionary[StringName, EnemyData] = {}
var arenas: Dictionary[StringName, ArenaData] = {}


static func scan(enemies_dir: String = "res://data/enemies", arenas_dir: String = "res://data/arenas") -> CampaignCatalog:
	var catalog := CampaignCatalog.new()
	catalog._load_dir(enemies_dir)
	catalog._load_dir(arenas_dir)
	return catalog


func enemy(id: StringName) -> EnemyData:
	if enemies.has(id):
		return enemies[id]
	return null


func arena(id: StringName) -> ArenaData:
	if arenas.has(id):
		return arenas[id]
	return null


func fallback_arena() -> ArenaData:
	var small: ArenaData = arena(&"lockhaven_small")
	if small != null:
		return small
	for id: StringName in arenas:
		return arenas[id]
	return null


func _load_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for file: String in dir.get_files():
		var name := file.trim_suffix(".remap")
		if not name.ends_with(".tres") and not name.ends_with(".res"):
			continue
		var res: Resource = load(dir_path.path_join(name))
		var loaded_enemy := res as EnemyData
		if loaded_enemy != null and loaded_enemy.id != &"":
			enemies[loaded_enemy.id] = loaded_enemy
			continue
		var loaded_arena := res as ArenaData
		if loaded_arena != null and loaded_arena.id != &"":
			arenas[loaded_arena.id] = loaded_arena
