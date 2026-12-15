class_name FightAutoplay
extends RefCounted
## Lets the sim's BotPolicy play through the fight screen's own input layer
## (--autoplay and the full-fight test): each bot command is turned into
## the clicks and key presses a player would make, so the screen's input
## code is what reaches the core.

var screen: FightScreen
var bot: BotPolicy
## Commands the bot asked for and the input layer could not express.
var unsent: int = 0


func _init(p_screen: FightScreen, p_bot: BotPolicy) -> void:
	screen = p_screen
	bot = p_bot


## Asks the bot for this tick's commands and enters each one as input.
func act() -> void:
	var b: Battle = screen.session.battle
	var used_slots: Array[int] = []
	for c: BattleCommand in bot.decide(b):
		if c.actor_id != screen.session.hero_id:
			unsent += 1
			continue
		_enter(c, used_slots)


func _enter(c: BattleCommand, used_slots: Array[int]) -> void:
	var b: Battle = screen.session.battle
	var u: Unit = screen.session.hero()
	match c.type:
		BattleCommand.Type.PLAY_CARD:
			var slot: int = -1
			for i: int in u.hero.hand.slots.size():
				var card: CardData = u.hero.hand.slots[i]
				if card != null and card.id == c.card_id and u.hero.hand.clocks[i].is_ready() and not used_slots.has(i):
					slot = i
					break
			if slot < 0:
				unsent += 1
				return
			used_slots.append(slot)
			screen.press_slot(slot)
			if screen.mode == FightScreen.Mode.CARD:
				screen.click_hex(_pick_hex(b, u, c))
		BattleCommand.Type.STEP, BattleCommand.Type.MOVE:
			screen.press_move()
			if screen.mode == FightScreen.Mode.MOVE:
				screen.click_hex(c.target_hex)
		BattleCommand.Type.TAP_FACE:
			var f: Face = u.hero.find_face(c.face_uid)
			if f == null:
				unsent += 1
				return
			var as_motion: bool = f.has(Face.MOTION)
			screen.press_face(c.face_uid, c.group == &"move")
			if as_motion and screen.mode == FightScreen.Mode.MOVE:
				screen.click_hex(c.target_hex)
		_:
			unsent += 1
	if screen.mode != FightScreen.Mode.IDLE:
		screen.cancel()


## The hex a player would click to aim `c`: the target unit's hex, the
## target hex, or the neighbour in the chosen direction.
static func _pick_hex(b: Battle, u: Unit, c: BattleCommand) -> Vector2i:
	var card: CardData = null
	for s: CardData in u.hero.hand.slots:
		if s != null and s.id == c.card_id:
			card = s
			break
	# A hex card names the object it works through as its target unit
	# (Carry the Flame's lamp); the player clicks the hex, not the object.
	if card != null and card.target in [CardData.Target.EMPTY_HEX, CardData.Target.HEX, CardData.Target.TRIANGLE, CardData.Target.SUMMON_LINE]:
		return c.target_hex
	if card != null and (card.target == CardData.Target.LINE or _rolls_wheels(card)):
		return u.hex + HexCoord.DIRECTIONS[posmod(c.direction, 6)]
	if c.target_id >= 0:
		var t: Unit = b.unit(c.target_id)
		if t != null:
			return t.hex
	return c.target_hex


## A card aimed by direction although it targets the player (Turn the Wheels).
static func _rolls_wheels(card: CardData) -> bool:
	for e: EffectData in card.effects:
		if e.kind == EffectData.Kind.ROLL_WHEELS and e.radius > 0:
			return true
	return false
