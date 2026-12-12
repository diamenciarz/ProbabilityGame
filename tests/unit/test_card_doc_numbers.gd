extends GutTest
## Card numbers quoted in docs/classes/*.md match data/cards/*.tres.
## Each class card entry is checked for cooldown, base damage ("N damage" or
## "N + hexes") and bold drawbacks. The signature table's base effect and the
## starter-filler table (Heavy Swing, Brass Hound, and the other placeholders)
## are checked the same way. "N + hexes" in a card's own text must be that
## card's damage, so the line the player reads stays on the data.


class QuotedDrawback:
	var kind: DrawbackData.Kind = DrawbackData.Kind.SPOIL
	var amount: int = 0
	var has_amount: bool = false
	var label: String = ""


var _cards: Dictionary[String, CardData] = {}
var _cooldown_rx: RegEx
var _bold_rx: RegEx
var _word_rx: RegEx


func before_all() -> void:
	_cooldown_rx = _compile("\\((Arts|Rites|Calls), (\\d+(?:\\.\\d+)?) s\\b")
	_bold_rx = _compile("\\*\\*(Spoil|Jam|Enrage|Recoil|Exhaust|Corruption|Kick)(?:\\s+\\+?(\\d+))?\\.?\\*\\*")
	_word_rx = _compile("\\b(Spoil|Jam|Enrage|Recoil|Exhaust|Corruption|Kick)(?:\\s+\\+?(\\d+))?\\b")
	for file_name: String in DirAccess.get_files_at("res://data/cards"):
		if not file_name.ends_with(".tres"):
			continue
		var card: CardData = load("res://data/cards/%s" % file_name) as CardData
		if card == null:
			continue
		_cards[card.display_name] = card


func test_class_docs_match_card_data() -> void:
	var seen: PackedStringArray = PackedStringArray()
	var count: int = 0
	for path: String in _class_doc_paths():
		var text: String = FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			if _cooldown_rx.search(line) == null:
				continue
			var card_name: String = _card_name(line)
			var card: CardData = _card_named(card_name)
			assert_not_null(card, "%s names %s" % [path, card_name])
			if card == null:
				continue
			var cooldown: float = float(_cooldown_rx.search(line).get_string(2))
			assert_almost_eq(card.cooldown_seconds, cooldown, 0.001, card_name)
			_assert_damage(card, line, card_name)
			_assert_drawbacks(card, _quoted(_bold_rx, line), card_name)
			seen.append(card_name)
			count += 1
	assert_gte(count, 30, "class card entries")
	for required: String in ["Arc the Wick", "Grasp of the Deep", "Bowl"]:
		assert_true(seen.has(required), required)


func test_signature_table_matches_card_data() -> void:
	var seen: PackedStringArray = PackedStringArray()
	var rows: int = 0
	var in_table: bool = false
	var text: String = FileAccess.get_file_as_string("res://docs/rules/core-rules.md")
	for line: String in text.split("\n"):
		if line.begins_with("| Class | Card |") and line.contains("| Drawback |"):
			in_table = true
			continue
		if not in_table:
			continue
		if not line.begins_with("|"):
			break
		var cols: PackedStringArray = line.split("|")
		if cols.size() < 9 or cols[2].strip_edges().begins_with("---"):
			continue
		var card_name: String = cols[2].strip_edges()
		var card: CardData = _card_named(card_name)
		assert_not_null(card, card_name)
		if card == null:
			continue
		assert_almost_eq(card.cooldown_seconds, float(cols[4].strip_edges()), 0.001, card_name)
		_assert_damage(card, cols[6], card_name)
		seen.append(card_name)
		rows += 1
	assert_gt(rows, 25, "signature rows")
	for required: String in ["Arc the Wick", "Grasp of the Deep", "Bowl"]:
		assert_true(seen.has(required), required)


func test_placeholder_table_matches_card_data() -> void:
	var seen: PackedStringArray = PackedStringArray()
	var rows: int = 0
	var in_table: bool = false
	var text: String = FileAccess.get_file_as_string("res://docs/rules/core-rules.md")
	for line: String in text.split("\n"):
		if line.begins_with("| Placeholder |"):
			in_table = true
			continue
		if not in_table:
			continue
		if not line.begins_with("|"):
			break
		var cols: PackedStringArray = line.split("|")
		if cols.size() < 6 or cols[1].strip_edges().begins_with("---"):
			continue
		var card_name: String = cols[1].strip_edges()
		var card: CardData = _card_named(card_name)
		assert_not_null(card, card_name)
		if card == null:
			continue
		assert_almost_eq(card.cooldown_seconds, float(cols[4].strip_edges()), 0.001, card_name)
		var effect: String = cols[5]
		_assert_damage(card, effect, card_name)
		_assert_drawbacks(card, _quoted(_word_rx, effect), card_name)
		seen.append(card_name)
		rows += 1
	assert_gte(rows, 9, "placeholder rows")
	for required: String in ["Heavy Swing", "Brass Hound"]:
		assert_true(seen.has(required), required)


func test_player_facing_plus_hexes_matches_damage() -> void:
	var found: int = 0
	for card_name: String in _cards:
		var card: CardData = _cards[card_name]
		for n: int in _hex_numbers(card.description):
			found += 1
			assert_true(_damage_amounts(card).has(n), "%s says %d + hexes" % [card_name, n])
			assert_string_contains(card.description, "%d + hexes" % n)
	assert_gt(found, 0, "a card tells the player N + hexes")


