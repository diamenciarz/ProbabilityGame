class_name NightContent
extends RefCounted
## A loaded night plus the enemy catalogue it resolves ids against.

const NIGHT1_PATH: String = "res://data/campaign/night1.tres"

var night: NightData
var catalog: CampaignCatalog


static func load_night(path: String = NIGHT1_PATH) -> NightContent:
	var content := NightContent.new()
	content.night = load(path) as NightData
	content.catalog = CampaignCatalog.scan()
	return content


## The enemy for `id`, or the tide list's fallback, or a Spawnling.
func resolve_enemy(id: StringName) -> EnemyData:
	var direct: EnemyData = catalog.enemy(id)
	if direct != null:
		return direct
	if night != null and night.tides != null:
		var fallback_id: StringName = night.tides.fallback(id)
		if fallback_id != &"":
			var fallback_enemy: EnemyData = catalog.enemy(fallback_id)
			if fallback_enemy != null:
				return fallback_enemy
	return catalog.enemy(&"spawnling")
