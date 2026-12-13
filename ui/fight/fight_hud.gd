class_name FightHud
extends Control
## The fight HUD (docs/ui/hud.md): hero panel, Bell bar, Gloam clapper icon,
## dice groups and Tray, the Move button, hand slots with cooldown rings,
## deck counters, the hint line and the resume countdown. It shows state
## and reports clicks; the fight screen turns clicks into commands.

signal slot_pressed(slot: int)
signal roll_pressed(group: StringName)
signal move_pressed()
signal face_pressed(uid: int, alt: bool)

const GROUP_KEYS: Dictionary[StringName, String] = {&"class_dice": "Q", &"satchel": "E"}

var hero_name: Label
var hero_hp: ProgressBar
var hero_hp_text: Label
var hero_extra: Label
var bell_dial: BellDial
var gloam_icon: GloamClapperIcon
var hint: Label
## Drawback lines for the card being aimed (Battle.aim_preview).
var drawback_box: VBoxContainer
## Hand slot under the pointer, or -1.
var hovered_slot: int = -1
var countdown: Label
var deck_label: Label
var move_button: Button
var slots: Array[SlotView] = []
var group_buttons: Dictionary[StringName, Button] = {}
var group_bars: Dictionary[StringName, ProgressBar] = {}
var tray_box: HBoxContainer
var tray_label: Label
var faces: Array[FaceView] = []
var _hint_until: float = 0.0
var _hint_sticky: String = ""
var _clock: float = 0.0


