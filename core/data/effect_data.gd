class_name EffectData
extends Resource
## One effect of a card, socket, combo or gauge. The handler registered for
## `kind` applies it; the numbers all live here.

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
	ROTATE_INTENTS,    ## Rotate the target's aimed intents by `amount` steps (0 = choose, up to `max_rotation` steps either way).
	ADJACENT_MONSTERS_STATUS, ## Apply `status` to every monster adjacent to the target.
	TERRAIN,           ## Lay terrain `status` (terrain id) for `amount` Bells, radius `radius`.
	ADD_STARS,         ## Actor gains `amount` Star faces.
	HASTEN,            ## Cut the target's `group` cooldown by `amount` tenths of a second ("hand" = every hand slot).
	REROLL_FACE,       ## Reroll `amount` faces in the target hero's Tray.
	FLIP_FACE,         ## Flip `amount` faces; each Crack flipped deals `value` damage to a monster within `radius`.
	SET_FACE,          ## Set `amount` faces to Pips `value`.
	ATTUNE_FACE,       ## Change `amount` Essence faces to `element`.
	GIFT_FACE,         ## Move `amount` faces from the actor's Tray to the target hero's.
	ADD_DIE,           ## Add `die` (attuned to `element`) to `group`'s next roll.
	LOAD_DIE,          ## `group`'s next roll rolls its first die twice, keeps the better.
	STEP_TO_TARGET,    ## Actor moves up to `amount` hexes to end adjacent to the target.
	BUTTER,            ## The actor lays butter on the target's hex (core rules 8.1).
	EARLY_BELL,        ## The next Bell rings `amount` tenths of a second sooner (not sooner than `value` tenths, default 5, from now) and is a Loud Bell.
	DOUBLE_OR_NOTHING, ## Coin toss on the target hero's Pips faces (Double or Nothing); `radius` for the payout, `value` = Recoil on tails.
	FLOOD,             ## Up to `amount` connected street hexes beside a canal, from the target hex, become canal for the card's Bells.
	GAUGE_ADD,         ## The target's gauge rises by `amount`.
	MOVE_SUMMONS,      ## Each of the actor's moving summons moves up to `amount` hexes in the chosen direction; blocked ones Bump.
	SWAP_WITH_PLAYER,  ## The caster and the target trade hexes (and so their places in telegraphs).
	ADD_WARD_FACE,     ## Add `amount` Ward faces to the target hero's Tray.
}

@export var kind: Kind = Kind.DAMAGE
@export var amount: int = 0
## Secondary number: Pips value for SET_FACE, damage per Crack for FLIP_FACE,
## damage each summon Bump deals to an enemy it runs into for MOVE_SUMMONS.
@export var value: int = 0
## Radius for TERRAIN; range for FLIP_FACE's damage.
@export var radius: int = 0
@export var element: StringName = &""
@export var status: StringName = &""
## Group id for HASTEN, ADD_DIE, LOAD_DIE: class_dice, satchel, move, or hand (HASTEN only).
@export var group: StringName = &""
@export var die: DiceData
## Apply to the card's player instead of the units hit.
@export var on_self: bool = false
## Only when the player chose this option of the card (-1 = always).
@export var option: int = -1
## Only when the play's socketed elements include one of these ("" list = always).
@export var requires_elements: Array[StringName] = []
## Skip this effect on units of the actor's own team.
@export var monsters_only: bool = false
## Skip this effect on units of the other team.
@export var allies_only: bool = false
## PUSH: damage per hex the unit actually moves.
@export var per_hex_damage: int = 0
## PUSH: a unit that is not Canal-born moved this many hexes or more is
## knocked down (its live intents are cancelled). 0 = never.
@export var knockdown_min_hexes: int = 0
## ROTATE_INTENTS with amount 0: most steps (60 degrees each) either way; 0 = any.
@export var max_rotation: int = 0
## ROTATE_INTENTS: the rotated intent deals this much extra damage to each monster it hits.
@export var bonus_vs_monsters: int = 0
## ROTATE_INTENTS: Stars the card's player gains if the rotated intent hits a monster.
@export var reward_stars: int = 0
## FLIP_FACE: Backlash HP the caster takes for each Crack flipped. 0 = none.
@export var backlash: int = 0
## FLIP_FACE: most Backlash HP this effect deals its caster in one Bell. 0 = no cap.
@export var backlash_cap_per_bell: int = 0
## The effect applies only within `beat_seconds` after a Bell, or on the Bell tick.
@export var on_beat_only: bool = false
## Extra damage per Star in the caster's Tray when the effect resolves. 0 adds nothing.
@export var per_star_damage: int = 0
## Cap on Stars that `per_star_damage` counts. 0 counts every Star.
@export var max_stars: int = 0
## PUSH: keep the board direction from the play, including after the caster moves.
@export var direction_from_play: bool = false
