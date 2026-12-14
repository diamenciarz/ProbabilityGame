class_name EffectData
extends Resource
## One effect of a card, socket or gauge. The handler registered for
## `kind` applies it; the numbers all live here.

enum Kind {
	DAMAGE,            ## `amount` damage to each unit hit.
	DAMAGE_FROM_GAUGE, ## Damage equal to the actor's gauge value.
	HEAL,              ## Heal `amount`, +`value` when the target has `status` (Payout).
	WARD,              ## Gain `amount` Ward.
	RIND,              ## Gain `amount` Rind (capped).
	PUSH,              ## Push `amount` hexes away from the source.
	PULL,              ## Pull `amount` hexes towards the source.
	APPLY_ELEMENT,     ## Hit with `element` (applies its status). `amount` = stacks.
	APPLY_STATUS,      ## Apply `status` directly with `amount` stacks (no element).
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
	HASTEN,            ## Cut the target's `group` cooldown by `amount` tenths of a second ("hand" = every hand slot).
	FLIP_FACE,         ## Flip `amount` faces in the target hero's Tray (core rules 5.7).
	SET_FACE,          ## Set `amount` faces to the best other face of their die, never a Blank.
	GIFT_FACE,         ## Move `amount` faces from the actor's Tray to the target hero's.
	ADD_DIE,           ## Add `die` to `group`'s next roll.
	LOAD_DIE,          ## `group`'s next roll rolls its first die twice, keeps the face with more symbols.
	STEP_TO_TARGET,    ## Actor moves up to `amount` hexes to end adjacent to the target.
	BUTTER,            ## The actor lays butter on the target's hex (core rules 8.1).
	EARLY_BELL,        ## The next Bell rings `amount` tenths of a second sooner (not sooner than `value` tenths, default 5, from now) and is a Loud Bell.
	DOUBLE_OR_NOTHING, ## Coin toss on the Force of the target hero's faces (Double or Nothing); `radius` for the payout, `value` = Recoil on tails.
	FLOOD,             ## Up to `amount` connected street hexes beside a canal, from the target hex, become canal for the card's Bells.
	GAUGE_ADD,         ## The target's gauge rises by `amount`.
	MOVE_SUMMONS,      ## Each of the actor's moving summons moves up to `amount` hexes in the chosen direction; blocked ones Bump.
	SWAP_WITH_PLAYER,  ## The caster and the target trade hexes (and so their places in telegraphs).
	ADD_WARD_FACE,     ## Add `amount` Ward faces to the target hero's Tray.
	GIVE_SOCKETED_FACE, ## The face in the card's first socket goes to the target hero's Tray, fresh, with 1 more of its first common symbol (Second Helping).
	TURN_INTENTS_TO_SOURCE, ## Each live aimed intent of the target that does not cover the caster turns the fewest 60° steps that make it cover them (Shift Whistle).
	BLEED_GAUGE,       ## The caster loses up to `amount` gauge; the target gains `value` Ward per point lost (Bleed the Line).
	REROLL_BLANKS,     ## The target's Blanks waiting on `group` reroll now (Riddle the Grate).
	CARRY_SUMMON,      ## The play's anchor object moves to the target hex; `amount` damage and `element` to each adjacent monster; it heals the play's summon HP bonus, up to `value` HP (Carry the Flame).
	TOW,               ## Pull the target up to `amount` hexes towards the actor; a monster takes `per_hex_damage` per hex moved; an ally stops short of a canal hex (Tow Rope).
	# Bellringer, Affineur and Scrap Shepherd decks. Fixed numbers so kinds
	# added elsewhere never shift them.
	HERO_WARD_AREA = 60, ## Every hero within `radius` of the target, target included, gains `amount` Ward (`in_telegraph_only`: only heroes in a live monster telegraph).
	ROLL_WHEELS = 61,    ## Roll the actor's `summon_id` summons `amount` hexes: every one within `radius` in the chosen direction, or (radius 0) the card's anchor away from the actor. What one strikes takes `value` + `per_hex_damage` per hex rolled, and `status`.
	LAMBS_NIBBLE = 62,   ## Each of the actor's `summon_id` summons adjacent to the target nibbles it now, as at a Bell.
	DESTROY_SUMMON = 63, ## The target summon is destroyed; it counts as killed.
	TEND_SUMMONS = 64,   ## Each of the actor's `summon_id` summons within `radius` heals `amount` and gains `value` Bells.
	RECALL_SUMMONS = 65, ## Each of the actor's `summon_id` summons within `amount` moves to the nearest free hex adjacent to the actor, nearest first.
	GAIN_HP = 66,        ## The target's max HP and HP rise by `amount`.
	# Underwriter, Half-Drowned and Notary kinds keep fixed values from 300, so
	# kinds other decks append above cannot shift the numbers saved in .tres files.
	COLLECT = 300,         ## The monster nearest the target, within `radius` of it, takes `amount` damage (+ Force sockets) and `element`.
	ADD_FORCE_FACE = 301,  ## Add `amount` faces of `value` Force to the target hero's Tray.
	COLLATERAL = 302,      ## Hold the target hero's oldest `amount` faces until the next Bell; they return 1 symbol bigger.
	WARD_TO_COVERED = 303, ## Every hero the target's aimed intents cover gains `amount` Ward.
	GAUGE_SPEND_HEAL = 304, ## The target loses up to `amount` gauge and heals `value` per point lost.
}

