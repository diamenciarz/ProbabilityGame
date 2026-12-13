class_name RulesData
extends Resource
## Every tunable rule number (core rules section 16). The simulation reads
## these and nothing else, so design can retune without code changes.
## The live file is res://data/rules/core_rules.tres.

@export_group("Time")
@export var tick_rate: int = 30
@export var bell_seconds: float = 4.0
@export var half_bell_seconds: float = 2.0
## Telegraph delays in Bells (Standard 1 = 4 s, Slow 2 = 8 s). Snap uses the half-Bell.
@export var standard_delay_bells: int = 1
@export var slow_delay_bells: int = 2
@export var snap_every_bells: int = 3
@export var bot_aim_seconds: float = 1.0
@export var step_cooldown_seconds: float = 2.5
@export var step_distance: int = 1

@export_group("Dread")
## A hero hit by a Dread intent is Staggered: locked hand slots and dice
## groups on cooldown gain this many seconds, and ready slots lock for it.
@export var stagger_seconds: float = 2.0
## A hero with at least this much Ward when a Dread intent resolves braces:
## damage times brace_damage_percent (rounded down) and no Stagger.
@export var brace_ward: int = 4
@export var brace_damage_percent: int = 50
## Grip (core rules 6.4): a hero who plays any card while standing in a Dread
## intent's hexes is gripped by it until it resolves or ends. Their Move,
## by its usual cost or by tapping a Motion face, must end inside that
## intent. Cards that move the hero, pushes and pulls still work.
@export var dread_grips: bool = true
## Leviathan Surge (core rules 12.1): from this Fathom, every surge_every_bells
## Bells the canal declares surge_intent centred on each hero not already
## targeted by a Dread intent.
@export var surge_from_fathom: int = 1
@export var surge_every_bells: int = 6
@export var surge_intent: IntentData

@export_group("Loud Bell")
## Loud Bell (Early Bell): summon intents that resolve on it deal this much
## more damage, and statuses that grow at the Bell grow twice.
@export var loud_bell_summon_damage: int = 2

@export_group("Dice and Tray")
@export var tray_size: int = 6
@export var face_lifetime_seconds: float = 8.0
@export var star_pips: int = 4
@export var ward_tap: int = 2
@export var socket_ward: int = 2
@export var backlash_damage: int = 1
@export var backlash_cooldown_seconds: float = 1.0
@export var doubles_min_pips: int = 3
@export var doubles_stars: int = 1
@export var jackpot_stars: int = 2
## A bag reloads this long after its last face is spent, times the size multiplier.
@export var bag_reload_seconds: float = 4.0
## Index 0 is a 1-die bag, then 2 dice, then 3.
@export var bag_reload_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 0.93, 0.85])
## Each bag after the first slows hand-slot cooldowns by this many percent, added.
@export var extra_bag_cooldown_percent: int = 10
## A bag is legal when its price is at most this. One-die bags included.
@export var bag_budget: float = 6.0
@export var bag_max_dice: int = 3
## Face token and its price, in the same order. "x" is Essence.
@export var face_price_tokens: PackedStringArray = PackedStringArray(["1", "2", "3", "4", "5", "6", "x", "motion", "ward", "star", "blank", "crack"])
@export var face_price_values: PackedFloat32Array = PackedFloat32Array([1.2, 2.2, 3.4, 4.7, 5.7, 6.7, 1.9, 1.0, 0.5, 7.8, 0.0, -1.5])
## What skipping a cooldown is worth inside a bag's Doubles price. Not the 7.2 estimate.
@export var doubles_reset_price: float = 4.0
## Sink cards deal this much plus sink_per_face_value times the summed face value.
@export var sink_base: float = 3.0
@export var sink_per_face_value: float = 0.5

