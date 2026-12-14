extends GutTest
## Rule G model readings added for the Lamplighter and Lockkeeper decks
## (tools/balance/rule_g_model.gd): lamp lines and areas round a target count as
## an area, a charge socket is the spark that lands the card's hit, a head start
## for a shot counts like range, and sockets are judged at the counts dice roll.

const RuleG: GDScript = preload("res://tools/balance/rule_g_model.gd")

var m: RefCounted


func before_each() -> void:
	m = RuleG.new()


func _card(target: CardData.Target, damage: int) -> CardData:
	var c: CardData = CardData.new()
	c.id = &"test_card"
	c.target = target
	c.cooldown_seconds = 5.0
	var e: EffectData = EffectData.new()
	e.kind = EffectData.Kind.DAMAGE
	e.amount = damage
	c.effects = [e]
	return c


func _socket(kind: SocketData.Kind) -> SocketData:
	var s: SocketData = SocketData.new()
	s.kind = kind
	return s


func test_lamp_lines_and_areas_round_a_target_count_as_areas() -> void:
	var area: float = float(m.get("model")["area_units_hit"])
	assert_eq(float(m.call("card_context", _card(CardData.Target.SUMMON_LINE, 1), null)["units_hit"]), area, "lamp line")
	var glare: CardData = _card(CardData.Target.UNIT, 1)
	glare.area_around_target = 2
	assert_eq(float(m.call("card_context", glare, null)["units_hit"]), area, "area round the target")
	assert_eq(float(m.call("card_context", _card(CardData.Target.UNIT, 1), null)["units_hit"]), 1.0, "one unit")


func test_a_charge_socket_carries_the_cards_hit() -> void:
	var card: CardData = _card(CardData.Target.SUMMON_LINE, 5)
	var s: SocketData = _socket(SocketData.Kind.FORCE)
	s.open = true
	s.charge = true
	card.sockets = [s]
	var specs: Array = m.call("socket_specs", card)["specs"]
	assert_eq(float((specs[0]["flat"] as Dictionary).get("damage", 0.0)), 5.0, "the 5-damage blast lands only with the spark")
	s.charge = false
	specs = m.call("socket_specs", card)["specs"]
	assert_eq(float((specs[0]["flat"] as Dictionary).get("damage", 0.0)), 0.0, "an ordinary open socket adds nothing flat")


func test_a_shot_head_start_counts_like_range() -> void:
	var card: CardData = _card(CardData.Target.LINE, 2)
	card.projectile_range = 6
	var s: SocketData = _socket(SocketData.Kind.MOTION)
	s.bonus_muzzle = 1
	card.sockets = [s]
	var specs: Array = m.call("socket_specs", card)["specs"]
	assert_eq(int((specs[0]["per_count"] as Dictionary).get("range_hex", 0)), 1)


func test_sockets_are_judged_at_the_counts_dice_roll() -> void:
	assert_true(bool(m.get("model").get("face_counts_from_dice", false)), "rates turn it on")
	var spring: Dictionary = RuleG.new_spec("spring", "[S]")
	assert_eq(m.call("face_counts", spring), [1] as Array[int], "no die rolls Spring x2")
	var force: Dictionary = RuleG.new_spec("force", "[F]")
	assert_true((m.call("face_counts", force) as Array).has(2), "Force x2 faces exist")
