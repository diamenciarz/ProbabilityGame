class_name MenuSession
extends RefCounted
## What the player has chosen so far between the title screen and a fight:
## mode, lobby settings, class and the night's deck. Reset when returning to
## the title screen.

enum Mode { CAMPAIGN, ENDLESS }

var mode: Mode = Mode.CAMPAIGN
## True when this machine opened the lobby (solo play is a host with no
## clients). False only for a client that joined by IP.
var hosting: bool = true
var host_ip: String = ""
var host_port: int = 0
var campaign_slot: int = -1
## The campaign saved in `campaign_slot`: cleared Nights, the bag pool and each
## hero's loadout. The host owns it. Null outside a campaign.
var save: CampaignSave
var night: int = 1
## Lobby players: {name, class_id, ready, ping, local}. The local player is
## always first.
var players: Array[Dictionary] = []
var fathom: int = 0
var omens: Array[StringName] = []
var easings: Array[StringName] = []
## The local player's Burden or Boon id (&"" for none).
var personal: StringName = &""
var pause_requests: bool = false
var chat: PackedStringArray = PackedStringArray()

var chosen_class: ClassData
## True for Play > Standard fight: one fight, then back to the menu.
var quick_fight: bool = false
## Every fight this session opens is played by the batch bot through the
## fight screen's input (the multiplayer end-to-end check sets it).
var autoplay: bool = false
## Seed for the next fight (-1 = a new random seed each fight).
var fight_seed: int = -1
var run_deck: RunDeck
## Hero HP carried between this night's fights.
var run_hp: RunHp = RunHp.new()
## Fights finished this night (1-based number of the last one).
var fight_number: int = 0
var fights_won: int = 0
var buildings_saved: int = 0
var unlocks_gained: PackedStringArray = PackedStringArray()
## Corrupted citizens beaten in this Night's won fights (first-night.md 1.9).
var citizens_home: int = 0
## One row per won fight of this Night, in order: {fight, moment}.
var fight_moments: Array[Dictionary] = []
## Bags the last cleared Night put into the pool, for the night summary.
var bags_awarded: Array[StringName] = []
## Party stats for the night summary.
var stats: Dictionary = {"Damage": 0, "Answers": 0, "Turnabouts": 0, "Jackpots": 0}
var rng: SimRng = SimRng.new(Time.get_ticks_usec())
## Host-owned Night 1 run. Null for a standard fight, Endless, and nights
## that do not have a campaign resource yet. Solo play is the host.
var campaign: CampaignRun
## Host-owned Long Night run. Null outside Endless.
var long_night: LongNightRun
## Packed Long Night encounter for the current wave, sent with the fight setup.
var long_night_encounter: Dictionary = {}


func start_lobby(local_name: String) -> void:
	players = [{"name": local_name, "class_id": &"", "ready": false, "ping": 0, "local": true}]
	chat = PackedStringArray()
	chosen_class = null
	run_deck = null
	run_hp.reset()
	fight_number = 0
	fights_won = 0
	buildings_saved = 0
	unlocks_gained = PackedStringArray()
	bags_awarded.clear()
	reset_night_totals()


## A Night starts again (a new lobby, or a retry from its first fight): the
## night summary's totals go back to zero and the hero's HP to full.
func reset_night_totals() -> void:
	run_hp.reset()
	fight_number = 0
	fights_won = 0
	buildings_saved = 0
	citizens_home = 0
	fight_moments.clear()
	for k: String in stats:
		stats[k] = 0


func local_player() -> Dictionary:
	return players[0] if not players.is_empty() else {}


func all_ready() -> bool:
	for p: Dictionary in players:
		if not bool(p.get("ready", false)):
			return false
	return not players.is_empty()


func class_pick_count(class_id: StringName) -> int:
	var n: int = 0
	for p: Dictionary in players:
		if p.get("class_id", &"") == class_id:
			n += 1
	return n


func modifier_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(omens)
	out.append_array(easings)
	if personal != &"":
		out.append(personal)
	return out