@export_group("Cards")
@export var max_rites_running: int = 2
## An Answer locks the slot for this percent of the card's cooldown.
@export var answer_cooldown_percent: int = 50
## A card that hits, moves or shields a hex inside a live enemy telegraph
## adds this much to its main number, once per play. Overlapping telegraphs
## do not stack. 0 turns the bonus off. Hero Fuses are not enemy telegraphs.
@export var answer_main_bonus: int = 1
## Unanswered enemy telegraph: every hero it hits gains
## `unanswered_chill_status` for this many Bells. One hero's
## ANSWER_TRIGGERED on any of its hexes answers it for everyone it hits.
## 0 turns the chill off.
@export var unanswered_chill_bells: int = 0
## Status applied by `unanswered_chill_bells`. Chilled slows cooldowns.
@export var unanswered_chill_status: StringName = &"chilled"
## Volley: one hero's Arts or Calls cards resolving within this many seconds
## of the Volley's first card, all hitting a shared unit.
@export var volley_window_seconds: float = 1.5
## Damage and healing percent by position in a Volley: index 0 is the 1st
## card, 1 the 2nd; the last entry applies to every later card.
@export var volley_percents: PackedInt32Array = PackedInt32Array([100, 125, 175])
## keep1 bot: ready Arts or Calls cards kept for Answers...
@export var bot_keep_ready: int = 1
## ...one more from this hand size.
@export var bot_keep_extra_from_hand: int = 6
## Simulation play rule (batch): the bot holds Arts and Calls until this many
## are ready, then fires them together as a Volley.
@export var bot_batch_cards: int = 3
## ...or until a telegraph on the hero is this close to landing.
@export var bot_batch_telegraph_seconds: float = 1.5
## batch bot: a card whose drawback would cost something waits for a free
## moment, up to this long, then is played anyway above half HP.
@export var bot_drawback_wait_seconds: float = 4.0

@export_group("Decks")
@export var max_keepsakes: int = 2
@export var hand_size_min: int = 4
@export var hand_size_max: int = 6
@export var starting_deck: int = 10
@export var deck_min: int = 8
@export var deck_max: int = 20
@export var draft_card_choices: int = 3
@export var draft_dice_choices: int = 2
## Fight numbers within a night after which a Workshop opens.
@export var workshop_after_fights: PackedInt32Array = PackedInt32Array([2, 4])
## In endless mode a Workshop opens every this many waves.
@export var workshop_every_waves: int = 3
@export var upgrade_damage: int = 1
@export var upgrade_cooldown_seconds: float = 0.5
@export var upgrade_bells: int = 1
@export var upgrade_range: int = 1

@export_group("Between fights")
## After each fight, every hero heals this percent of their max HP, rounded up,
## and never past max. A hero who ended the fight as a Ghost is healed from 0,
## so the next fight starts at this much of their max HP.
@export var post_fight_heal_percent: int = 30
## Patch Up, on the between-fight reward pick: skip the card and heal this
## percent of max HP more, rounded up, capped at max.
@export var patch_up_heal_percent: int = 40

@export_group("Fuse")
## Shortest Fuse a card may be authored with (content rule; the sim does not refuse others).
@export var fuse_min_seconds: float = 1.5
## Floor when the Fuse can damage, push, pull or swap an ally or the caster.
@export var fuse_min_seconds_ally_risk: float = 2.5
@export var fuse_max_seconds: float = 6.0
@export var fuse_max_live_per_hero: int = 2
## The final pulse. A charge socket still empty then gutters the Fuse.
@export var fuse_socket_close_seconds: float = 1.0
## Guttered slot, and an Answer, as a percent of the cooldown counted from the play.
@export var fuse_gutter_cooldown_percent: int = 50
## Backfire delay when the drawback's own `fuse_seconds` is 0.
@export var backfire_seconds: float = 3.0
## How long after a Bell an `on_beat_only` effect still applies. The Bell tick itself counts.
@export var beat_seconds: float = 1.0
## Another hero's harmful Fuse counts toward the attention cap.
@export var fuse_counts_for_attention_cap: bool = true

@export_group("Pause")
## After the host resumes, the clock stays frozen this long (a visible countdown).
@export var resume_countdown_seconds: float = 1.0

@export_group("Combat")
@export var rind_max: int = 8
@export var bump_damage_per_hex: int = 1
@export var drown_max_hp: int = 6
@export var canal_damage: int = 3
@export var surfacing_damage: int = 2
@export var duet_window_seconds: float = 1.0
@export var duet_bonus: int = 2
@export var turnabout_stars: int = 1
@export var turnabout_max_per_bell: int = 2
## A combo deals this much damage to the target before its effect.
@export var combo_detonation_damage: int = 2
## HP of each building hex at the start of a fight (core rules 1, 10, 16.5).
@export var building_hp: int = 12
## Spoil costs nothing when the faces it takes expire within this long anyway
## (core rules 5.8; drawback preview only).
@export var spoil_free_seconds: float = 2.0

