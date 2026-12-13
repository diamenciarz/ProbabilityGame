extends GutTest
## The network lobby draws the section 26 plaques when the files are present,
## and the plain shapes when AssetLookup is forced to miss.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func after_each() -> void:
	AssetLookup.enabled = true


func after_all() -> void:
	Fixture.clean()


func test_lobby_builds_with_art() -> void:
	var screen: MenuScreen = _open(true)
	var bg: TextureRect = screen.get_node("LobbyBackground") as TextureRect
	assert_not_null(bg)
	assert_eq(bg.texture, AssetLookup.lobby_background())
	var panel: PanelContainer = screen.find_child("LobbyPanel", true, false) as PanelContainer
	assert_not_null(panel)
	var style: StyleBoxTexture = panel.get_theme_stylebox(&"panel") as StyleBoxTexture
	assert_not_null(style)
	assert_eq(style.texture, AssetLookup.lobby_panel())
	assert_eq(style.texture_margin_left, AssetLookup.LOBBY_PANEL_MARGIN)
	var seated: LobbySlotView = _slot(screen, 1)
	var frame: TextureRect = seated.get_node("Frame") as TextureRect
	assert_eq(frame.texture, AssetLookup.lobby_slot_frame(1))
	var portrait: TextureRect = seated.get_node("Portrait") as TextureRect
	assert_eq(portrait.texture, AssetLookup.class_portrait(&"stoker"))
	var lamp: TextureRect = seated.get_node("Lamp") as TextureRect
	assert_eq(lamp.texture, AssetLookup.ready_lamp(false))
	var host: TextureRect = seated.get_node("Host") as TextureRect
	assert_eq(host.texture, AssetLookup.host_mark())
	assert_eq((seated.get_node("Name") as Label).text, "Ada")
	assert_eq((seated.get_node("ReadyWord") as Label).text, "Not ready")
	var empty: LobbySlotView = _slot(screen, 2)
	assert_eq((empty.get_node("Frame") as TextureRect).texture, AssetLookup.lobby_slot_frame(0))
	assert_eq((empty.get_node("Name") as Label).text, LobbySlotView.WAITING)
	assert_null(empty.get_node_or_null("Portrait"))
	assert_null(empty.get_node_or_null("Lamp"))
	assert_null(empty.get_node_or_null("Host"))
	assert_eq(_slot(screen, 1).get_parent().get_child_count(), LobbyState.MAX_PLAYERS)
	var voice: AudioStreamPlayer = screen.get_node("LobbySfx") as AudioStreamPlayer
	(screen.get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_eq(voice.stream, AssetLookup.sfx(AssetLookup.LOBBY_READY))
	seated = _slot(screen, 1)
	assert_eq((seated.get_node("Lamp") as TextureRect).texture, AssetLookup.ready_lamp(true))
	var start: Button = screen.get(&"start_button") as Button
	assert_false(start.disabled)
	start.pressed.emit()
	assert_eq(voice.stream, AssetLookup.sfx(AssetLookup.LOBBY_START))
	assert_eq(app.top().name, "fight")
	assert_not_null(app.lobby.fight)
	assert_eq(app.lobby.fight.rng_seed, app.session.fight_seed)
	assert_eq(app.lobby.fight.class_ids[0], &"stoker")
	assert_eq(app.net.hero_for_peer(1), 1)
	assert_true(app.net.heroes_bound)
	assert_null(app.net.battle)
	assert_false(app.net.running)


func test_lobby_builds_with_art_missing() -> void:
	var screen: MenuScreen = _open(false)
	assert_null(screen.find_child("LobbyBackground", true, false))
	assert_null(screen.find_child("LobbyPanel", true, false))
	var seated: LobbySlotView = _slot(screen, 1)
	var plate: ColorRect = seated.get_node("Frame") as ColorRect
	assert_eq(plate.color, LobbySlotView.BRASS)
	var portrait: Label = seated.get_node("Portrait") as Label
	assert_eq(portrait.text, _stoker_name())
	var lamp: LobbySlotView.LampFallback = seated.get_node("Lamp") as LobbySlotView.LampFallback
	assert_not_null(lamp)
	assert_false(lamp.lit)
	assert_eq((seated.get_node("Host") as Label).text, "Host")
	var empty: LobbySlotView = _slot(screen, 6)
	assert_eq((empty.get_node("Frame") as ColorRect).color, LobbySlotView.IRON)
	assert_eq((empty.get_node("Name") as Label).text, LobbySlotView.WAITING)
	assert_not_null(screen.find_child("Ready", true, false))
	assert_not_null(screen.find_child("Start", true, false))
	var voice: AudioStreamPlayer = screen.get_node("LobbySfx") as AudioStreamPlayer
	(screen.get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_null(voice.stream)
	assert_true((_slot(screen, 1).get_node("Lamp") as LobbySlotView.LampFallback).lit)
	assert_eq(_slot(screen, 1).get_parent().get_child_count(), 6)


func _open(with_art: bool) -> MenuScreen:
	AssetLookup.enabled = with_art
	app = Fixture.make_app()
	add_child_autofree(app)
	app.net.role = NetSession.Role.HOST
	app.lobby.state.add_player(1, "Ada")
	app.lobby.state.set_class(1, &"stoker")
	return app.push(&"net_lobby")


func _slot(screen: Node, index: int) -> LobbySlotView:
	return screen.find_child("Slot%d" % index, true, false) as LobbySlotView


func _stoker_name() -> String:
	for class_data: ClassData in FightRunner.class_registry():
		if class_data.id == &"stoker":
			return class_data.display_name
	return ""
