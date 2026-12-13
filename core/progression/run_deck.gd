class_name RunDeck
extends RefCounted
## A hero's deck during a night: hand size, keepsakes, the class deck and
## the Satchel. Decks never change; the Satchel dice change only between
## fights. Every change is checked against RulesData; a refused change leaves
## the deck as it was.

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
	return copy


## Replaces the hero's bags with `loadout`, in belt order: the first becomes the
## Satchel, the rest follow it. Refused (and nothing changes) when the loadout
## is empty, longer than 4 or holds a bag that is over the budget.
func apply_loadout(loadout: Array[BagData]) -> bool:
	if loadout.is_empty() or loadout.size() > CampaignSave.LOADOUT_MAX:
		return false
	var groups: Array[DiceGroupData] = []
	for bag: BagData in loadout:
		var g: DiceGroupData = bag.to_group()
		# A pool bag is legal by the generator's caps, not by the face budget.
		if not g.own_cooldown and not BagPrice.legal(rules, g.dice):
			return false
		groups.append(g)
	satchel = groups[0]
	bags = groups.slice(1)
	return true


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
		if not belt[i].own_cooldown and not BagPrice.legal(rules, belt[i].dice):
			errors.append("bag %d is over the %.1f budget" % [i + 1, rules.bag_budget])
	return errors


func is_keepsake(card_id: StringName) -> bool:
	for c: CardData in keepsakes:
		if c.id == card_id:
			return true
	return false


## Swaps the Satchel die at `index` for `die`. Refused when the bag would cost more than its budget.
func swap_satchel_die(index: int, die: DiceData) -> bool:
	if satchel == null or index < 0 or index >= satchel.dice.size() or die == null:
		return false
	var old: DiceData = satchel.dice[index]
	satchel.dice[index] = die
	if not BagPrice.legal(rules, satchel.dice):
		satchel.dice[index] = old
		return false
	return true


## Adds a bag at the end of the belt. The first bag fills an empty Satchel.
## Refused when the bag is empty, too big, or over the budget.
func add_bag(group: DiceGroupData) -> bool:
	if group == null or not BagPrice.legal(rules, group.dice):
		return false
	if satchel == null:
		satchel = group
	else:
		bags.append(group)
	return true