@export_group("Butter")
## Butter melts after this many Bells.
@export var butter_bells: int = 3
## Butter hexes one hero can have; laying more melts the oldest.
@export var butter_max_hexes: int = 8
## A skidding monster stops after this many hexes.
@export var skid_max_hexes: int = 5
## Damage to the skidding monster and to whatever it hits.
@export var skid_collision_damage: int = 2

@export_group("Downed")
@export var bleed_out_bells: int = 3
@export var revive_seconds: float = 2.0
@export var revive_hp: int = 6
@export var ghost_satchel_cooldown_percent: int = 200
@export var last_breath_hp: int = 8
@export var last_breath_push: int = 1

@export_group("Elements")
@export var elements: Array[ElementData] = []
@export var combos: Array[ComboData] = []
## Statuses not owned by an element (combo and terrain helpers).
@export var extra_statuses: Array[StatusData] = []

@export_group("Scaling")
@export var base_threat: int = 23
@export var start_threat_percent: int = 35
## The rest of the threat surfaces evenly over Bells 1 to this.
@export var surfacing_bells: int = 12
## Threat budget multiplier = threat_base + threat_per_player * N.
@export var threat_base: float = -0.5
@export var threat_per_player: float = 1.5
## Monsters on the board at once: max monster_cap_base + monster_cap_per_player * N.
@export var monster_cap_base: int = 8
@export var monster_cap_per_player: int = 3
## Elite HP multiplier = elite_hp_base + elite_hp_per_player * N.
@export var elite_hp_base: float = 0.5
@export var elite_hp_per_player: float = 0.5
## Wellsprings by player count; index 0 is 1 player.
@export var wellsprings_by_players: PackedInt32Array = PackedInt32Array([2, 2, 3, 3, 4, 4])
@export var solo_hp_percent: int = 125
@export var solo_last_breath: bool = true

@export_group("Fathom")
@export var fathom_max: int = 8
@export var fathom_threat_percent: int = 10
@export var fathom_hp_percent: int = 10
@export var fathom_reward_percent: int = 15
## Every this many Fathom levels, monster intents deal +1 damage.
@export var fathom_damage_step: int = 2

@export_group("Routines")
## How long a routine's tell is held when the routine starts, and again on a
## wind-up step. Read through `seconds_to_ticks`; never a fixed tick count.
@export var routine_tell_seconds: float = 0.6
## Bells a routine waits for a legal target before it ends (core rules 6.6).
@export var routine_wait_bells: int = 2
## New hostile intents one hero may receive in a single Bell.
@export var attention_new_per_bell: int = 2
## Hostile intents one hero may have live at once.
@export var attention_live: int = 3
## At or below this percent of max HP, a monster closes to the nearest hero
## instead of standing where a longer attack already hits.
@export var close_hp_percent: int = 25
## A Gloam toll's big hit warns for this percent of its normal telegraph.
@export var gloam_toll_warning_percent: int = 70


func element(element_id: StringName) -> ElementData:
	for e: ElementData in elements:
		if e.id == element_id:
			return e
	return null


func status(status_id: StringName) -> StatusData:
	for e: ElementData in elements:
		if e.status != null and e.status.id == status_id:
			return e.status
	for s: StatusData in extra_statuses:
		if s.id == status_id:
			return s
	return null


## The combo fired by a `detonator` hit on a unit primed by `primer`, or null.
func combo_for(primer: StringName, detonator: StringName) -> ComboData:
	for c: ComboData in combos:
		if c.matches(primer, detonator):
			return c
	return null


func seconds_to_ticks(seconds: float) -> int:
	return roundi(seconds * float(tick_rate))


## Hand-slot cooldown percent. Each bag after the first adds extra_bag_cooldown_percent.
## Dice groups and the Move do not use this.
func card_cooldown_percent(bag_count: int, hero_percent: int) -> int:
	var extra: int = maxi(bag_count - 1, 0) * extra_bag_cooldown_percent
	return (100 + extra) * hero_percent / 100


## Damage a sink card deals before the Volley percent. Half values round away from zero.
func sink_pay(face_sum: int) -> int:
	return roundi(sink_base + sink_per_face_value * float(face_sum))


## Whole HP equal to `percent` of `max_hp`, rounded up. 0 percent heals nothing.
static func percent_hp(max_hp: int, percent: int) -> int:
	if max_hp <= 0 or percent <= 0:
		return 0
	return (max_hp * percent + 99) / 100
