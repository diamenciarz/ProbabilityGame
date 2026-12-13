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


## Patch Up: the reward pick's alternative to a card.
func patch_up(rules: RulesData) -> void:
	heal(rules.patch_up_heal_percent)


## Heals every known hero by `percent` of max HP, rounded up, capped at max.
func heal(percent: int) -> void:
	for id: int in _hp:
		var max_hp: int = _max_hp[id]
		_hp[id] = mini(max_hp, _hp[id] + (max_hp * percent + 99) / 100)


## Everyone back to full HP: a night start or an endless checkpoint.
func reset() -> void:
	_hp.clear()
	_max_hp.clear()
