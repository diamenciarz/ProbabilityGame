class_name CardHand
extends RefCounted
## Runtime state of one card group's cards: core cards, drawn cards, pile, discard.

var data: CardGroupData
var drawn: Array[CardData] = []
var pile: Array[CardData] = []
var discard: Array[CardData] = []
var draws: int = 0


func _init(p_data: CardGroupData, rng: SimRng) -> void:
	data = p_data
	if data != null:
		pile = data.draw_pile.duplicate()
		shuffle(pile, rng)


## Seeded Fisher-Yates shuffle.
static func shuffle(cards: Array[CardData], rng: SimRng) -> void:
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = rng.range_int(0, i)
		var tmp: CardData = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp


## Cards that can be played now.
func playable() -> Array[CardData]:
	var out: Array[CardData] = []
	if data != null:
		out.append_array(data.core)
	out.append_array(drawn)
	return out


func find(card_id: StringName) -> CardData:
	for c: CardData in playable():
		if c.id == card_id:
			return c
	return null


func is_drawn(card: CardData) -> bool:
	return drawn.has(card)


## Fills empty draw slots. Returns the cards drawn.
func refill(rng: SimRng) -> Array[CardData]:
	var got: Array[CardData] = []
	if data == null:
		return got
	while drawn.size() < data.hand_slots:
		if pile.is_empty():
			if discard.is_empty():
				break
			pile = discard
			discard = []
			shuffle(pile, rng)
		var c: CardData = pile.pop_back()
		drawn.append(c)
		got.append(c)
		draws += 1
	return got


## Moves a drawn card to the discard after it is played.
func remove_drawn(card: CardData) -> void:
	var i: int = drawn.find(card)
	if i >= 0:
		drawn.remove_at(i)
		discard.append(card)
