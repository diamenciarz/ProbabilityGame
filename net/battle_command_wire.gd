class_name BattleCommandWire
extends RefCounted
## Versioned pack/unpack for every BattleCommand field.
##
## The dictionary holds only ints, strings and arrays of ints, which is what
## an RPC can carry. Version 1 uses the enum ordinals of BattleCommand.Type
## and Face.Kind.

const VERSION: int = 1


static func pack(cmd: BattleCommand) -> Dictionary:
	var faces: Array = []
	for uid: int in cmd.face_uids:
		faces.append(uid)
	return {
		"v": VERSION,
		"type": int(cmd.type),
		"tick": cmd.tick,
		"actor_id": cmd.actor_id,
		"seq": cmd.seq,
		"group": String(cmd.group),
		"card_id": String(cmd.card_id),
		"slot": cmd.slot,
		"target_id": cmd.target_id,
		"hx": cmd.target_hex.x,
		"hy": cmd.target_hex.y,
		"direction": cmd.direction,
		"face_uids": faces,
		"face_uid": cmd.face_uid,
		"star_as": int(cmd.star_as),
		"option": cmd.option,
		"player_id": cmd.player_id,
		"speed_percent": cmd.speed_percent,
		"immediate": 1 if cmd.immediate else 0,
	}


## Null when `v` is not VERSION, or type / star_as is out of range.
## Missing fields use the same defaults as BattleCommand.new().
static func unpack(data: Dictionary) -> BattleCommand:
	if int(data.get("v", -1)) != VERSION:
		return null
	var type_i: int = int(data.get("type", -1))
	if type_i < 0 or type_i >= BattleCommand.Type.size():
		return null
	var star_i: int = int(data.get("star_as", int(Face.Kind.WARD)))
	if star_i < 0 or star_i >= Face.Kind.size():
		return null
	var cmd: BattleCommand = BattleCommand.new()
	cmd.type = type_i as BattleCommand.Type
	cmd.tick = int(data.get("tick", 0))
	cmd.actor_id = int(data.get("actor_id", -1))
	cmd.seq = int(data.get("seq", 0))
	cmd.group = StringName(str(data.get("group", "")))
	cmd.card_id = StringName(str(data.get("card_id", "")))
	cmd.slot = int(data.get("slot", -1))
	cmd.target_id = int(data.get("target_id", -1))
	cmd.target_hex = Vector2i(int(data.get("hx", 0)), int(data.get("hy", 0)))
	cmd.direction = int(data.get("direction", 0))
	cmd.face_uids = _ints(data.get("face_uids", []))
	cmd.face_uid = int(data.get("face_uid", -1))
	cmd.star_as = star_i as Face.Kind
	cmd.option = int(data.get("option", 0))
	cmd.player_id = int(data.get("player_id", -1))
	cmd.speed_percent = int(data.get("speed_percent", 100))
	cmd.immediate = int(data.get("immediate", 0)) != 0
	return cmd


static func _ints(v: Variant) -> PackedInt32Array:
	var packed: PackedInt32Array = PackedInt32Array()
	if v is PackedInt32Array:
		packed = v
		return packed
	if v is Array:
		for item: Variant in (v as Array):
			packed.append(int(item))
	return packed
