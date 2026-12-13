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
## Fight ends as a timeout after this many simulated seconds.
var max_seconds: float = 300.0
## Player id allowed to pause.
var host_player_id: int = 0


func add_hero(class_data: ClassData, player_id: int = -1, starting_hp: int = -1) -> HeroSetup:
	var h: HeroSetup = HeroSetup.new()
	h.class_data = class_data
	h.player_id = player_id if player_id >= 0 else heroes.size()
	h.starting_hp = starting_hp
	heroes.append(h)
	return h
