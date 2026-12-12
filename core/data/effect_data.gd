class_name EffectData
extends Resource
## One effect of a card, socket, combo or gauge. Effects are interpreted by
## Battle; the numbers all live here.

enum Kind {
	DAMAGE,            ## `amount` damage to each unit hit.
	DAMAGE_FROM_GAUGE, ## Damage equal to the actor's gauge value.
	HEAL,              ## Heal `amount`.
	WARD,              ## Gain `amount` Ward.
	RIND,              ## Gain `amount` Rind (capped).
	PUSH,              ## Push `amount` hexes away from the source.
	PULL,              ## Pull `amount` hexes towards the source.
	APPLY_ELEMENT,     ## Hit with `element` (combos can fire). `amount` = stacks.
	APPLY_STATUS,      ## Apply `status` directly with `amount` stacks (no combo check).
	EXTEND_STATUS,     ## Add `amount` Bells to `status` if present.
	REMOVE_STATUS,     ## Remove `status` ("" removes every status).
	GAUGE_SET,         ## Set the actor's gauge to `amount`.
	CANCEL_NEXT_INTENT, ## Cancel the target's next live intent.
	VENT,              ## Target vents now; `amount` = push distance.
	BURST_PROVING,     ## Burst the target's Proving as if it died; Proving removed.
	DAMAGE_PER_STACK,  ## Damage = stacks of `status`, minimum `amount`.
	ROTATE_INTENTS,    ## Rotate the target's aimed intents by `amount` steps (0 = choose).
	ADJACENT_MONSTERS_STATUS, ## Apply `status` to every monster adjacent to the target.
	TERRAIN,           ## Lay terrain `status` (terrain id) for `amount` Bells, radius `radius`.
	ADD_STARS,         ## Actor gains `amount` Star faces.
	HASTEN,            ## Cut the target's `group` cooldown by `amount` tenths of a second ("hand" = every hand slot).
	REROLL_FACE,       ## Reroll `amount` faces in the target hero's Tray.
	FLIP_FACE,         ## Flip `amount` faces.
	SET_FACE,          ## Set `amount` faces to Pips `value`.
	ATTUNE_FACE,       ## Change `amount` Essence faces to `element`.
	GIFT_FACE,         ## Move `amount` faces from the actor's Tray to the target hero's.
	ADD_DIE,           ## Add `die` (attuned to `element`) to `group`'s next roll.
	LOAD_DIE,          ## `group`'s next roll rolls its first die twice, keeps the better.
	STEP_TO_TARGET,    ## Actor moves up to `amount` hexes to end adjacent to the target.
}

@export var kind: Kind = Kind.DAMAGE
@export var amount: int = 0
## Secondary number: Pips value for SET_FACE, radius for TERRAIN.
@export var value: int = 0
@export var radius: int = 0
@export var element: StringName = &""
@export var status: StringName = &""
## Group id for HASTEN, ADD_DIE, LOAD_DIE: class_dice, satchel, step, or hand (HASTEN only).
@export var group: StringName = &""
@export var die: DiceData
## Apply to the card's player instead of the units hit.
@export var on_self: bool = false
## Skip this effect on units of the actor's own team.
@export var monsters_only: bool = false
