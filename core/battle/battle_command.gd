class_name BattleCommand
extends RefCounted
## A player intent sent into a Battle. `tick` is when it should resolve;
## commands stamped in the past resolve on the current tick.

enum Type { PLAY_CARD, STEP, TAP_FACE, REVIVE, PAUSE, RESUME, MOVE }

var type: Type = Type.STEP
var tick: int = 0
## Hero unit id issuing the command.
var actor_id: int = -1
## Submission order, set by Battle.
var seq: int = 0
## TAP_FACE: "move" points a Spring face's Wind at the Move.
var group: StringName = &""
## PLAY_CARD: card id (the first unlocked slot holding it), and/or a slot index.
var card_id: StringName = &""
var slot: int = -1
var target_id: int = -1
var target_hex: Vector2i = Vector2i.ZERO
## LINE cards: direction 0..5.
var direction: int = 0
## PLAY_CARD: explicit face per socket, then one for the rare slot (-1 = leave
## empty). Empty array = auto-fill.
var face_uids: PackedInt32Array = PackedInt32Array()
## TAP_FACE: the face whose basic use to take (dice rules 1.1).
## MOVE: the face paying the Move's cost (-1 = pick one, else the fallback).
var face_uid: int = -1
## PLAY_CARD: index into the card's options.
var option: int = 0
## PAUSE and RESUME: player id of the sender (checked against the host).
var player_id: int = -1


static func play(t: int, actor: int, card: StringName, target: int = -1, hex: Vector2i = Vector2i.ZERO, dir: int = 0) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.PLAY_CARD
	c.tick = t
	c.actor_id = actor
	c.card_id = card
	c.target_id = target
	c.target_hex = hex
	c.direction = dir
	return c


static func step_to(t: int, actor: int, hex: Vector2i) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.STEP
	c.tick = t
	c.actor_id = actor
	c.target_hex = hex
	return c


## The class Move: `hex` is where the hero ends up (Butter Glide: any hex of
## the line, which runs from the hero through `hex`).
static func move(t: int, actor: int, hex: Vector2i, cost_face: int = -1) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.MOVE
	c.tick = t
	c.actor_id = actor
	c.target_hex = hex
	c.face_uid = cost_face
	return c


## A face's basic use. `hex` is where a Motion face's Step goes; `wind_move`
## points a Spring face at the Move.
static func tap(t: int, actor: int, uid: int, hex: Vector2i = Vector2i.ZERO, wind_move: bool = false) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.TAP_FACE
	c.tick = t
	c.actor_id = actor
	c.face_uid = uid
	c.target_hex = hex
	c.group = &"move" if wind_move else &""
	return c


static func revive(t: int, actor: int, target: int) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.REVIVE
	c.tick = t
	c.actor_id = actor
	c.target_id = target
	return c


static func pause_by(player: int, resume_instead: bool = false) -> BattleCommand:
	var c: BattleCommand = BattleCommand.new()
	c.type = Type.RESUME if resume_instead else Type.PAUSE
	c.player_id = player
	return c