func build(battle: Battle, hero: Unit, codex: CodexIndex) -> void:
	name = "Hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: HeroState = hero.hero
	# Hero panel, top left.
	var hp_panel: PanelContainer = UiKit.panel()
	hp_panel.name = "HeroPanel"
	hp_panel.position = Vector2(24, 24)
	hp_panel.custom_minimum_size = Vector2(360, 0)
	add_child(hp_panel)
	var hv: VBoxContainer = UiKit.vbox(4)
	hp_panel.add_child(hv)
	hero_name = UiKit.header(h.class_data.display_name)
	hv.add_child(hero_name)
	hero_hp = ProgressBar.new()
	hero_hp.show_percentage = false
	hero_hp.custom_minimum_size = Vector2(320, 14)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = FightPalette.HEAL.darkened(0.2)
	hero_hp.add_theme_stylebox_override(&"fill", fill)
	hv.add_child(hero_hp)
	hero_hp_text = UiKit.label("")
	hv.add_child(hero_hp_text)
	hero_extra = UiKit.dim("")
	hv.add_child(hero_extra)
	# Bell bar, top centre, and the Gloam clapper beside it.
	bell_dial = BellDial.new()
	bell_dial.name = "BellDial"
	bell_dial.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bell_dial.position = Vector2(-180, 4)
	add_child(bell_dial)
	gloam_icon = GloamClapperIcon.new()
	gloam_icon.name = "GloamClapper"
	gloam_icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	gloam_icon.position = Vector2(176, 36)
	add_child(gloam_icon)
	# Controls help, top right.
	var help: Label = UiKit.dim("1-%d cards   Q / E dice   Shift Move   click a face to tap it\nRight-click cancels   Esc or P pauses" % h.hand.slots.size())
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.position = Vector2(-560, 24)
	help.size = Vector2(540, 60)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(help)
	# Dice groups and Move, bottom left.
	var left: VBoxContainer = UiKit.vbox(8)
	left.name = "DiceBar"
	left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left.position = Vector2(24, -430)
	left.custom_minimum_size = Vector2(250, 0)
	add_child(left)
	for gid: StringName in h.dice_group_ids():
		var dg: DiceGroupData = h.dice_group_data(gid)
		if dg == null:
			continue
		var b: Button = UiKit.button("", func() -> void: roll_pressed.emit(gid))
		b.name = "Roll_" + String(gid)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(330, 52)
		b.tooltip_text = _group_tooltip(dg)
		left.add_child(b)
		var bar: ProgressBar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(330, 8)
		bar.max_value = 1.0
		left.add_child(bar)
		group_buttons[gid] = b
		group_bars[gid] = bar
	move_button = UiKit.button("", func() -> void: move_pressed.emit())
	move_button.name = "MoveButton"
	move_button.focus_mode = Control.FOCUS_NONE
	move_button.custom_minimum_size = Vector2(330, 52)
	left.add_child(move_button)
	# Tray, beside the dice.
	var tray_col: VBoxContainer = UiKit.vbox(4)
	tray_col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tray_col.position = Vector2(24, -150)
	add_child(tray_col)
	tray_label = UiKit.dim("Tray")
	tray_col.add_child(tray_label)
	tray_box = UiKit.hbox(6)
	tray_box.name = "Tray"
	tray_col.add_child(tray_box)
	# Hand, bottom centre.
	var hand_row: HBoxContainer = UiKit.hbox(14)
	hand_row.name = "Hand"
	hand_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	var n: int = h.hand.slots.size()
	var w: float = n * 150.0 + (n - 1) * 14.0
	hand_row.position = Vector2(-w / 2.0 + 140.0, -230)
	add_child(hand_row)
	for i: int in n:
		var sv: SlotView = SlotView.new()
		sv.name = "Slot%d" % (i + 1)
		sv.slot = i
		sv.key_text = str(i + 1)
		sv.pressed.connect(func() -> void: slot_pressed.emit(i))
		sv.mouse_entered.connect(func() -> void: hovered_slot = i)
		sv.mouse_exited.connect(func() -> void:
			if hovered_slot == i:
				hovered_slot = -1)
		hand_row.add_child(sv)
		slots.append(sv)
	deck_label = UiKit.dim("")
	deck_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	deck_label.position = Vector2(-220, -120)
	deck_label.size = Vector2(200, 60)
	add_child(deck_label)
	# Hint line above the hand.
	hint = UiKit.label("")
	hint.name = "Hint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-600, -290)
	hint.size = Vector2(1200, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	drawback_box = UiKit.vbox(2)
	drawback_box.name = "DrawbackPreview"
	drawback_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	drawback_box.position = Vector2(-600, -380)
	drawback_box.size = Vector2(1200, 80)
	drawback_box.alignment = BoxContainer.ALIGNMENT_END
	drawback_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(drawback_box)
	countdown = UiKit.header("")
	countdown.name = "Countdown"
	countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	countdown.position = Vector2(-300, -40)
	countdown.size = Vector2(600, 80)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(countdown)
	_tooltips(h, codex)


func _group_tooltip(dg: DiceGroupData) -> String:
	var names: PackedStringArray = PackedStringArray()
	for d: DiceData in dg.dice:
		names.append(d.display_name if not d.display_name.is_empty() else String(d.id))
	return "%s: %s. Cooldown %s s." % [dg.display_name, ", ".join(names), str(dg.cooldown_seconds)]


var _codex: CodexIndex


func _tooltips(_h: HeroState, codex: CodexIndex) -> void:
	_codex = codex


## Tooltip text for a card: its description and the Codex rules lines.
func card_tooltip(card: CardData) -> String:
	if card == null:
		return "Empty slot: it draws when its cooldown ends."
	var lines: PackedStringArray = PackedStringArray([card.display_name])
	if not card.description.is_empty():
		lines.append(card.description)
	var e: CodexEntry = _codex.get_entry("card/" + card.id) if _codex != null else null
	if e != null:
		for line: String in e.rules:
			lines.append(line)
	else:
		lines.append("Cooldown %s s." % str(card.cooldown_seconds))
	return "\n".join(lines)


## Shows a hint. `seconds` > 0 makes it a passing message (an invalid
## target); otherwise it is the standing prompt for the current mode.
func say(text: String, seconds: float = 0.0) -> void:
	if seconds > 0.0:
		_hint_until = _clock + seconds
		hint.text = text
		hint.add_theme_color_override(&"font_color", FightPalette.HOSTILE)
	else:
		_hint_sticky = text
		if _clock >= _hint_until:
			hint.text = text
			hint.remove_theme_color_override(&"font_color")


## Updates every widget from the Battle.
## `preview` is the aimed card's preview, or null when nothing is aimed.
func update_from(session: FightSession, selected_slot: int, move_mode: bool, move_face: int, delta: float, preview: AimPreview = null) -> void:
	_clock += delta
	if _clock >= _hint_until and hint.text != _hint_sticky:
		hint.text = _hint_sticky
		hint.remove_theme_color_override(&"font_color")
	var b: Battle = session.battle
	var u: Unit = session.hero()
	var h: HeroState = u.hero
	var rate: float = float(b.rules.tick_rate)
	hero_hp.max_value = u.max_hp
	hero_hp.value = maxi(u.hp, 0)
	hero_hp_text.text = "HP %d / %d%s" % [maxi(u.hp, 0), u.max_hp, ("   Ward %d" % u.ward) if u.ward > 0 else ""]
	var extra: PackedStringArray = PackedStringArray()
	if h.class_data.gauge != null:
		extra.append("%s %d / %d" % [h.class_data.gauge.display_name, h.gauge, h.class_data.gauge.max_value])
	if h.downed:
		extra.append("Downed")
	hero_extra.text = "   ".join(extra)
	# Bell bar: remaining time over the Bell period.
	bell_dial.show_state(BellDial.fraction_for(b))
	# Dice groups.
	for gid: StringName in group_buttons:
		var g: GroupState = h.group(gid)
		var dg: DiceGroupData = h.dice_group_data(gid)
		var secs: float = float(g.remaining) / float(GroupState.SCALE) / rate
		var state: String = "READY" if g.is_ready() else "%.1f s" % secs
		group_buttons[gid].text = "%s  %s  [%s]" % [dg.display_name, state, GROUP_KEYS.get(gid, "")]
		group_buttons[gid].disabled = not g.is_ready()
		var total: float = maxf(dg.cooldown_seconds * rate * GroupState.SCALE, 1.0)
		group_bars[gid].value = 1.0 - clampf(float(g.remaining) / total, 0.0, 1.0)
	# Move.
	var mo: MoveOption = b.move_option(u)
	var mg: GroupState = h.group(&"move")
	var msecs: float = float(mg.remaining) / float(GroupState.SCALE) / rate
	move_button.text = "%s  %s  [Shift]" % [mo.display_name, "READY" if mg.is_ready() else "%.1f s" % msecs]
	move_button.tooltip_text = "%s\nCost: %s" % [mo.description, mo.cost_text]
	move_button.button_pressed = move_mode and move_face < 0
	# Tray.
	tray_label.text = "Tray %d / %d" % [h.tray.size(), h.tray_size]
	while faces.size() < h.tray.size():
		var fv: FaceView = FaceView.new()
		fv.name = "Face%d" % faces.size()
		fv.gui_input.connect(_on_face_input.bind(fv))
		tray_box.add_child(fv)
		faces.append(fv)
	var targeting: CardTargeting = b.card_targeting(u, selected_slot) if selected_slot >= 0 else null
	var spoil: Array[int] = []
	var jam_slot: int = -1
	var jam_secs: float = 0.0
	if preview != null:
		var sc: AimPreview.DrawbackCost = preview.cost_of(DrawbackData.Kind.SPOIL)
		if sc != null:
			spoil = sc.spoil_faces
		var jc: AimPreview.DrawbackCost = preview.cost_of(DrawbackData.Kind.JAM)
		if jc != null and not jc.free:
			jam_slot = jc.jam_slot
			jam_secs = jc.jam_seconds
	show_drawbacks(preview)
	for i: int in faces.size():
		var fv: FaceView = faces[i]
		fv.visible = i < h.tray.size()
		if not fv.visible:
			continue
		var f: Face = h.tray[i]
		var life: float = clampf(float(f.expires_tick - b.tick) / float(maxi(f.expires_tick - f.added_tick, 1)), 0.0, 1.0)
		var marked: bool = (targeting != null and targeting.fills.has(f)) or f.uid == move_face
		fv.show_face(f, life, marked, spoil.has(f.uid))
		fv.tooltip_text = _face_tooltip(f)
	# Hand.
	for i: int in slots.size():
		var g: GroupState = h.hand.clocks[i]
		var card: CardData = h.hand.slots[i]
		var secs: float = float(g.remaining) / float(GroupState.SCALE) / rate
		var full: float = 0.0
		if not g.is_ready():
			full = maxf(secs, 0.01)
			var last: CardData = h.hand.keepsake_of[i]
			if card != null:
				full = maxf(card.cooldown_seconds, secs)
			elif last != null:
				full = maxf(last.cooldown_seconds, secs)
		var frac: float = clampf(secs / full, 0.0, 1.0) if full > 0.0 else 0.0
		var playable: bool = card != null and g.is_ready()
		slots[i].show_state(card, h.hand.keepsake_of[i] != null, secs, frac, playable, i == selected_slot, jam_secs if i == jam_slot else 0.0)
		slots[i].tooltip_text = card_tooltip(card if card != null else h.hand.keepsake_of[i])
	deck_label.text = "Deck %d   Discard %d" % [h.hand.pile.size(), h.hand.discard.size()]
	# Resume countdown (the core holds the clock until it runs out).
	if b.clock.paused and b.resume_countdown > 0:
		countdown.text = "Resuming in %.1f s" % (float(b.resume_countdown) / rate)
	elif b.clock.paused:
		countdown.text = "Paused"
	else:
		countdown.text = ""


func _face_tooltip(f: Face) -> String:
	match f.kind:
		Face.Kind.MOTION:
			return "Motion: click, then pick a hex to Move at once (no cooldown, no other cost). Fills [M] sockets."
		Face.Kind.WARD:
			return "Ward: click to tap for Ward until the next Bell. Fills [W] sockets."
		Face.Kind.STAR:
			return "Star: click to tap as Ward, right-click to Move with it. Fills any socket."
		Face.Kind.ESSENCE:
			return "%s Essence: fills [E] sockets." % String(f.element).capitalize()
		Face.Kind.PIPS:
			return "%d pips: fills [P] sockets." % f.pips
	return f.label()


func _on_face_input(event: InputEvent, fv: FaceView) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
		face_pressed.emit(fv.uid, mb.button_index == MOUSE_BUTTON_RIGHT)
		accept_event()


## One line per drawback of the previewed card, with its keyword icon: red
## when it would cost something now, green when it would cost nothing.
func show_drawbacks(preview: AimPreview) -> void:
	var lines: Array[AimPreview.DrawbackCost] = []
	if preview != null:
		lines = preview.drawbacks
	var key: String = str(preview.reflected_damage) if preview != null else ""
	for c: AimPreview.DrawbackCost in lines:
		key += "%s|%s;" % [c.text, c.free]
	if drawback_box.get_meta(&"key", "") == key:
		return
	drawback_box.set_meta(&"key", key)
	for n: Node in drawback_box.get_children():
		drawback_box.remove_child(n)
		n.queue_free()
	if preview != null and preview.reflected_damage > 0:
		var g: Label = UiKit.label("Guard: you take %d back." % preview.reflected_damage)
		g.name = "GuardReflect"
		g.add_theme_color_override(&"font_color", FightPalette.HOSTILE.lightened(0.2))
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		drawback_box.add_child(g)
	for c: AimPreview.DrawbackCost in lines:
		var row: HBoxContainer = UiKit.hbox(8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var word: String = String(DrawbackData.Kind.keys()[c.data.kind]).to_lower()
		var tex: Texture2D = AssetLookup.hud("drawback_icon_" + word)
		if tex != null:
			var icon: TextureRect = TextureRect.new()
			icon.texture = tex
			icon.custom_minimum_size = Vector2(32, 32)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		var l: Label = UiKit.label(c.text)
		l.name = "Drawback_" + word
		l.add_theme_color_override(&"font_color", FightPalette.HEAL if c.free else FightPalette.HOSTILE.lightened(0.2))
		row.add_child(l)
		drawback_box.add_child(row)


## Old Gloam's clapper icon. Hidden unless that boss is alive, off the screen, and a phase exists.
func show_gloam(alive: bool, on_screen: bool, phase: GloamPhase) -> void:
	if gloam_icon != null:
		gloam_icon.apply(alive, on_screen, phase)


## The draw pop on slot `i`.
func pop_slot(i: int) -> void:
	if i >= 0 and i < slots.size():
		slots[i].pop()
