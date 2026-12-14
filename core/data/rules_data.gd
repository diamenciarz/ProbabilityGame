class_name RulesData
extends Resource
## Every tunable rule number (core rules section 16). The simulation reads
## these and nothing else, so design can retune without code changes.
## The live file is res://data/rules/core_rules.tres.

@export_group("Time")
@export var tick_rate: int = 30
@export var bell_seconds: float = 5.0
@export var half_bell_seconds: float = 2.5
## Telegraph delays in Bells (Standard 1 = 5 s, Slow 2 = 10 s). Snap uses the half-Bell.
@export var standard_delay_bells: int = 1
@export var slow_delay_bells: int = 2
@export var snap_every_bells: int = 3
@export var bot_aim_seconds: float = 1.0
@export var step_cooldown_seconds: float = 2.5
@export var step_distance: int = 1

@export_group("Game speed")
## The game-speed steps in percent, fastest first (docs/design/game-speed.md).
## Game speed sets how many simulated seconds pass per real second. The
## simulation itself always counts ticks, so sims and balance reports run
## at 100% and every time-based rule scales together.
@export var game_speed_steps: PackedInt32Array = PackedInt32Array([100, 85, 72, 61, 52, 44, 38, 32, 27, 23, 20])
## A player may call at most one speed vote per this many real seconds.
@export var speed_vote_cooldown_seconds: float = 60.0
## How long a vote stays open, in real seconds; players who have not voted
## by then count as "no".
@export var speed_vote_seconds: float = 10.0
## The on-screen notice when a passed speed change takes effect, in real seconds.
@export var speed_notice_seconds: float = 2.0

@export_group("Leviathan Surge")
## Leviathan Surge (core rules 12.1): from this Fathom, every surge_every_bells
## Bells the canal declares surge_intent centred on each hero.
@export var surge_from_fathom: int = 1
@export var surge_every_bells: int = 6
@export var surge_intent: IntentData

@export_group("Loud Bell")
## Loud Bell (Early Bell): summon intents that resolve on it deal this much
## more damage, and statuses that grow at the Bell grow twice.
@export var loud_bell_summon_damage: int = 2

@export_group("Dice and Tray")
## Dice groups roll themselves the tick they are ready (dice.md section 4.1).
## Off only in tests that drive rolls by hand.
@export var auto_roll_dice: bool = true
@export var tray_size: int = 6
@export var face_lifetime_seconds: float = 8.0
@export var socket_ward: int = 2
## A count of this many of one common symbol makes a symbol face bright (dice rules 1.3).
@export var bright_count_min: int = 2
## Every face symbol (data/symbols); per-symbol numbers live there.
@export var symbols: Array[SymbolData] = []
## How long a waiting Blank tumbles when it rerolls (dice rules 4.1).
@export var blank_reroll_seconds: float = 0.5
## A bag's Jackpot skips its next reload at most this many times per Bell.
@export var jackpot_resets_per_bell: int = 1
## A bag reloads this long after its last face is spent, times the size multiplier.
@export var bag_reload_seconds: float = 4.0
## Index 0 is a 1-die bag, then 2 dice, then 3.
@export var bag_reload_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 0.93, 0.85])
## Each bag after the first slows hand-slot cooldowns by this many percent, added.
@export var extra_bag_cooldown_percent: int = 10
## A bag is legal when its price is at most this. One-die bags included.
@export var bag_budget: float = 6.0
@export var bag_max_dice: int = 3
## Sink cards deal this much plus sink_per_force per Force on the faces taken.
@export var sink_base: float = 3.0
@export var sink_per_force: float = 1.0

@export_group("Cards")
@export var max_rites_running: int = 2
## An Answer locks the slot for this percent of the card's cooldown.
@export var answer_cooldown_percent: int = 50
## A card that hits, moves or shields a hex inside a live enemy telegraph
## adds this much to its main number, once per play. Overlapping telegraphs
## do not stack. 0 turns the bonus off. Hero Fuses are not enemy telegraphs.
@export var answer_main_bonus: int = 1
## keep1 bot: ready Arts or Calls cards kept for Answers...
@export var bot_keep_ready: int = 1
## ...one more from this hand size.
@export var bot_keep_extra_from_hand: int = 6
## Simulation play rule (batch): the bot holds Arts and Calls until this many
## are ready, then fires them together.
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
## After each won fight every hero heals this percent of max HP, rounded up.
## A Ghost returns at that same share.
@export var fight_heal_percent: int = 30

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
## Force on each Turnabout face (core rules 6.3).
@export var turnabout_force: int = 2
@export var turnabout_max_per_bell: int = 2
## HP of each building hex at the start of a fight (core rules 1, 10, 16.5).
@export var building_hp: int = 12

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
## Statuses not owned by an element (terrain and card helpers).
@export var extra_statuses: Array[StatusData] = []

