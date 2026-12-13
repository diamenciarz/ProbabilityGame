class_name NightRun
extends RefCounted
## HP carried between fights of one Night, kept beside the hero's RunDeck.
## to_save() writes that HP so the campaign slot keeps it with the rest of the save.
## Missing HP means full: the start of a Night, and each endless checkpoint.

var deck: RunDeck
## Current HP per player id, after the between-fight heal.
var hero_hp: Dictionary[int, int] = {}
## Max HP from the fight that set hero_hp, so Patch Up uses the same max.
var hero_max: Dictionary[int, int] = {}


## HP for the next fight. -1 means full max HP.
func starting_hp(player_id: int) -> int:
	if not hero_hp.has(player_id):
		return -1
	return int(hero_hp[player_id])


func max_for(player_id: int) -> int:
	if not hero_max.has(player_id):
		return 0
	return int(hero_max[player_id])


## After a fight: heal post_fight_heal_percent of max, from 0 when the hero was a Ghost.
func record_hero(player_id: int, end_hp: int, max_hp: int, was_ghost: bool, rules: RulesData) -> int:
	var cap: int = maxi(max_hp, 0)
	var from_hp: int = 0 if was_ghost else clampi(end_hp, 0, cap)
	var healed: int = mini(cap, from_hp + RulesData.percent_hp(cap, rules.post_fight_heal_percent))
	hero_hp[player_id] = healed
	hero_max[player_id] = cap
	return healed


## Patch Up: another patch_up_heal_percent of max, capped. Adds no card.
func patch_up(player_id: int, max_hp: int, rules: RulesData) -> int:
	var cap: int = maxi(max_hp, 0)
	var current: int = cap
	if hero_hp.has(player_id):
		current = clampi(int(hero_hp[player_id]), 0, cap)
	var healed: int = mini(cap, current + RulesData.percent_hp(cap, rules.patch_up_heal_percent))
	hero_hp[player_id] = healed
	hero_max[player_id] = cap
	return healed


## Full HP at the start of a Night.
func begin_night() -> void:
	_clear_hp()


## Full HP at an endless checkpoint. The same clear as the start of a Night.
func checkpoint() -> void:
	_clear_hp()


func _clear_hp() -> void:
	hero_hp.clear()
	hero_max.clear()


## Campaign-slot text, players in id order: "id:hp:max,id:hp:max". Empty means full HP.
func save_text() -> String:
	var ids: Array[int] = []
	for player_id: int in hero_hp:
		ids.append(player_id)
	ids.sort()
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in ids:
		var max_hp: int = max_for(player_id)
		parts.append("%d:%d:%d" % [player_id, int(hero_hp[player_id]), max_hp])
	return ",".join(parts)


func load_text(text: String) -> void:
	hero_hp.clear()
	hero_max.clear()
	if text.is_empty():
		return
	for part: String in text.split(",", false):
		var bits: PackedStringArray = part.split(":")
		if bits.size() < 2 or not bits[0].is_valid_int() or not bits[1].is_valid_int():
			continue
		var player_id: int = bits[0].to_int()
		hero_hp[player_id] = bits[1].to_int()
		if bits.size() >= 3 and bits[2].is_valid_int():
			hero_max[player_id] = bits[2].to_int()


func to_save() -> Dictionary:
	return {"hero_hp": save_text()}


func apply_save(data: Dictionary) -> void:
	load_text(str(data.get("hero_hp", "")))
