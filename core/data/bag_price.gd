class_name BagPrice
extends RefCounted
## Prices a dice bag on the value budget (dice rules 3.1).
##
## A face costs the sum of its symbols' prices times their counts. A die alone
## in a bag costs the mean price of its faces that are not Blank, times the
## Blank factor 1 - 0.15 b - 0.25 b^2 (b = the share of Blank faces). A die in a
## bag of 2 or 3 also pays for welding: the sum over its bright faces f of
## P(f)^2 x price(f), where identical faces count as one f. A bag is legal when
## the sum of its dice prices is at most the per-bag budget.


## Price of one face entry such as {"force": 2}.
static func face_price(rules: RulesData, spec: Dictionary) -> float:
	var sum: float = 0.0
	for k: Variant in spec:
		var sd: SymbolData = rules.symbol(StringName(str(k)))
		if sd != null:
			sum += sd.price * float(int(spec[k]))
	return sum


## The share of the die's value a Blank-heavy die keeps.
static func blank_factor(die: DiceData) -> float:
	if die == null or die.faces.is_empty():
		return 0.0
	var b: float = float(die.blank_count()) / float(die.faces.size())
	return 1.0 - 0.15 * b - 0.25 * b * b


## Mean price of the die's faces that are not Blank, times the Blank factor.
static func mean_price(rules: RulesData, die: DiceData) -> float:
	if die == null or die.faces.is_empty():
		return 0.0
	var total: float = 0.0
	var n: int = 0
	for spec: Dictionary in die.faces:
		if Face.from_spec(spec).is_blank():
			continue
		total += face_price(rules, spec)
		n += 1
	if n == 0:
		return 0.0
	return total / float(n) * blank_factor(die)


## The welding term of one die in a bag of 2 or 3: sum of P(f)^2 x price(f)
## over its distinct bright faces.
static func weld_value(rules: RulesData, die: DiceData) -> float:
	if die == null or die.faces.is_empty():
		return 0.0
	var seen: Dictionary[String, int] = {}
	var price_of: Dictionary[String, float] = {}
	for spec: Dictionary in die.faces:
		var f: Face = Face.from_spec(spec)
		if not f.is_bright(rules.bright_count_min):
			continue
		var key: String = f.label()
		seen[key] = seen.get(key, 0) + 1
		price_of[key] = face_price(rules, spec)
	var sum: float = 0.0
	var size: float = float(die.faces.size())
	for key: String in seen:
		var p: float = float(seen[key]) / size
		sum += p * p * price_of[key]
	return sum


static func die_price(rules: RulesData, die: DiceData, bag_size: int) -> float:
	var v: float = mean_price(rules, die)
	if bag_size > 1:
		v += weld_value(rules, die)
	return v


static func price(rules: RulesData, dice: Array[DiceData]) -> float:
	var sum: float = 0.0
	for die: DiceData in dice:
		sum += die_price(rules, die, dice.size())
	return sum


static func legal(rules: RulesData, dice: Array[DiceData]) -> bool:
	if dice.is_empty() or dice.size() > rules.bag_max_dice:
		return false
	for die: DiceData in dice:
		if die == null or die.faces.size() != DiceData.FACE_COUNT or die.blank_count() > DiceData.MAX_BLANKS:
			return false
	return price(rules, dice) <= rules.bag_budget + 0.000001


## Seconds a bag of `count` dice waits after its last face is spent.
static func reload_seconds(rules: RulesData, count: int) -> float:
	var mult: float = 1.0
	var i: int = count - 1
	if i >= 0 and i < rules.bag_reload_multipliers.size():
		mult = rules.bag_reload_multipliers[i]
	elif rules.bag_reload_multipliers.size() > 0:
		mult = rules.bag_reload_multipliers[rules.bag_reload_multipliers.size() - 1]
	return rules.bag_reload_seconds * mult
