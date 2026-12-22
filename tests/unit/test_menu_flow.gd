extends GutTest
## Menus criterion 1: every screen in menus.md exists and is reachable in the
## flow it describes. Criterion 5: the main scene is the screen router.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")


func after_all() -> void:
	Fixture.clean()
	if FileAccess.file_exists(CampaignSave.slot_path(0)):
		DirAccess.remove_absolute(CampaignSave.slot_path(0))


func _press(screen_node_name: String) -> void:
	var b: BaseButton = app.top().find_child(screen_node_name, true, false) as BaseButton
	assert_not_null(b, "button %s on %s" % [screen_node_name, app.top().name])
	if b != null:
		assert_false(b.disabled, "%s enabled" % screen_node_name)
		b.pressed.emit()


func test_main_scene_is_the_menu_app() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/main.tscn")
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Bell & Brine")
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var root: Node = packed.instantiate()
	assert_true(root is MenuApp)
	root.free()


func test_title_uses_art_scene_and_wires_buttons() -> void:
	var title: MenuScreen = app.top()
	assert_true(bool(title.get(&"art_scene_used")), "art title scene instanced")
	var version: Label = title.find_child("VersionLabel", true, false) as Label
	assert_true(version.text.begins_with("Build"))
	_press("SettingsButton")
	assert_eq(app.top().name, "settings")
	app.back()
	_press("CreditsButton")
	assert_eq(app.top().name, "credits")
	app.back()
	_press("CodexButton")
	assert_eq(app.top().name, "codex")
	app.back()
	_press("PlayButton")
	assert_eq(app.top().name, "play")


func test_play_options_reach_their_screens() -> void:
	_press("PlayButton")
	_press("Campaign")
	assert_eq(app.top().name, "campaign_slots")
	app.back()
	_press("Host")
	assert_eq(app.top().name, "host")
	assert_eq(app.net.role, NetSession.Role.HOST)
	var address: Label = app.top().find_child("Address", true, false) as Label
	assert_string_contains(address.text, ":")
	assert_string_contains(address.text, str(app.settings.get_int("network", "default_port")))
	_press("OpenLobby")
	assert_eq(app.top().name, "net_lobby")
	app.to_title()
	assert_eq(app.net.role, NetSession.Role.OFFLINE)
	_press("PlayButton")
	_press("JoinbyIP")
	assert_eq(app.top().name, "join")
	var join: Node = app.top()
	(join.get(&"ip_field") as LineEdit).text = ""
	_press("Join")
	assert_string_contains((join.get(&"error_label") as Label).text, "IP")
	assert_eq(app.top().name, "join", "a blank address stays on the form")


func test_solo_play_does_not_open_a_server() -> void:
	_press("PlayButton")
	_press("Standardfight")
	assert_eq(app.top().name, "class_select")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)
	app.to_title()
	_press("PlayButton")
	_press("Campaign")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)
	app.to_title()
	_press("PlayButton")
	_press("Endless")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)


func test_host_lobby_starts_a_shared_fight_when_everyone_is_ready() -> void:
	_press("PlayButton")
	_press("Host")
	assert_eq(app.net.role, NetSession.Role.HOST)
	_press("OpenLobby")
	var lobby: Node = app.top()
	assert_eq(lobby.name, "net_lobby")
	var pick: OptionButton = lobby.get(&"class_pick") as OptionButton
	assert_eq(pick.item_count, 10)
	assert_eq(pick.item_count, FightRunner.class_registry().size())
	var start: Button = lobby.get(&"start_button") as Button
	assert_true(start.disabled, "Start stays locked until everyone is ready")
	(lobby.get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_false(start.disabled)
	_press("Start")
	assert_eq(app.top().name, "fight")
	var fight: FightScreen = app.top() as FightScreen
	assert_not_null(fight.session)
	assert_not_null(fight.session.battle)
	assert_not_null(app.net.battle, "Start gives NetSession the battle built from the setup")
	assert_eq(fight.session.battle, app.net.battle, "the fight screen plays the shared battle")
	assert_eq(fight.session.net, app.net)
	assert_eq(app.net.my_player_id, 0)
	assert_true(app.session.quick_fight)
	var expected: StringName = FightRunner.class_registry()[0].id
	assert_eq(fight.session.hero().hero.class_data.id, expected)
	app.to_title()
	assert_eq(app.net.role, NetSession.Role.OFFLINE)
	_press("PlayButton")
	_press("Host")
	assert_eq(app.net.role, NetSession.Role.HOST, "the port is free for another host")
	app.to_title()


func test_join_timeout_returns_to_play() -> void:
	_press("PlayButton")
	_press("JoinbyIP")
	var join: Node = app.top()
	(join.get(&"ip_field") as LineEdit).text = "127.0.0.1"
	(join.get(&"port_field") as SpinBox).value = 40123
	join.set(&"timeout_seconds", 0.4)
	_press("Join")
	assert_true(await _until(func() -> bool: return app.top().name == "play", 2.0), "failed join returns to Play")
	var notice: Label = app.top().find_child("NetNotice", true, false) as Label
	assert_string_contains(notice.text, "Could not join")
	assert_eq(Array(app.settings.recent_addresses())[0], "127.0.0.1:40123")
	assert_eq(app.net.role, NetSession.Role.OFFLINE)


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())


