class_name RunDeck
extends RefCounted
## A hero's deck during a night: hand size, keepsakes, the class deck and
## the Satchel. Changes happen only between fights: a draft adds a card or
## swaps a Satchel die, a Workshop removes or upgrades a card. Every change is
## checked against RulesData; a refused change leaves the deck as it was.

enum Upgrade { LISTED, DAMAGE, COOLDOWN, DURATION, RANGE }

var class_data: ClassData
var rules: RulesData
var keepsakes: Array[CardData] = []
var deck: Array[CardData] = []
var satchel: DiceGroupData
## Bags after the first, in belt order.
var bags: Array[DiceGroupData] = []


## A fresh deck from the class's starter deck (the start of every night).
static func from_class(c: ClassData, p_rules: RulesData) -> RunDeck:
	var d: RunDeck = RunDeck.new()
	d.class_data = c
	d.rules = p_rules
	d.keepsakes = c.keepsakes.duplicate()
	d.deck = c.deck.duplicate()
	if c.satchel_dice != null:
		d.satchel = _copy_group(c.satchel_dice)
	for g: DiceGroupData in c.extra_bags:
		if g != null:
			d.bags.append(_copy_group(g))
	return d


static func _copy_group(g: DiceGroupData) -> DiceGroupData:
	var copy: DiceGroupData = g.duplicate() as DiceGroupData
	copy.dice = g.dice.duplicate()
	copy.attunements = g.attunements.duplicate()
	return copy


## Every bag in belt order, first bag first.
func bag_list() -> Array[DiceGroupData]:
	var out: Array[DiceGroupData] = []
	if satchel != null:
		out.append(satchel)
	out.append_array(bags)
	return out


## A ClassData carrying this deck, for the next Battle.
func to_class() -> ClassData:
	var c: ClassData = class_data.duplicate() as ClassData
	c.keepsakes = keepsakes.duplicate()
	c.deck = deck.duplicate()
	c.satchel_dice = satchel
	c.extra_bags = bags.duplicate()
	return c


## Every rule the deck breaks; empty when valid.
func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	var size: int = class_data.hand_size
	if size < rules.hand_size_min or size > rules.hand_size_max:
		errors.append("hand size %d, allowed %d to %d" % [size, rules.hand_size_min, rules.hand_size_max])
	if keepsakes.size() > rules.max_keepsakes:
		errors.append("%d keepsakes, max %d" % [keepsakes.size(), rules.max_keepsakes])
	if keepsakes.size() >= size:
		errors.append("keepsakes fill every hand slot")
	if deck.size() < rules.deck_min or deck.size() > rules.deck_max:
		errors.append("deck has %d cards, allowed %d to %d" % [deck.size(), rules.deck_min, rules.deck_max])
	for c: CardData in deck:
		if is_keepsake(c.id):
			errors.append("keepsake %s is in the deck" % c.id)
	var belt: Array[DiceGroupData] = bag_list()
	for i: int in belt.size():
		if not BagPrice.legal(rules, belt[i].dice, belt[i].attunements):
			errors.append("bag %d is over the %.1f budget" % [i + 1, rules.bag_budget])
	return errors


func is_keepsake(card_id: StringName) -> bool:
	for c: CardData in keepsakes:
		if c.id == card_id:
			return true
	return false


## Draft: adds a card to the deck.
func add_card(card: CardData) -> bool:
	if card == null or is_keepsake(card.id) or deck.size() >= rules.deck_max:
		return false
	deck.append(card)
	return true


## Workshop: removes one copy of a card. Keepsakes cannot be removed.
func remove_card(card_id: StringName) -> bool:
	if deck.size() <= rules.deck_min:
		return false
	for i: int in deck.size():
		if deck[i].id == card_id:
			deck.remove_at(i)
			return true
	return false


## Workshop: upgrades one copy of a card (deck or keepsake). LISTED uses the
## card's own upgrade; the others are the generic upgrades.
func upgrade_card(card_id: StringName, kind: Upgrade) -> bool:
	for list: Array[CardData] in [keepsakes, deck]:
		for i: int in list.size():
			if list[i].id == card_id:
				var up: CardData = upgraded(list[i], kind)
				if up == null:
					return false
				list[i] = up
				return true
	return false


## An upgraded copy of `card`, or null if that upgrade does not apply.
func upgraded(card: CardData, kind: Upgrade) -> CardData:
	if kind == Upgrade.LISTED:
		return card.upgrade
	var c: CardData = card.duplicate(true) as CardData
	c.upgrade = null
	match kind:
		Upgrade.DAMAGE:
			var found: bool = false
			for e: EffectData in c.effects:
				if e.kind == EffectData.Kind.DAMAGE:
					e.amount += rules.upgrade_damage
					found = true
					break
			if not found:
				return null
		Upgrade.COOLDOWN:
			if c.cooldown_seconds - rules.upgrade_cooldown_seconds < rules.upgrade_cooldown_seconds:
				return null
			c.cooldown_seconds -= rules.upgrade_cooldown_seconds
		Upgrade.DURATION:
			if c.rite_status != null:
				c.duration_bells += rules.upgrade_bells
			elif c.summon != null and c.summon.duration_bells > 0:
				c.summon.duration_bells += rules.upgrade_bells
			else:
				return null
		Upgrade.RANGE:
			if c.target == CardData.Target.SELF or c.target == CardData.Target.ADJACENT:
				return null
			c.range_hexes += rules.upgrade_range
	return c


## Draft: swaps the Satchel die at `index` for `die`. Refused when the bag would cost more than its budget.
func swap_satchel_die(index: int, die: DiceData, attunement: StringName = &"") -> bool:
	if satchel == null or index < 0 or index >= satchel.dice.size() or die == null:
		return false
	var old: DiceData = satchel.dice[index]
	var old_att: StringName = satchel.attunements[index] if index < satchel.attunements.size() else &""
	satchel.dice[index] = die
	while satchel.attunements.size() < satchel.dice.size():
		satchel.attunements.append(&"")
	satchel.attunements[index] = attunement
	if not BagPrice.legal(rules, satchel.dice, satchel.attunements):
		satchel.dice[index] = old
		satchel.attunements[index] = old_att
		return false
	return true


## Adds a bag at the end of the belt. The first bag fills an empty Satchel.
## Refused when the bag is empty, too big, or over the budget.
func add_bag(group: DiceGroupData) -> bool:
	if group == null or not BagPrice.legal(rules, group.dice, group.attunements):
		return false
	if satchel == null:
		satchel = group
	else:
		bags.append(group)
	return true


## Draft offer: `count` different cards from `pool`, never a keepsake.
## Deterministic for a given RNG state.
func draft_offer(pool: Array[CardData], rng: SimRng, count: int = -1) -> Array[CardData]:
	var want: int = rules.draft_card_choices if count < 0 else count
	var candidates: Array[CardData] = []
	for c: CardData in pool:
		if not is_keepsake(c.id) and not candidates.has(c):
			candidates.append(c)
	var offer: Array[CardData] = []
	for i: int in want:
		if candidates.is_empty():
			break
		offer.append(candidates.pop_at(rng.pick_index(candidates.size())))
	return offer


## Whether a Workshop opens after fight `fight_number` (1-based) of a night,
## or after wave `fight_number` in endless mode.
func workshop_after(fight_number: int, endless: bool = false) -> bool:
	if endless:
		return rules.workshop_every_waves > 0 and fight_number % rules.workshop_every_waves == 0
	return rules.workshop_after_fights.has(fight_number)