@export var kind: Kind = Kind.DAMAGE
@export var amount: int = 0
## Secondary number: damage each summon Bump deals to an enemy it runs into for MOVE_SUMMONS.
@export var value: int = 0
## Radius for TERRAIN. -1 on TERRAIN and BUTTER: every hex of the card's area
## (its line, its Fuse area) instead of hexes around the target.
@export var radius: int = 0
@export var element: StringName = &""
@export var status: StringName = &""
## Group id for HASTEN, ADD_DIE, LOAD_DIE: class_dice, satchel, move, or hand (HASTEN only).
@export var group: StringName = &""
@export var die: DiceData
## Apply to the card's player instead of the units hit.
@export var on_self: bool = false
## WARD: instead of the target, every hero the target's live intents cover gains it (Bedtime Milk's [W]).
@export var to_covered_heroes: bool = false
## WARD: an enemy target gives the Ward to the actor instead (Tow Rope's [W]).
@export var to_source_if_foe: bool = false
## WARD: `near_bonus` more when the target stands beside one of the actor's `near_summon` objects (Glass Chimney).
@export var near_summon: StringName = &""
@export var near_bonus: int = 0
## Only when the player chose this option of the card (-1 = always).
@export var option: int = -1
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
## ROTATE_INTENTS: `force x2` faces the card's player gains if the rotated intent hits a monster.
@export var reward_faces: int = 0
## The effect applies only within `beat_seconds` after a Bell, or on the Bell tick.
@export var on_beat_only: bool = false
## Extra damage per bright face in the caster's Tray when the effect resolves. 0 adds nothing.
@export var per_bright_damage: int = 0
## Cap on bright faces that `per_bright_damage` counts. 0 counts every one.
@export var max_bright: int = 0
## PUSH: keep the board direction from the play, including after the caster moves.
@export var direction_from_play: bool = false
## APPLY_STATUS and ADJACENT_MONSTERS_STATUS: 1 extra stack per this many
## points in the caster's gauge when the effect resolves. 0 adds nothing.
@export var stacks_per_gauge: int = 0
## Skip this effect on units that are not heroes / not summons.
@export var heroes_only: bool = false
@export var summons_only: bool = false
## Summon id for the summon effects (ROLL_WHEELS, LAMBS_NIBBLE, TEND_SUMMONS, RECALL_SUMMONS).
@export var summon_id: StringName = &""
## Clung Fuses with an area: only the unit the Fuse clung to / only the others.
@export var centre_only: bool = false
@export var ring_only: bool = false
## HERO_WARD_AREA: only heroes standing in a live monster telegraph.
@export var in_telegraph_only: bool = false
## DAMAGE: extra damage while one of the caster's class dice waits on a Blank (Write Off).
@export var bonus_if_blank_waiting: int = 0
## DAMAGE: extra damage on heads of a coin toss made as the card hits (Call the Coin).
@export var heads_bonus: int = 0


## Stacks this effect gives when `caster` plays it: `amount` (at least 1)
## plus 1 per `stacks_per_gauge` points of the caster's gauge.
func stacks_for(caster: Unit) -> int:
	var n: int = maxi(amount, 1)
	if stacks_per_gauge > 0 and caster != null and caster.hero != null:
		n += floori(float(caster.hero.gauge) / float(stacks_per_gauge))
	return n
