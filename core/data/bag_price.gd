class_name BagPrice
extends RefCounted
## Prices a dice bag from RulesData (docs/balance.md, Dice bags).
##
## A bag's price is the sum of its dice's weighted mean face prices, plus
## one Doubles/Jackpot term when the bag holds more than one die. A 1-die
## bag pays the mean only: it cannot roll Doubles. The bag is legal when
## that price is at most the per-bag budget.
##
## The Doubles term is the expected value of the Stars and the skipped
## cooldown, enumerated over the bag's weighted faces. 7.2 × Σ P(v)² is
## only a quick estimate of that term and is not used here. The budget
## applies to the sum, so one strong die spends the whole budget and extra
## dice have to share it.


class _Tally:
	var weight: int = 0
	var value: float = 0.0


static func face_price(rules: RulesData, token: String) -> float:
	var key: String = token.to_lower()
	for i: int in rules.face_price_tokens.size():
		if rules.face_price_tokens[i].to_lower() == key:
			return rules.face_price_values[i]
	return 0.0


## Weighted mean of one die's face prices. Empty weights weigh every face 1.
static func mean_price(rules: RulesData, die: DiceData) -> float:
	if die == null or die.faces.is_empty():
		return 0.0
	var total_w: int = 0
	var total: float = 0.0
	for i: int in die.faces.size():
		var w: int = _weight(die, i)
		total_w += w
		total += face_price(rules, die.faces[i]) * float(w)
	if total_w <= 0:
		return 0.0
	return total / float(total_w)


## Expected Stars and skipped cooldown from one roll of `dice`.
## `attunements` is per die, in the same order; a short list attunes the rest to nothing.
## Essence matches only within one element, the same rule as a live roll.
static func doubles_value(rules: RulesData, dice: Array[DiceData], attunements: Array[StringName]) -> float:
	if dice.size() < 2:
		return 0.0
	var tally: _Tally = _Tally.new()
	var counts: Dictionary[String, int] = {}
	_walk(rules, dice, attunements, 0, 1, counts, tally)
	if tally.weight <= 0:
		return 0.0
	return tally.value / float(tally.weight)


static func price(rules: RulesData, dice: Array[DiceData], attunements: Array[StringName]) -> float:
	var sum: float = 0.0
	for die: DiceData in dice:
		sum += mean_price(rules, die)
	if dice.size() > 1:
		sum += doubles_value(rules, dice, attunements)
	return sum


static func legal(rules: RulesData, dice: Array[DiceData], attunements: Array[StringName]) -> bool:
	if dice.is_empty() or dice.size() > rules.bag_max_dice:
		return false
	for die: DiceData in dice:
		if die == null or die.faces.is_empty():
			return false
	if _all_symbol_dice(dice):
		# A symbol die is priced by the bag generator's value model and legal by
		# its caps (`BagGenerator.legal_problems`), not by the pip face budget.
		return true
	return price(rules, dice, attunements) <= rules.bag_budget + 0.000001


static func _all_symbol_dice(dice: Array[DiceData]) -> bool:
	for die: DiceData in dice:
		if die.symbol_faces.size() != 6:
			return false
	return true


## Seconds a bag of `count` dice waits after its last face is spent.
static func reload_seconds(rules: RulesData, count: int) -> float:
	var mult: float = 1.0
	var i: int = count - 1
	if i >= 0 and i < rules.bag_reload_multipliers.size():
		mult = rules.bag_reload_multipliers[i]
	elif rules.bag_reload_multipliers.size() > 0:
		mult = rules.bag_reload_multipliers[rules.bag_reload_multipliers.size() - 1]
	return rules.bag_reload_seconds * mult


static func _weight(die: DiceData, index: int) -> int:
	if die.face_weights.is_empty():
		return 1
	if index >= die.face_weights.size():
		return 1
	return maxi(die.face_weights[index], 0)


static func _match_key(token: String, element: StringName, min_pips: int) -> String:
	var t: String = token.to_lower()
	if t == "x":
		return "e:" + String(element)
	if t.is_valid_int() and t.to_int() >= min_pips:
		return "p:%d" % t.to_int()
	return ""


static func _pay(rules: RulesData, best: int) -> float:
	var star: float = face_price(rules, "star")
	if best >= 3:
		return star * float(rules.jackpot_stars) + rules.doubles_reset_price
	if best == 2:
		return star * float(rules.doubles_stars)
	return 0.0


static func _walk(rules: RulesData, dice: Array[DiceData], attunements: Array[StringName], index: int, weight: int, counts: Dictionary[String, int], tally: _Tally) -> void:
	if index >= dice.size():
		var best: int = 0
		for key: String in counts:
			best = maxi(best, counts[key])
		tally.weight += weight
		tally.value += _pay(rules, best) * float(weight)
		return
	var die: DiceData = dice[index]
	if die == null or die.faces.is_empty():
		_walk(rules, dice, attunements, index + 1, weight, counts, tally)
		return
	var element: StringName = attunements[index] if index < attunements.size() else &""
	for i: int in die.faces.size():
		var w: int = _weight(die, i)
		if w <= 0:
			continue
		var key: String = _match_key(die.faces[i], element, rules.doubles_min_pips)
		if not key.is_empty():
			counts[key] = int(counts.get(key, 0)) + 1
		_walk(rules, dice, attunements, index + 1, weight * w, counts, tally)
		if not key.is_empty():
			var left: int = int(counts[key]) - 1
			if left <= 0:
				counts.erase(key)
			else:
				counts[key] = left