@export_group("Scaling")
@export var base_threat: int = 23
@export var start_threat_percent: int = 35
## The rest of the threat surfaces evenly over Bells 1 to this.
@export var surfacing_bells: int = 12
## Threat budget multiplier = threat_base + threat_per_player * H, where H
## counts the first hero as 1 and each further hero as
## extra_hero_threat_percent / 100 (see party_threat_mult).
@export var threat_base: float = -0.5
@export var threat_per_player: float = 1.5
## Default difficulty: how much threat each hero after the first adds, in
## percent of the first hero's. 100 is a plain per-player scale.
@export var extra_hero_threat_percent: int = 100
## Monsters on the board at once: max monster_cap_base + monster_cap_per_player * N.
@export var monster_cap_base: int = 8
@export var monster_cap_per_player: int = 3
## Elite HP multiplier = elite_hp_base + elite_hp_per_player * N.
@export var elite_hp_base: float = 0.5
@export var elite_hp_per_player: float = 0.5
## Wellsprings by player count; index 0 is 1 player.
@export var wellsprings_by_players: PackedInt32Array = PackedInt32Array([2, 2, 3, 3, 4, 4])
## Monster max HP percent by player count; index 0 is 1 player. Bosses keep
## their own HP (party scale and phases), their adds take this.
@export var monster_hp_percent_by_players: PackedInt32Array = PackedInt32Array([100, 100, 100, 100, 100, 100])
## Monster intent damage percent by player count; index 0 is 1 player.
## Applied after the Fathom bonus, rounded, at least 1. Boss intents keep
## their authored damage; adds and canal intents take this.
@export var monster_damage_percent_by_players: PackedInt32Array = PackedInt32Array([100, 100, 100, 100, 100, 100])
@export var solo_hp_percent: int = 125
@export var solo_last_breath: bool = true
## Solo at Fathom 0 only: hero HP percent used instead of solo_hp_percent.
## -1 keeps solo_hp_percent. Fathom 1+ and parties never read it.
@export var solo_f0_hp_percent: int = -1
## Solo at Fathom 0 only: false takes Last Breath away. Fathom 1+ and parties
## never read it.
@export var solo_f0_last_breath: bool = true

@export_group("Fathom")
@export var fathom_max: int = 8
@export var fathom_threat_percent: int = 10
@export var fathom_hp_percent: int = 10
@export var fathom_reward_percent: int = 15
## Every this many Fathom levels, monster intents deal +1 damage.
@export var fathom_damage_step: int = 2

@export_group("Rising tide")
## Rising tide (core rules 11.3): from this Bell on (by player count, index 0
## is 1 player), at every Bell each standing hero takes `rising_tide_damage`,
## +1 more every `rising_tide_step_bells` Bells. 0 switches it off for that
## party size. Fights that set their own pace (a boss, waves or a Bell
## limit) skip it.
@export var rising_tide_start_bell_by_players: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
@export var rising_tide_damage: int = 1
@export var rising_tide_step_bells: int = 2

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


func seconds_to_ticks(seconds: float) -> int:
	return roundi(seconds * float(tick_rate))


## Hand-slot cooldown percent. Each bag after the first adds extra_bag_cooldown_percent.
## Dice groups and the Move do not use this.
func card_cooldown_percent(bag_count: int, hero_percent: int) -> int:
	var extra: int = maxi(bag_count - 1, 0) * extra_bag_cooldown_percent
	return (100 + extra) * hero_percent / 100


## Damage a sink card deals. Half values round away from zero.
func sink_pay(force_sum: int) -> int:
	return roundi(sink_base + sink_per_force * float(force_sum))


## The symbol with this id from `symbols`, else from data/symbols. Null if unknown.
func symbol(symbol_id: StringName) -> SymbolData:
	for s: SymbolData in symbols:
		if s.id == symbol_id:
			return s
	return SymbolData.find(symbol_id)


## Threat budget multiplier for a party of n heroes (core rules 11.2).
func party_threat_mult(n: int) -> float:
	var heroes: float = 1.0 + float(maxi(0, n - 1) * extra_hero_threat_percent) / 100.0
	return threat_base + threat_per_player * heroes
