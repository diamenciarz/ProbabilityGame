class_name StatusInstance
extends RefCounted
## A status on one unit.

var data: StatusData
var stacks: int = 1
## Bells left; 0 = no timer.
var bells_left: int = 0
## Increases with every application, to find the most recent status.
var order: int = 0
## Unit that last applied it and the card it came from, for damage credit.
var source_id: int = -1
var source_card: StringName = &""
## Binding Contract: the other bound unit (-1 = none).
var partner_id: int = -1
## Binding Contract: damage added to every hit shared to the partner.
var share_bonus: int = 0
## Policy: Bell index of the last payout (-1000 = never).
var paid_bell: int = -1000
## A Rite's extra strength from its play (Gas Curfew's [F]: +1 per Force).
var power: int = 0
## Who added each stack, oldest first (unit id and card), so per-stack
## damage and vents credit every card that added stacks.
var stack_credits: Array[int] = []
var stack_cards: Array[StringName] = []


## Records `count` new stacks from `credit` and `card`, then matches the
## records to `stacks`.
func add_stacks(credit: int, card: StringName, count: int) -> void:
	for i: int in count:
		stack_credits.append(credit)
		stack_cards.append(card)
	sync_stacks()


## Drops the oldest records when stacks fell (decay, cap), or credits the
## latest source for stacks that grew on their own.
func sync_stacks() -> void:
	var n: int = maxi(stacks, 0)
	while stack_credits.size() > n:
		stack_credits.pop_front()
		stack_cards.pop_front()
	while stack_credits.size() < n:
		stack_credits.append(source_id)
		stack_cards.append(source_card)


## [[unit id, card, stacks], ...] in order of first appearance.
func stack_sources() -> Array[Array]:
	var out: Array[Array] = []
	for i: int in stack_credits.size():
		var found: bool = false
		for row: Array in out:
			if row[0] == stack_credits[i] and row[1] == stack_cards[i]:
				row[2] = int(row[2]) + 1
				found = true
				break
		if not found:
			out.append([stack_credits[i], stack_cards[i], 1])
	return out
