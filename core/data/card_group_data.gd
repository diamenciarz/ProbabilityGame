class_name CardGroupData
extends Resource
## One of a hero's three card groups. A minimal deck model with provisional
## numbers: fixed core cards that never leave the hand, plus hand slots
## filled from the group's seeded draw pile. A played drawn card's slot
## refills automatically from the pile (when the group comes off cooldown, or
## at once); the discard is reshuffled into a new pile when the pile is empty.
## There is no in-fight discard choice.

@export var group: CardData.Group = CardData.Group.ARTS
## Fixed core cards (0 to 2 by class); always in hand.
@export var core: Array[CardData] = []
## Shuffled at fight start and drawn into the slots.
@export var draw_pile: Array[CardData] = []
## Hand slots fed from the draw pile (provisional).
@export var hand_slots: int = 2
## true: empty slots refill when the group comes off cooldown.
## false: a slot refills as soon as its card is played.
@export var refill_when_ready: bool = true
