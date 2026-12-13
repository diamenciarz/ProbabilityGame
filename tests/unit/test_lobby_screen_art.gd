extends GutTest
## The net lobby shows the lobby art when its files exist and builds the plain
## rows when they are missing.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_each() -> void:
	AssetLookup.enabled = true


func after_all() -> void:
	Fixture.clean()


func _open_lobby() -> MenuScreen:
	(app.top().find_child("PlayButton", true, false) as BaseButton).pressed.emit()
	(app.top().find_child("Host", true, false) as BaseButton).pressed.emit()
	(app.top().find_child("OpenLobby", true, false) as BaseButton).pressed.emit()
	assert_eq(app.top().name, "net_lobby")
	return app.top()


func test_lobby_shows_art_when_files_exist() -> void:
	var lobby: MenuScreen = _open_lobby()
	assert_true(bool(lobby.get(&"art_rows")))
	assert_not_null(lobby.find_child("LobbyBackground", true, false))
	assert_not_null(lobby.find_child("PlayersPanel", true, false))
	var players: Node = lobby.find_child("Players", true, false)
	assert_eq(players.get_child_count(), LobbyState.MAX_PLAYERS, "one plaque per slot, empty ones too")
	var empty: Label = players.get_child(1).find_child("SlotName", true, false) as Label
	assert_eq(empty.text, "Waiting for a player…")
	assert_eq(players.get_child(0).custom_minimum_size, AssetLookup.LOBBY_SLOT_SIZE * 0.5)


func test_ready_and_start_play_their_sounds() -> void:
	var lobby: MenuScreen = _open_lobby()
	var ready: CheckButton = lobby.get(&"ready_toggle") as CheckButton
	ready.button_pressed = true
	assert_eq(lobby.get(&"sounds_played"), PackedStringArray([AssetLookup.LOBBY_READY]))
	ready.button_pressed = false
	assert_eq((lobby.get(&"sounds_played") as PackedStringArray).size(), 1, "only turning ready on plays it")
	ready.button_pressed = true
	(lobby.get(&"start_button") as BaseButton).pressed.emit()
	assert_eq(app.top().name, "fight")
	assert_eq(lobby.get(&"sounds_played"), PackedStringArray([AssetLookup.LOBBY_READY, AssetLookup.LOBBY_READY, AssetLookup.LOBBY_START]))


func test_lobby_builds_plain_when_art_is_missing() -> void:
	AssetLookup.enabled = false
	var lobby: MenuScreen = _open_lobby()
	assert_false(bool(lobby.get(&"art_rows")))
	assert_null(lobby.find_child("LobbyBackground", true, false))
	assert_null(lobby.find_child("PlayersPanel", true, false))
	var players: Node = lobby.find_child("Players", true, false)
	assert_eq(players.get_child_count(), 1)
	assert_true(players.get_child(0) is Label)
	assert_true((players.get_child(0) as Label).text.contains("Not ready"))
	assert_true((players.get_child(0) as Label).text.ends_with("Host"))
	(lobby.get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_eq(lobby.get(&"sounds_played"), PackedStringArray([AssetLookup.LOBBY_READY]), "a missing sound is silent but still logged")
