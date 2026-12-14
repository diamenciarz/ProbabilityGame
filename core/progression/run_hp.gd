class_name RunHp
extends RefCounted
## Each hero's HP across the fights of one night, kept next to RunDeck. Heroes
## are keyed by player id. A hero with no entry starts at full HP, so a fresh
## night, a reset or an unseen hero all mean a full heal.

var _hp: Dictionary[int, int] = {}
var _max_hp: Dictionary[int, int] = {}


## Starting HP for the next fight, or -1 for full HP.
func start_hp(player_id: int) -> int:
	return _hp.get(player_id, -1)


## Takes a won fight's `Battle.result()["heroes"]` rows: records the HP each
## hero ended with (a Ghost has 0), then heals every hero.
func after_fight(hero_rows: Array, rules: RulesData) -> void:
	for row: Variant in hero_rows:
		var r: Dictionary = row as Dictionary
		var id: int = int(r["player"])
		_max_hp[id] = int(r["max_hp"])
		_hp[id] = maxi(0, int(r["end_hp"]))
	heal(rules.fight_heal_percent)


## Heals every known hero by `percent` of max HP, rounded up, capped at max.
func heal(percent: int) -> void:
	for id: int in _hp:
		var max_hp: int = _max_hp[id]
		_hp[id] = mini(max_hp, _hp[id] + (max_hp * percent + 99) / 100)


## Everyone back to full HP: a night start or an endless checkpoint.
func reset() -> void:
	_hp.clear()
	_max_hp.clear()


## Plain copy for the wire: `{"hp": {player: hp}, "max": {player: max}}`.
func to_dict() -> Dictionary:
	var hp: Dictionary = {}
	var max_hp: Dictionary = {}
	for id: int in _hp:
		hp[id] = _hp[id]
	for id: int in _max_hp:
		max_hp[id] = _max_hp[id]
	return {"hp": hp, "max": max_hp}


## Replaces every entry with `d` (from `to_dict`). Anything malformed is a full heal.
func from_dict(d: Dictionary) -> void:
	reset()
	var hp: Variant = d.get("hp", {})
	var max_hp: Variant = d.get("max", {})
	if not hp is Dictionary or not max_hp is Dictionary:
		return
	for k: Variant in hp:
		_hp[int(k)] = int((hp as Dictionary)[k])
	for k: Variant in max_hp:
		_max_hp[int(k)] = int((max_hp as Dictionary)[k])
