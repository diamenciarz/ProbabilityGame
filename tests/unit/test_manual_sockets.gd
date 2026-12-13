extends GutTest
## Manual sockets (core rules 5.5): with a card selected, a dice key puts a
## face into the card's open sockets. The core keeps the socketed faces; the
## card spends them when it fires, and Esc returns them untouched.

const BF: GDScript = preload("res://tests/helpers/battle_fixture.gd")
const PORT_BASE: int = 35320

var _port: int = PORT_BASE
var _sessions: Array[NetSession] = []


func after_each() -> void:
	for s: NetSession in _sessions:
		if is_instance_valid(s):
			s.leave()
	_sessions.clear()


func _socket(kind: SocketData.Kind, required: bool = false) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = kind
	s.required = required
	s.damage_per_force = 1 if kind == SocketData.Kind.FORCE else 0
	return s


## One Strike with `sockets`, a class group of two Force-2 dice and one bag
## of a Motion die and a Ward die. Dice are rolled by hand.
func _fight(sockets: Array[SocketData]) -> Array:
	var card: CardData = BF.strike(&"strike", 3, 2.0, 3)
	card.sockets = sockets
	var hand: Array[CardData] = [card]
	var empty: Array[CardData] = []
	var c: ClassData = BF.hero_class(hand, empty, 1, _group(2))
	c.satchel_dice = _bag_group()
	var classes: Array[ClassData] = [c]
	var b: Battle = BF.make(classes, 5)
	_add_monster(b)
	return [b, b.heroes()[0], b.monsters()[0]]


func _bag_group() -> DiceGroupData:
	var m: Array[String] = ["motion_1"]
	var w: Array[String] = ["ward_1"]
	var dice: Array[DiceData] = [BF.die(m), BF.die(w)]
	return BF.dice_group(dice, 4.0)


func _add_monster(b: Battle) -> void:
	var offsets: Array[Vector2i] = [Vector2i(-1, 0)]
	b.spawn_monster(BF.enemy(30, BF.intent(offsets, 0)), Vector2i(2, 0))


func _group(dice_count: int) -> DiceGroupData:
	var dice: Array[DiceData] = []
	# Identical dice would weld into one face, so the second die differs.
	for i: int in dice_count:
		var faces: Array[String] = ["force_2"]
		if i > 0:
			faces = ["force_2+hook_1"]
		dice.append(BF.die(faces))
	return BF.dice_group(dice, 5.0)


func _bag(u: Unit) -> StringName:
	return u.hero.bag_ids()[0]


func _roll_all(b: Battle, u: Unit) -> void:
	BF.act(b, BattleCommand.roll(b.tick, u.id, ClassData.CLASS_DICE_GROUP))
	BF.act(b, BattleCommand.roll(b.tick, u.id, _bag(u)))


func _key(b: Battle, u: Unit, group: StringName, slot: int = 0) -> String:
	var cmd: BattleCommand = BattleCommand.socket_face(b.tick, u.id, slot, group)
	var why: String = b.check_command(cmd)
	if why.is_empty():
		BF.act(b, cmd)
	return why


func test_key_fills_the_next_open_socket_that_reads_the_face() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.MOTION), _socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	assert_eq(u.hero.tray.size(), 4)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "", "a Force face fits the second socket")
	assert_null(u.hero.socketed[0], "the Motion socket reads no Force")
	assert_true(u.hero.socketed[1].has(Face.FORCE))
	assert_eq(u.hero.socket_slot, 0)
	assert_eq(u.hero.tray.size(), 3, "the face left the Tray")
	var ev: BattleEvent = BF.last_of(b, BattleEvent.Type.FACE_SOCKETED)
	assert_eq(ev.amount, u.hero.socketed[1].uid)
	assert_eq(ev.target, 1, "socket index")


func test_second_key_takes_the_next_socket_and_a_full_card_refuses() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE), _socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	assert_eq(u.hero.socketed_count(), 2)
	var before: String = BattleStateHash.of(b)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "sockets full")
	assert_eq(BattleStateHash.of(b), before, "a refused key costs nothing")


