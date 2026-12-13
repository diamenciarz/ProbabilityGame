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
## Seed for the next fight (-1 = a new random seed each fight).
var fight_seed: int = -1
var run_deck: RunDeck
## Carried HP for this night, beside the deck. Missing HP means full.
var hp_carry: NightRun = NightRun.new()
## Fights finished this night (1-based number of the last one).
var fight_number: int = 0
var fights_won: int = 0
var buildings_saved: int = 0
var renown_earned: int = 0
var unlocks_gained: PackedStringArray = PackedStringArray()
## Party stats for the night summary.
var stats: Dictionary = {"Damage": 0, "Answers": 0, "Volleys": 0, "Duets": 0, "Turnabouts": 0, "Jackpots": 0}
var rng: SimRng = SimRng.new(Time.get_ticks_usec())
## Host-owned Night 1 run. Null for a standard fight, Endless, and nights
## that do not have a campaign resource yet. Solo play is the host.
var campaign: CampaignRun


func start_lobby(local_name: String) -> void:
	players = [{"name": local_name, "class_id": &"", "ready": false, "ping": 0, "local": true}]
	chat = PackedStringArray()
	chosen_class = null
	run_deck = null
	hp_carry = NightRun.new()
	fight_number = 0
	fights_won = 0
	buildings_saved = 0
	renown_earned = 0
	unlocks_gained = PackedStringArray()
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


## Won fight: store each hero's healed HP beside the deck and write the save.
func note_fight_hp(battle: Battle) -> void:
	var rules: RulesData = battle.rules
	for u: Unit in battle.heroes():
		if u.hero == null:
			continue
		hp_carry.record_hero(u.hero.player_id, u.hp, u.max_hp, u.hero.ghost, rules)
	if hp_carry.deck == null:
		hp_carry.deck = run_deck
	persist_carried_hp()


## Endless checkpoint: full HP, same as the start of a Night.
func on_checkpoint() -> void:
	hp_carry.checkpoint()
	persist_carried_hp()


func persist_carried_hp() -> void:
	if campaign_slot < 0:
		return
	var slots: GDScript = load("res://ui/screens/campaign_slots_screen.gd") as GDScript
	slots.store_hero_hp(campaign_slot, hp_carry.save_text())


func modifier_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(omens)
	out.append_array(easings)
	if personal != &"":
		out.append(personal)
	return out
