class_name CardHand
extends RefCounted
## A hero's single hand of card slots, the class deck and its discard.
##
## Playing a card empties its slot and locks it for that card's cooldown.
## When the slot unlocks it draws the top card of the deck (a keepsake slot
## gets its keepsake back). An empty deck reshuffles the discard.

## Card in each slot, null while locked or when nothing could be drawn.
var slots: Array[CardData] = []
## Per-slot cooldown clock.
var clocks: Array[GroupState] = []
## Keepsake owning each slot, or null for a draw slot.
var keepsake_of: Array[CardData] = []
var pile: Array[CardData] = []
var discard: Array[CardData] = []
var draws: int = 0


func _init(c: ClassData, rng: SimRng) -> void:
	pile = c.deck.duplicate()
	shuffle(pile, rng)
	var size: int = maxi(c.hand_size, c.keepsakes.size())
	for i: int in size:
		slots.append(null)
		clocks.append(GroupState.new(StringName("slot%d" % i)))
		keepsake_of.append(c.keepsakes[i] if i < c.keepsakes.size() else null)


## Seeded Fisher-Yates shuffle.
static func shuffle(cards: Array[CardData], rng: SimRng) -> void:
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = rng.range_int(0, i)
		var tmp: CardData = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp


## Fills slot `i` if it is empty and unlocked. Returns the card, or null.
func fill(i: int, rng: SimRng) -> CardData:
	if slots[i] != null or not clocks[i].is_ready():
		return null
	if keepsake_of[i] != null:
		slots[i] = keepsake_of[i]
		return slots[i]
	if pile.is_empty():
		if discard.is_empty():
			return null
		pile = discard
		discard = []
		shuffle(pile, rng)
	slots[i] = pile.pop_back()
	draws += 1
	return slots[i]


## First unlocked slot holding `card_id`, or -1.
func find_slot(card_id: StringName) -> int:
	for i: int in slots.size():
		if slots[i] != null and slots[i].id == card_id and clocks[i].is_ready():
			return i
	return -1


## Empties slot `i` after its card is played. Drawn cards go to the discard.
func take(i: int) -> CardData:
	var c: CardData = slots[i]
	slots[i] = null
	if c != null and keepsake_of[i] == null:
		discard.append(c)
	return c


## Cards that can be played now.
func playable() -> Array[CardData]:
	var out: Array[CardData] = []
	for i: int in slots.size():
		if slots[i] != null and clocks[i].is_ready():
			out.append(slots[i])
	return out


func locked_count() -> int:
	var n: int = 0
	for g: GroupState in clocks:
		if not g.is_ready():
			n += 1
	return n