func test_incompatible_face_is_refused_and_costs_nothing() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	var before: String = BattleStateHash.of(b)
	var bag: StringName = _bag(u)
	assert_eq(_key(b, u, bag), "no socket fits", "Motion and Ward faces read no Force socket")
	var cmd: BattleCommand = BattleCommand.socket_face(b.tick, u.id, 0, bag)
	b.submit(cmd)
	b.step()
	assert_eq(BF.last_of(b, BattleEvent.Type.COMMAND_REJECTED).detail, "no socket fits", "the host refuses it too")
	assert_eq(u.hero.socketed_count(), 0)
	assert_eq(u.hero.tray.size(), 4)
	assert_eq(u.hero.group(bag).remaining, 0, "no cooldown started")
	assert_true(u.hero.group(bag).holding)
	assert_ne(BattleStateHash.of(b), "", "hash still works")
	assert_ne(before, "")


func test_a_group_with_no_face_ignores_the_key() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "group cooling", "nothing rolled yet")
	_roll_all(b, u)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	assert_eq(u.hero.socketed_count(), 1)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "sockets full")
	assert_eq(_key(b, u, &"not_a_group"), "not a dice group")
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP, 4), "no such card")


func test_a_cooling_card_refuses_faces() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	var m: Unit = f[2]
	_roll_all(b, u)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	BF.act(b, BattleCommand.play(b.tick, u.id, &"strike", m.id))
	assert_false(u.hero.hand.clocks[0].is_ready(), "the slot is locked for its cooldown")
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "no such card", "nothing to socket into while the slot is locked")
	assert_eq(u.hero.socketed_count(), 0)


func test_firing_spends_only_the_socketed_faces_and_starts_the_group_cooldown() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE), _socket(SocketData.Kind.MOTION), _socket(SocketData.Kind.WARD)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	var m: Unit = f[2]
	_roll_all(b, u)
	var bag: StringName = _bag(u)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	var held: Face = u.hero.socketed[0]
	assert_true(u.hero.group(bag).holding, "the bag has not been touched")
	BF.act(b, BattleCommand.play(b.tick, u.id, &"strike", m.id))
	assert_eq(m.hp, 30 - 3 - 2, "the socketed Force-2 face counted")
	assert_eq(u.hero.socketed_count(), 0)
	assert_eq(u.hero.socket_slot, -1)
	assert_eq(BF.events_of(b, BattleEvent.Type.FACE_SPENT).size(), 1, "nothing else was auto-filled")
	assert_eq(u.hero.tray.size(), 3, "the Motion, Ward and second Force face stay")
	assert_false(u.hero.tray.has(held))
	# The bag's reload starts on the tick its last face is spent.
	assert_eq(_key(b, u, bag, 0), "no such card", "the slot is locked now")


func test_last_bag_face_spent_by_a_play_starts_the_bag_reload() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.MOTION), _socket(SocketData.Kind.WARD)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	var m: Unit = f[2]
	_roll_all(b, u)
	var bag: StringName = _bag(u)
	assert_eq(_key(b, u, bag), "")
	assert_eq(_key(b, u, bag), "")
	assert_eq(u.hero.group(bag).remaining, 0, "still holding while the faces sit in the sockets")
	BF.act(b, BattleCommand.play(b.tick, u.id, &"strike", m.id))
	assert_gt(u.hero.group(bag).remaining, 0, "reloading once the card fired")
	assert_false(u.hero.group(bag).holding)


