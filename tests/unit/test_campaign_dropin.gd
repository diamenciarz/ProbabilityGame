extends GutTest

const BagFixture := preload("res://tests/helpers/bag_fixture.gd")
## Drop-in (docs/campaign/nights-2-5.md 1.3, docs/ui/menus.md): a player who
## joins a campaign gets the host's campaign state and a valid loadout from the
## pool. The host owns the campaign; a client asks and shows the copy it gets.

const PORT: int = 36290

var _roots: Array[Node] = []


func after_each() -> void:
	for root: Node in _roots:
		if not is_instance_valid(root):
			continue
		var session: NetSession = root.get_node_or_null("NetSession") as NetSession
		if session != null:
			session.leave()
	_roots.clear()


func _campaign() -> CampaignSave:
	var s: CampaignSave = CampaignSave.new()
	s.record_clear(1)
	s.record_clear(2)
	BagFixture.award(s, &"wet_pennies", 1)
	BagFixture.award(s, &"old_ladle", 2)
	s.drop_in(&"stoker")
	s.equip(&"stoker", &"old_ladle")
	return s


func _mount() -> LobbyRoom:
	var root: Node = Node.new()
	root.name = "NetRoot"
	add_child_autofree(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var session: NetSession = NetSession.new()
	session.name = "NetSession"
	var room: LobbyRoom = LobbyRoom.new()
	room.name = "LobbyRoom"
	room.net = session
	root.add_child(session)
	root.add_child(room)
	_roots.append(root)
	return room


## A host room with no server: the roster and the campaign rules, no ENet.
func _local_host(save: CampaignSave) -> LobbyRoom:
	var room: LobbyRoom = _mount()
	room.net.role = NetSession.Role.HOST
	room.open_as_host()
	room.set_campaign(save)
	return room


# --- Host side, no network ------------------------------------------------------

func test_a_joining_hero_gets_a_valid_loadout() -> void:
	var save: CampaignSave = _campaign()
	var room: LobbyRoom = _local_host(save)
	room.set_local_class(&"stoker")
	assert_eq(save.loadout(&"stoker"), [&"starter", &"old_ladle"] as Array[StringName], "the host keeps the loadout they had")
	room._admit(2, "Mira")
	assert_true(room._apply_class(2, &"kitchen_witch"))
	assert_eq(save.loadout(&"kitchen_witch"), [&"starter"] as Array[StringName], "a new hero drops in with the starter bag")
	assert_eq(save.equip_problem(&"kitchen_witch", &"old_ladle"), "", "and can take the pool's other copy")
	assert_eq(room.apply_bag_request(2, &"old_ladle", -1), "")
	assert_eq(save.loadout(&"kitchen_witch"), [&"starter", &"old_ladle"] as Array[StringName])
	assert_ne(room.apply_bag_request(2, &"old_ladle", -1), "", "the pool has no third copy")
	assert_eq(save.equipped(&"old_ladle"), 2)
	assert_eq(room.apply_bag_request(2, &"wet_pennies", -1), "")
	assert_ne(room.apply_bag_request(2, &"wet_pennies", -1), "", "nor a second Wet Pennies")


func test_a_hero_with_no_class_cannot_take_bags() -> void:
	var room: LobbyRoom = _local_host(_campaign())
	room._admit(2, "Mira")
	assert_eq(room.apply_bag_request(2, &"wet_pennies", -1), "Pick a class first.")
	assert_eq(room.apply_bag_request(9, &"wet_pennies", -1), "Pick a class first.", "a stranger cannot either")


func test_a_leaving_hero_returns_their_bags_and_a_changed_class_does_too() -> void:
	var save: CampaignSave = _campaign()
	var room: LobbyRoom = _local_host(save)
	room._admit(2, "Mira")
	room._apply_class(2, &"lamplighter")
	room.apply_bag_request(2, &"old_ladle", -1)
	assert_eq(save.free_copies(&"old_ladle"), 0)
	room._apply_class(2, &"bellringer")
	assert_eq(save.free_copies(&"old_ladle"), 1, "changing class frees the old hero's bags")
	assert_false(save.loadouts.has(&"lamplighter"))
	room.apply_bag_request(2, &"old_ladle", -1)
	room._on_peer_left(2)
	assert_eq(save.free_copies(&"old_ladle"), 1, "a hero with no seat who leaves returns their bags")
	assert_null(room.state.find(2))


func test_a_campaign_attached_after_players_are_in_makes_every_loadout_valid() -> void:
	var room: LobbyRoom = _mount()
	room.net.role = NetSession.Role.HOST
	room.open_as_host()
	room.set_local_class(&"stoker")
	room._admit(2, "Mira")
	room._apply_class(2, &"lamplighter")
	var save: CampaignSave = CampaignSave.new()
	room.set_campaign(save)
	assert_eq(save.loadout(&"stoker"), [&"starter"] as Array[StringName])
	assert_eq(save.loadout(&"lamplighter"), [&"starter"] as Array[StringName])
	room.reset()
	assert_null(room.campaign)
	assert_null(room.net.campaign)


func test_the_hosts_bags_are_the_bags_every_peer_fights_with() -> void:
	var save: CampaignSave = _campaign()
	var battle: Battle = NetFightSetup.build([&"stoker", &"lamplighter"] as Array[StringName], 5, save)
	var heroes: Array[Unit] = battle.heroes()
	assert_eq(heroes[0].hero.bag_count(), 2)
	assert_eq(heroes[0].hero.class_data.satchel_dice.id, &"starter")
	assert_eq(heroes[0].hero.class_data.extra_bags[0].id, &"old_ladle")
	assert_eq(heroes[1].hero.class_data.satchel_dice.id, &"starter", "a hero with no loadout carries the starter bag")
	var again: Battle = NetFightSetup.build([&"stoker", &"lamplighter"] as Array[StringName], 5, CampaignSave.from_dict(save.to_dict()))
	assert_eq(BattleStateHash.of(again), BattleStateHash.of(battle), "a synced copy builds the same fight")


# --- Over ENet --------------------------------------------------------------------

func test_a_client_that_joins_gets_the_hosts_campaign_and_a_loadout() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _mount()
	var client: LobbyRoom = _mount()
	host.local_name = "Ada"
	client.local_name = "Bo"
	assert_eq(host.net.host(PORT), OK)
	host.open_as_host()
	host.set_campaign(save)
	host.set_local_class(&"stoker")
	assert_eq(client.net.join("127.0.0.1", PORT), OK)
	assert_true(await _until(func() -> bool: return client.campaign != null and client.state.players.size() == 2, 3.0), "the client gets the roster and the campaign")
	assert_eq(client.campaign.to_dict(), save.to_dict(), "the client holds the host's state")
	assert_true(client.campaign.is_unlocked(3), "the cleared Nights came with it")
	assert_eq(client.campaign.owned(&"old_ladle"), 2)
	assert_not_null(client.net.campaign, "the session builds fights from the synced copy")
	client.set_local_class(&"kitchen_witch")
	assert_true(await _until(func() -> bool:
		return client.campaign.loadout(&"kitchen_witch") == ([&"starter"] as Array[StringName]), 3.0), "dropping in gives a valid loadout")
	assert_eq(save.loadout(&"kitchen_witch"), [&"starter"] as Array[StringName], "the host made it")
	assert_eq(client.request_bag(&"wet_pennies"), "")
	assert_true(await _until(func() -> bool:
		return save.loadout(&"kitchen_witch").size() == 2 and client.campaign.loadout(&"kitchen_witch").size() == 2, 3.0), "the host applies the request and syncs it back")
	assert_eq(client.campaign.to_dict(), save.to_dict())
	client.request_bag(&"old_ladle")
	client.request_bag(&"old_ladle")
	assert_true(await _until(func() -> bool: return client.campaign.loadout(&"kitchen_witch").size() == 3, 3.0))
	await get_tree().create_timer(0.3).timeout
	assert_eq(save.loadout(&"kitchen_witch").size(), 3, "the pool's second Old Ladle is taken by the host's stoker, so the third request fails")
	assert_eq(save.equipped(&"old_ladle"), 2)
	client.request_unbag(0)
	assert_true(await _until(func() -> bool: return save.loadout(&"kitchen_witch").size() == 2, 3.0))
	client.net.leave()
	assert_true(await _until(func() -> bool: return host.state.players.size() == 1, 3.0))
	assert_true(save.loadouts.has(&"kitchen_witch"), "the player who left keeps their loadout for their return")
	assert_eq(save.free_copies(&"wet_pennies"), 0, "and their bags stay held")


func test_a_client_cannot_change_the_campaign_itself() -> void:
	if OS.get_environment("BELL_LOBBY_LOOPBACK") == "0":
		return
	var save: CampaignSave = _campaign()
	var host: LobbyRoom = _mount()
	var client: LobbyRoom = _mount()
	assert_eq(host.net.host(PORT + 1), OK)
	host.open_as_host()
	host.set_campaign(save)
	assert_eq(client.net.join("127.0.0.1", PORT + 1), OK)
	assert_true(await _until(func() -> bool: return client.campaign != null, 3.0))
	var before: Dictionary = save.to_dict()
	client.set_campaign(CampaignSave.new())
	assert_ne(client.campaign.to_dict(), CampaignSave.new().to_dict(), "a client's set_campaign is ignored")
	client.apply_campaign({"format_version": 1, "clears": {"1": 9}})
	assert_eq(save.to_dict(), before, "a client's copy never writes back")
	client.apply_campaign({"nonsense": true})
	assert_eq(client.campaign.to_dict(), before, "a dictionary that is not a campaign leaves the copy as it was")


func _until(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return bool(pred.call())
