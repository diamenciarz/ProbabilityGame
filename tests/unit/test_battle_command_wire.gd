extends GutTest
## BattleCommand wire format, version 1, round-trips every player action.


func test_round_trip_every_action() -> void:
	var samples: Array[BattleCommand] = []
	var roll: BattleCommand = BattleCommand.roll(12, 3, &"class_dice")
	roll.seq = 2
	samples.append(roll)
	var play: BattleCommand = BattleCommand.play(4, 1, &"jab", 9, Vector2i(2, -1), 3)
	play.slot = 2
	play.option = 1
	play.face_uids = PackedInt32Array([7, 8, -1])
	play.seq = 15
	samples.append(play)
	var step: BattleCommand = BattleCommand.step_to(1, 2, Vector2i(-3, 4))
	step.seq = 1
	samples.append(step)
	var tap: BattleCommand = BattleCommand.tap(6, 2, 44, Vector2i(1, 1), Face.Kind.STAR)
	tap.seq = 3
	samples.append(tap)
	var revive: BattleCommand = BattleCommand.revive(8, 1, 5)
	revive.seq = 6
	samples.append(revive)
	var pause: BattleCommand = BattleCommand.pause_by(0)
	pause.tick = 9
	pause.seq = 7
	samples.append(pause)
	var resume: BattleCommand = BattleCommand.pause_by(0, true)
	resume.tick = 10
	resume.seq = 8
	samples.append(resume)
	var move: BattleCommand = BattleCommand.move(2, 1, Vector2i(5, -2), 19)
	move.seq = 4
	samples.append(move)
	var speed: BattleCommand = BattleCommand.set_speed(0, 61, true)
	speed.seq = 5
	samples.append(speed)
	var socket: BattleCommand = BattleCommand.socket_face(5, 2, 3, &"satchel")
	socket.seq = 9
	samples.append(socket)
	var unsocket: BattleCommand = BattleCommand.unsocket(6, 2)
	unsocket.seq = 10
	samples.append(unsocket)
	assert_eq(samples.size(), BattleCommand.Type.size(), "one sample per action")
	var seen: Dictionary = {}
	for cmd: BattleCommand in samples:
		seen[cmd.type] = true
		var back: BattleCommand = BattleCommandWire.unpack(BattleCommandWire.pack(cmd))
		assert_not_null(back, "unpack %s" % cmd.type)
		_eq(cmd, back)
	assert_eq(seen.size(), BattleCommand.Type.size(), "every type covered")


func test_rejects_unknown_version_and_type() -> void:
	var packed: Dictionary = BattleCommandWire.pack(BattleCommand.roll(0, 1, &"satchel"))
	var wrong_version: Dictionary = packed.duplicate()
	wrong_version["v"] = 2
	assert_null(BattleCommandWire.unpack(wrong_version))
	var wrong_type: Dictionary = packed.duplicate()
	wrong_type["type"] = 99
	assert_null(BattleCommandWire.unpack(wrong_type))
	var wrong_star: Dictionary = packed.duplicate()
	wrong_star["star_as"] = 99
	assert_null(BattleCommandWire.unpack(wrong_star))
	assert_null(BattleCommandWire.unpack({}))


func test_missing_fields_use_command_defaults() -> void:
	var back: BattleCommand = BattleCommandWire.unpack({"v": BattleCommandWire.VERSION, "type": int(BattleCommand.Type.STEP)})
	assert_not_null(back)
	var fresh: BattleCommand = BattleCommand.new()
	fresh.type = BattleCommand.Type.STEP
	_eq(fresh, back)


func test_extra_keys_are_ignored() -> void:
	var cmd: BattleCommand = BattleCommand.tap(1, 2, 3, Vector2i.ZERO, Face.Kind.WARD)
	var packed: Dictionary = BattleCommandWire.pack(cmd)
	packed["note"] = "ignore"
	_eq(cmd, BattleCommandWire.unpack(packed))


func _eq(a: BattleCommand, b: BattleCommand) -> void:
	assert_eq(a.type, b.type)
	assert_eq(a.tick, b.tick)
	assert_eq(a.actor_id, b.actor_id)
	assert_eq(a.seq, b.seq)
	assert_eq(a.group, b.group)
	assert_eq(a.card_id, b.card_id)
	assert_eq(a.slot, b.slot)
	assert_eq(a.target_id, b.target_id)
	assert_eq(a.target_hex, b.target_hex)
	assert_eq(a.direction, b.direction)
	assert_eq(a.face_uids, b.face_uids)
	assert_eq(a.face_uid, b.face_uid)
	assert_eq(a.star_as, b.star_as)
	assert_eq(a.option, b.option)
	assert_eq(a.player_id, b.player_id)
	assert_eq(a.speed_percent, b.speed_percent)
	assert_eq(a.immediate, b.immediate)
