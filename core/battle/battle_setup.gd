class_name BattleSetup
extends RefCounted
## Everything a Battle needs to start: rules, encounter, party, difficulty, seed.

var rules: RulesData
var encounter: EncounterData
var heroes: Array[HeroSetup] = []
## Fathom 0..8.
var fathom: int = 0
## Party Omens and Easings.
var modifiers: Array[ModifierData] = []
var rng_seed: int = 0
## Seed of the heroes' own stream (dice rolls and card draws). -1 keeps them on
## `rng_seed`'s stream. A campaign retry sets it so the same fight (same
## monsters, map and start) deals new dice and draws.
var hero_rng_seed: int = -1
## Fight ends as a timeout after this many simulated seconds.
var max_seconds: float = 300.0
## Player id allowed to pause.
var host_player_id: int = 0
## Starting game speed in percent (a step of RulesData.game_speed_steps),
## from the lobby vote. The simulation never reads it (see GameSpeed).
var speed_percent: int = 100
## A scripted fight (a Road at Dusk beat): its director decides when it ends,
## so a clear board is not a win, there is no timeout and no rising tide.
## Every hero down still ends it as a loss.
var scripted: bool = false
## Night 5: Brass Weight makes the next Bell earlier. Copied from the night.
var brass_early: bool = true
var weight_signs_set: bool = false


func add_hero(class_data: ClassData, player_id: int = -1) -> HeroSetup:
	var h: HeroSetup = HeroSetup.new()
	h.class_data = class_data
	h.player_id = player_id if player_id >= 0 else heroes.size()
	heroes.append(h)
	return h
