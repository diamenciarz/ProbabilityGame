class_name BagDiceGrid
extends VBoxContainer
## A bag's dice, each as a 2 x 3 grid of its six face pictures (art guide 24.3,
## docs/ui/menus.md). A face picture is the d6 face file when it exists, else a
## cell with the symbols written on it. A die with no symbol faces (a pip die)
## shows its tokens in the same grid.

const COLUMNS: int = 3
const CELL: Vector2 = Vector2(52, 36)


## One row of grids for `bag`, in die order.
static func for_bag(bag: BagData) -> BagDiceGrid:
	var grid: BagDiceGrid = BagDiceGrid.new()
	grid.name = "Dice_" + String(bag.id)
	grid.add_theme_constant_override(&"separation", 6)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	grid.add_child(row)
	for i: int in bag.dice.size():
		row.add_child(die_grid(bag.dice[i], i))
	return grid


## The 2 x 3 grid of one die.
static func die_grid(die: DiceData, index: int = 0) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.name = "Die%d" % index
	g.columns = COLUMNS
	g.add_theme_constant_override(&"h_separation", 3)
	g.add_theme_constant_override(&"v_separation", 3)
	var labels: PackedStringArray = face_labels(die)
	for i: int in labels.size():
		g.add_child(_cell(die, i, labels[i]))
	return g


## One label per face: symbols written as `force x2, hook x1`, `blank`.
static func face_labels(die: DiceData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if not die.symbol_faces.is_empty():
		for f: Dictionary in die.symbol_faces:
			out.append(face_text(f))
	else:
		out.append_array(die.faces)
	return out


static func face_text(face: Dictionary) -> String:
	if face.is_empty() or DiceData.is_blank_face(face):
		return "blank"
	var keys: Array = face.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return _order(str(a)) < _order(str(b)))
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		parts.append("%s x%d" % [str(k), int(face[k])])
	return ", ".join(parts)


## The d6 face file name for a face: `force_1`, `force_1+hook_1`, `blank`.
static func face_file(face: Dictionary) -> String:
	if face.is_empty() or DiceData.is_blank_face(face):
		return "blank"
	var keys: Array = face.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return _order(str(a)) < _order(str(b)))
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		parts.append("%s_%d" % [str(k), int(face[k])])
	return "+".join(parts)


static func _order(symbol: String) -> int:
	return ["force", "motion", "ward", "spring", "hook", "fork", "poppet", "key"].find(symbol)


static func _cell(die: DiceData, index: int, text: String) -> Control:
	var cell: PanelContainer = PanelContainer.new()
	cell.name = "Face%d" % index
	cell.custom_minimum_size = CELL
	cell.tooltip_text = text
	var art: Texture2D = null
	if index < die.symbol_faces.size():
		art = AssetLookup.find(AssetLookup.DICE_FACE % ["d6", face_file(die.symbol_faces[index])]) as Texture2D
	if art != null:
		var pic: TextureRect = TextureRect.new()
		pic.texture = art
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.add_child(pic)
	else:
		var l: Label = UiKit.dim(_short(text))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(l)
	return cell


## A cell is small: `force x2` as `F2`, `force x1, hook x1` as `F1 Hk1`.
static func _short(text: String) -> String:
	if text == "blank":
		return "–"
	var out: PackedStringArray = PackedStringArray()
	for part: String in text.split(", "):
		var bits: PackedStringArray = part.split(" x")
		if bits.size() != 2:
			return text
		out.append("%s%s" % [bits[0].substr(0, 1).to_upper() if _order(bits[0]) < 4 else bits[0].substr(0, 2).capitalize(), bits[1]])
	return " ".join(out)