func test_a_reloading_bag_ignores_the_key() -> void:
	var a: CardData = BF.strike(&"a", 3, 2.0, 3)
	a.sockets = [_socket(SocketData.Kind.MOTION), _socket(SocketData.Kind.WARD)]
	var other: CardData = BF.strike(&"b", 3, 2.0, 3)
	other.sockets = [_socket(SocketData.Kind.MOTION)]
	var hand: Array[CardData] = [a, other]
	var empty: Array[CardData] = []
	var hc: ClassData = BF.hero_class(hand, empty, 2, _group(1))
	hc.satchel_dice = _bag_group()
	var classes: Array[ClassData] = [hc]
	var b: Battle = BF.make(classes, 5)
	_add_monster(b)
	var u: Unit = b.heroes()[0]
	var m: Unit = b.monsters()[0]
	_roll_all(b, u)
	var bag: StringName = _bag(u)
	assert_eq(_key(b, u, bag, 0), "")
	assert_eq(_key(b, u, bag, 0), "")
	BF.act(b, BattleCommand.play(b.tick, u.id, &"a", m.id))
	assert_gt(u.hero.group(bag).remaining, 0, "the bag is reloading")
	var before: String = BattleStateHash.of(b)
	assert_eq(_key(b, u, bag, 1), "group cooling")
	assert_eq(BattleStateHash.of(b), before)


func test_cancel_returns_the_faces_untouched() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.MOTION), _socket(SocketData.Kind.WARD)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	var bag: StringName = _bag(u)
	var uids: Array[int] = []
	var expiry: Dictionary[int, int] = {}
	for face: Face in u.hero.tray:
		uids.append(face.uid)
		expiry[face.uid] = face.expires_tick
	assert_eq(_key(b, u, bag), "")
	assert_eq(_key(b, u, bag), "")
	assert_eq(u.hero.tray.size(), 2)
	var cmd: BattleCommand = BattleCommand.unsocket(b.tick, u.id)
	assert_eq(b.check_command(cmd), "")
	BF.act(b, cmd)
	assert_eq(u.hero.socketed_count(), 0)
	assert_eq(u.hero.socket_slot, -1)
	var back: Array[int] = []
	for face: Face in u.hero.tray:
		back.append(face.uid)
		assert_eq(face.expires_tick, expiry[face.uid], "same expiry")
	assert_eq(back, uids, "same faces, same order")
	assert_true(u.hero.group(bag).holding)
	assert_eq(u.hero.group(bag).remaining, 0)
	assert_eq(BF.events_of(b, BattleEvent.Type.FACE_SPENT).size(), 0)
	assert_eq(b.check_command(BattleCommand.unsocket(b.tick, u.id)), "nothing socketed")


func test_a_socketed_face_still_drains_and_leaves_the_socket() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP), "")
	BF.advance_to(b, b.tick + b.face_life_ticks + 2)
	assert_eq(u.hero.socketed_count(), 0, "it expired in the socket")
	assert_gt(BF.events_of(b, BattleEvent.Type.FACE_EXPIRED).size(), 0)


func test_selecting_another_card_sends_the_faces_back() -> void:
	var a: CardData = BF.strike(&"a", 3, 2.0, 3)
	a.sockets = [_socket(SocketData.Kind.FORCE)]
	var other: CardData = BF.strike(&"b", 3, 2.0, 3)
	other.sockets = [_socket(SocketData.Kind.FORCE)]
	var hand: Array[CardData] = [a, other]
	var empty: Array[CardData] = []
	var c: ClassData = BF.hero_class(hand, empty, 2, _group(1))
	var classes: Array[ClassData] = [c]
	var b: Battle = BF.make(classes, 5)
	_add_monster(b)
	var u: Unit = b.heroes()[0]
	BF.act(b, BattleCommand.roll(b.tick, u.id, ClassData.CLASS_DICE_GROUP))
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP, 0), "")
	assert_eq(u.hero.socket_slot, 0)
	assert_eq(_key(b, u, ClassData.CLASS_DICE_GROUP, 1), "", "the face moves to the other card")
	assert_eq(u.hero.socket_slot, 1)
	assert_eq(u.hero.tray.size(), 0)
	assert_eq(u.hero.socketed_count(), 1)


func test_socketed_faces_are_part_of_the_state_hash() -> void:
	var f: Array = _fight([_socket(SocketData.Kind.FORCE)])
	var b: Battle = f[0]
	var u: Unit = f[1]
	_roll_all(b, u)
	var before: String = BattleStateHash.of(b)
	_key(b, u, ClassData.CLASS_DICE_GROUP)
	assert_ne(BattleStateHash.of(b), before)