func test_campaign_reaches_lobby_through_map_and_intro() -> void:
	_press("PlayButton")
	_press("Campaign")
	_press("Slot3")
	assert_eq(app.top().name, "night_select")
	_press("PlayNight")
	assert_eq(app.top().name, "lobby", "Night 1 opens the lobby before the intro")
	(app.top().get(&"ready_toggle") as CheckButton).button_pressed = true
	_press("Start")
	assert_eq(app.top().name, "class_select")
	_press("stoker")
	_press("Confirm")
	assert_eq(app.top().name, "bag_pool", "the hero takes bags from the pool before the Night")
	_press("Done")
	assert_eq(app.top().name, "story_intro")
	assert_eq((app.top().find_child("PanelCount", true, false) as Label).text, "Panel 1 of 8")
	_press("Skip")
	assert_eq(app.top().name, "tallow_map")
	DirAccess.remove_absolute(CampaignSave.slot_path(2))


func test_full_night_flow() -> void:
	# The Long Night plays from a campaign's pool, so it needs a slot that cleared Night 1.
	var campaign: CampaignSave = CampaignSave.new()
	campaign.record_clear(1)
	campaign.save_to(CampaignSave.slot_path(0))
	_press("PlayButton")
	_press("Endless")
	_press("LongSlot1")
	_press("OpenLobby")
	assert_eq(app.top().name, "lobby")
	var lobby: Node = app.top()
	assert_true((lobby.get(&"start_button") as Button).disabled, "Start locked until everyone is ready")
	(lobby.get(&"ready_toggle") as CheckButton).button_pressed = true
	assert_string_contains((lobby.get(&"scaling_label") as Label).text, "1 player")
	_press("Start")
	assert_eq(app.top().name, "class_select")
	_press("stoker")
	_press("Confirm")
	assert_eq(app.top().name, "bag_pool", "the Long Night draws its bags from the campaign's pool first")
	_press("Done")
	assert_eq(app.top().name, "story_intro")
	app.session.fight_seed = 7
	_press("Skip")
	assert_eq(app.top().name, "wave_preview")
	assert_not_null(app.session.long_night)
	assert_not_null(app.session.run_deck)
	_press("Continue")
	assert_eq(app.top().name, "fight")
	(app.top() as FightScreen).open_pause()
	assert_eq(app.top().name, "pause_menu")
	assert_true(app.top().is_overlay)
	app.top().call(&"resume")
	app.pop()
	_win_fight()
	_press("Continue")
	assert_eq(app.top().name, "wave_preview", "a won wave opens the next preview")
	_press("Continue")
	assert_eq(app.top().name, "fight")
	_win_fight()
	_press("Continue")
	assert_eq(app.top().name, "wave_preview")
	_press("Continue")
	# A lost wave ends the night.
	app.pop()
	app.session.long_night.phase = LongNightRun.Phase.FIGHT
	app.push(&"fight_result", {"stats": {"outcome": "loss"}, "quick": false})
	_press("Continue")
	assert_eq(app.top().name, "story_intro")
	_press("Skip")
	assert_eq(app.top().name, "night_summary")
	_press("Continue")
	assert_eq(app.top().name, "lobby")
	assert_gt(app.unlocks.sightings_of("enemy/spawnling"), 0, "fighting records sightings")


## Lets the batch bot play the fight on top through its input layer.
func _win_fight() -> void:
	var fight: FightScreen = app.top() as FightScreen
	assert_not_null(fight, "fight screen on top")
	fight.autoplay = FightAutoplay.new(fight, BotPolicy.new(fight.session.battle.rules, "batch"))
	var guard: int = 0
	while not fight.session.battle.ended and guard < 100:
		fight.run_ticks(300)
		guard += 1
	assert_eq(fight.session.battle.outcome, "win")
	fight.finish()
	assert_eq(app.top().name, "fight_result")


func test_tab_switches_codex_and_settings_tabs() -> void:
	var codex: MenuScreen = app.push(&"codex")
	assert_eq(codex.get(&"category"), &"classes")
	assert_true(codex.on_tab(1))
	assert_eq(codex.get(&"category"), &"cards")
	app.pop()
	var settings: MenuScreen = app.push(&"settings")
	var tabs: TabContainer = settings.get(&"tabs")
	settings.on_tab(-1)
	assert_eq(tabs.current_tab, tabs.get_tab_count() - 1)


func test_codex_back_follows_link_trail() -> void:
	var codex: MenuScreen = app.push(&"codex", {"key": "card/jab"})
	codex.call(&"open_key", "class/stoker")
	codex.call(&"open_key", "dice_group/firebox")
	assert_eq(codex.get(&"current_key"), "dice_group/firebox")
	app.back()
	assert_eq(codex.get(&"current_key"), "class/stoker")
	app.back()
	assert_eq(codex.get(&"current_key"), "card/jab")
	app.back()
	assert_eq(app.top().name, "title")