func _compile(pattern: String) -> RegEx:
	var rx := RegEx.new()
	var err: Error = rx.compile(pattern)
	assert_eq(err, OK, pattern)
	return rx


func _class_doc_paths() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for file_name: String in DirAccess.get_files_at("res://docs/classes"):
		if file_name.ends_with(".md"):
			out.append("res://docs/classes/%s" % file_name)
	out.sort()
	return out


func _card_named(card_name: String) -> CardData:
	if not _cards.has(card_name):
		return null
	return _cards[card_name]


func _card_name(line: String) -> String:
	var m: RegExMatch = _cooldown_rx.search(line)
	var head: String = line.substr(0, m.get_start()).replace("*", "")
	var colon: int = head.rfind(":")
	var comma: int = head.rfind(",")
	var cut: int = colon if colon > comma else comma
	if cut >= 0:
		head = head.substr(cut + 1)
	return head.strip_edges()


func _damage_amounts(card: CardData) -> Array[int]:
	var out: Array[int] = []
	for effect: EffectData in card.effects:
		if effect.kind == EffectData.Kind.DAMAGE:
			out.append(effect.amount)
	return out


func _assert_damage(card: CardData, text: String, where: String) -> void:
	for amount: int in _damage_amounts(card):
		var as_damage: String = "%d damage" % amount
		var as_hexes: String = "%d + hexes" % amount
		var quoted: bool = _has_phrase(text, as_damage) or _has_phrase(text, as_hexes)
		assert_true(quoted, "%s should quote '%s' or '%s'" % [where, as_damage, as_hexes])
	for n: int in _hex_numbers(text):
		assert_true(_damage_amounts(card).has(n), "%s quotes %d + hexes" % [where, n])
		assert_string_contains(card.description, "%d + hexes" % n)


func _quoted(rx: RegEx, text: String) -> Array[QuotedDrawback]:
	var out: Array[QuotedDrawback] = []
	var matches: Array = rx.search_all(text)
	for m: RegExMatch in matches:
		var q := QuotedDrawback.new()
		q.label = m.get_string(1)
		q.kind = _kind_of(q.label)
		var amount_text: String = m.get_string(2)
		q.has_amount = amount_text != ""
		if q.has_amount:
			q.amount = int(amount_text)
		out.append(q)
	return out


func _kind_of(label: String) -> DrawbackData.Kind:
	match label:
		"Spoil":
			return DrawbackData.Kind.SPOIL
		"Jam":
			return DrawbackData.Kind.JAM
		"Enrage":
			return DrawbackData.Kind.ENRAGE
		"Recoil":
			return DrawbackData.Kind.RECOIL
		"Exhaust":
			return DrawbackData.Kind.EXHAUST
		"Corruption":
			return DrawbackData.Kind.CORRUPTION
		"Kick":
			return DrawbackData.Kind.KICK
		_:
			return DrawbackData.Kind.SPOIL


func _assert_drawbacks(card: CardData, quoted: Array[QuotedDrawback], where: String) -> void:
	if quoted.size() == 1 and quoted[0].kind == DrawbackData.Kind.RECOIL and _coin_recoil(card) >= 0:
		assert_eq(card.drawbacks.size(), 0, "%s: Recoil is the coin toss" % where)
		assert_true(quoted[0].has_amount, where)
		assert_eq(_coin_recoil(card), quoted[0].amount, "%s tails Recoil" % where)
		return
	assert_eq(quoted.size(), card.drawbacks.size(), "%s drawback count" % where)
	var used: Array[bool] = []
	used.resize(card.drawbacks.size())
	used.fill(false)
	for q: QuotedDrawback in quoted:
		var shown: String = q.label
		if q.has_amount:
			shown = "%s %d" % [q.label, q.amount]
		var found: bool = false
		for i: int in card.drawbacks.size():
			if used[i]:
				continue
			var drawback: DrawbackData = card.drawbacks[i]
			if drawback.kind != q.kind:
				continue
			if q.has_amount and drawback.amount != q.amount:
				continue
			used[i] = true
			found = true
			break
		assert_true(found, "%s missing %s" % [where, shown])


func _coin_recoil(card: CardData) -> int:
	for effect: EffectData in card.effects:
		if effect.kind == EffectData.Kind.DOUBLE_OR_NOTHING:
			return effect.value
	return -1


func _has_phrase(text: String, phrase: String) -> bool:
	var at: int = 0
	var found: int = text.find(phrase, at)
	while found >= 0:
		if found == 0 or not _is_digit(text.unicode_at(found - 1)):
			return true
		at = found + 1
		found = text.find(phrase, at)
	return false


func _hex_numbers(text: String) -> Array[int]:
	var out: Array[int] = []
	var needle: String = " + hexes"
	var at: int = 0
	var found: int = text.find(needle, at)
	while found >= 0:
		var start: int = found
		while start > 0 and _is_digit(text.unicode_at(start - 1)):
			start -= 1
		if start < found:
			out.append(int(text.substr(start, found - start)))
		at = found + needle.length()
		found = text.find(needle, at)
	return out


func _is_digit(code: int) -> bool:
	return code >= 48 and code <= 57