func test_command_wire_carries_the_socket_commands() -> void:
	var cmd: BattleCommand = BattleCommand.socket_face(7, 2, 3, &"satchel")
	var back: BattleCommand = BattleCommandWire.unpack(BattleCommandWire.pack(cmd))
	assert_not_null(back)
	assert_eq(back.type, BattleCommand.Type.SOCKET_FACE)
	assert_eq(back.slot, 3)
	assert_eq(back.group, &"satchel")
	var un: BattleCommand = BattleCommandWire.unpack(BattleCommandWire.pack(BattleCommand.unsocket(7, 2)))
	assert_eq(un.type, BattleCommand.Type.UNSOCKET)


func test_client_and_host_socket_the_same_way_over_enet() -> void:
	var port: int = _take_port()
	var host_f: Array = _fight([_socket(SocketData.Kind.FORCE), _socket(SocketData.Kind.MOTION)])
	var client_f: Array = _fight([_socket(SocketData.Kind.FORCE), _socket(SocketData.Kind.MOTION)])
	var hb: Battle = host_f[0]
	var cb: Battle = client_f[0]
	var host: NetSession = _mount()
	var client: NetSession = _mount()
	host.set_battle(hb)
	client.set_battle(cb)
	assert_eq(host.host(port), OK)
	assert_eq(client.join("127.0.0.1", port), OK)
	assert_true(await _until_seconds(func() -> bool: return client.joined and host.clients_connected >= 1, 3.0), "connected")
	var hero_id: int = hb.heroes()[0].id
	var bag: StringName = _bag(hb.heroes()[0])
	host.submit(BattleCommand.roll(0, hero_id, ClassData.CLASS_DICE_GROUP))
	host.submit(BattleCommand.roll(0, hero_id, bag))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 2, 3.0))
	host.pump_tick()
	# The client presses Space (class dice) and Q (the bag): both land in sockets.
	client.submit(BattleCommand.socket_face(0, hero_id, 0, ClassData.CLASS_DICE_GROUP))
	client.submit(BattleCommand.socket_face(0, hero_id, 0, bag))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 2, 3.0))
	host.pump_tick()
	assert_true(await _until_seconds(func() -> bool: return client.ticks_stepped >= 2, 3.0), "client replayed both ticks")
	for b: Battle in [hb, cb]:
		var h: HeroState = b.heroes()[0].hero
		assert_eq(h.socket_slot, 0)
		assert_true(h.socketed[0].has(Face.FORCE))
		assert_true(h.socketed[1].has(Face.MOTION))
		assert_eq(h.tray.size(), 2)
	assert_eq(BattleStateHash.of(cb), BattleStateHash.of(hb))
	# Esc from the client puts them back on both peers.
	client.submit(BattleCommand.unsocket(0, hero_id))
	assert_true(await _until_seconds(func() -> bool: return host.queued_count() >= 1, 3.0))
	host.pump_tick()
	assert_true(await _until_seconds(func() -> bool: return client.ticks_stepped >= 3, 3.0))
	for b: Battle in [hb, cb]:
		assert_eq(b.heroes()[0].hero.socketed_count(), 0)
		assert_eq(b.heroes()[0].hero.tray.size(), 4)
	assert_eq(BattleStateHash.of(cb), BattleStateHash.of(hb))
	assert_eq(client.desync_count, 0)


func _mount() -> NetSession:
	var root: Node = Node.new()
	root.name = "NetRoot"
	add_child_autofree(root)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.root_path = root.get_path()
	var session: NetSession = NetSession.new()
	session.name = "NetSession"
	root.add_child(session)
	_sessions.append(session)
	return session


func _take_port() -> int:
	_port += 1
	return _port


func _until_seconds(pred: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(pred.call()):
			return true
		await get_tree().process_frame
	return false
