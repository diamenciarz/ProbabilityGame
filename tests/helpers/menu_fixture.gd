extends RefCounted
## Builds a MenuApp for tests with its own settings and unlock files, so
## tests never touch the player's real user:// saves.

const SETTINGS_PATH: String = "user://gut_menu_settings.cfg"
const UNLOCKS_PATH: String = "user://gut_menu_unlocks.tres"


static func clean() -> void:
	for p: String in [SETTINGS_PATH, UNLOCKS_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## A MenuApp that has not started (no title screen). Add it to the tree.
## Its profile has walked every Road at Dusk, so a campaign goes straight from
## the story intro to the map; pass `roads_walked` false to walk them.
static func make_app(roads_walked: bool = true) -> MenuApp:
	clean()
	if roads_walked:
		var profile: UnlockState = UnlockState.new()
		RoadBook.load_default().mark_all_walked(profile)
		profile.save_to(UNLOCKS_PATH)
	var app: MenuApp = MenuApp.new()
	app.settings_path = SETTINGS_PATH
	app.unlocks_path = UNLOCKS_PATH
	app.campaign_slots_root = ""
	app.auto_start = false
	app.size = Vector2(1920, 1080)
	return app
