class_name FightHud
extends Control
## The fight HUD (docs/ui/hud.md, docs/design/ui-table.md): hero panel,
## Bell bar, Gloam clapper icon, and a flat tabletop along the bottom.
## The card hand sits on the table. Each dice group has its own tray
## beside the cards. The Tray of rolled faces sits between them. It shows
## state and reports clicks; the fight screen turns clicks into commands.

signal slot_pressed(slot: int)
signal roll_pressed(group: StringName)
signal move_pressed()
signal face_pressed(uid: int, alt: bool)
## A presentation sound: "dice_tumble" when a tray starts, "dice_land" when it stops.
signal presentation_sfx(file: String)

const CARD_W: float = 120.0
const CARD_H: float = 168.0
const DIE_PX: float = 48.0
const FACE_PX: float = 48.0
const GAP: float = 8.0

## One dice group on the table, in tray order.
class DiceTray extends RefCounted:
	var id: StringName = &""
	var root: VBoxContainer
	var dice_row: HBoxContainer
	var dice: Array[DieView] = []
	var button: Button
	var bar: ProgressBar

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
## False (reduced motion) holds the Answer edge glow on hand cards steady.
var glow_pulse: bool = true
var group_buttons: Dictionary[StringName, Button] = {}
var group_bars: Dictionary[StringName, ProgressBar] = {}
var tray_box: HBoxContainer
var tray_label: Label
var faces: Array[FaceView] = []
var table: Control
var table_row: HBoxContainer
var dice_column: VBoxContainer
var face_column: VBoxContainer
var hand_column: VBoxContainer
var trays: Array[DiceTray] = []
var _config: TableUiConfig
var _ui_scale: float = 1.0
var _reserved_faces: int = 6
var _hint_until: float = 0.0
var _hint_sticky: String = ""
var _clock: float = 0.0
## The drawn sockets above the selected card (art guide section 31).
var socket_rail: SocketRail
## Uid of the Tray face under the pointer, or -1. It lights the sockets that read it.
var hovered_face: int = -1
## Socket states now, one per socket of the selected card (empty when none is selected).
var socket_states: Array[String] = []
## "fill" or "reject", one per socket sound played (tests read it).
var socket_sounds: Array[String] = []
var _reject_until: float = 0.0
var _socket_player: AudioStreamPlayer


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
	# Controls help, top right, clear of the Bell bar.
	var dice_keys: String = "" if battle.rules.auto_roll_dice else "Bags %s   " % dice_key_list()
	var class_keys: String = "" if battle.rules.auto_roll_dice else "   %s class dice" % UiInput.short_key(UiInput.CLASS_DICE_ACTION)
	var help: Label = UiKit.dim("%sCards %s%s   Shift Move   click a face for its basic use\nRight-click or Esc cancels   Esc or P pauses" % [dice_keys, card_key_list(), class_keys])
	help.name = "HelpKeys"
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -420.0
	help.offset_top = 16.0
	help.offset_right = -16.0
	help.offset_bottom = 76.0
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(help)
	_config = TableUiConfig.load_default()
	_reserved_faces = h.tray_size
	# Tabletop, bottom band. Anchors are finished in _fit_table.
	table = Control.new()
	table.name = "Table"
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(table)
	var surface := TableTop.new()
	surface.name = "TableSurface"
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table.add_child(surface)
	var margin := MarginContainer.new()
	margin.name = "TableMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	table.add_child(margin)
	table_row = UiKit.hbox(12)
	table_row.name = "TableRow"
	table_row.alignment = BoxContainer.ALIGNMENT_CENTER
	table_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(table_row)
	dice_column = UiKit.vbox(6)
	dice_column.name = "DiceColumn"
	dice_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_row.add_child(dice_column)
	var tray_row: HBoxContainer = UiKit.hbox(8)
	tray_row.name = "DiceTrays"
	tray_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dice_column.add_child(tray_row)
	for gid: StringName in h.dice_group_ids():
		var dg: DiceGroupData = h.dice_group_data(gid)
		if dg == null:
			continue
		var group_id: StringName = gid
		var tray := DiceTray.new()
		tray.id = group_id
		tray.root = UiKit.vbox(4)
		tray.root.name = "DiceTray_%s" % String(group_id)
		tray.root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray_row.add_child(tray.root)
		var b: Button = UiKit.button("", func() -> void: roll_pressed.emit(group_id))
		b.name = "Roll_" + String(group_id)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.tooltip_text = _group_tooltip(dg, battle.rules, h.is_bag(group_id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tray.root.add_child(b)
		tray.button = b
		tray.dice_row = UiKit.hbox(4)
		tray.dice_row.name = "Dice"
		tray.dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
		tray.dice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray.root.add_child(tray.dice_row)
		for die_i: int in dg.dice.size():
			var dv := DieView.new()
			dv.name = "Die%d" % die_i
			dv.category = AssetLookup.dice_category(dg.dice[die_i])
			tray.dice_row.add_child(dv)
			tray.dice.append(dv)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tray.root.add_child(bar)
		tray.bar = bar
		group_buttons[group_id] = b
		group_bars[group_id] = bar
		trays.append(tray)
	move_button = UiKit.button("", func() -> void: move_pressed.emit())
	move_button.name = "MoveButton"
	move_button.focus_mode = Control.FOCUS_NONE
	move_button.custom_minimum_size = Vector2(0, 40)
	move_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_column.add_child(move_button)
	# Rolled faces, on the table between the dice and the cards.
	face_column = UiKit.vbox(4)
	face_column.name = "FaceColumn"
	face_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_row.add_child(face_column)
	tray_label = UiKit.dim("Tray")
	face_column.add_child(tray_label)
	tray_box = UiKit.hbox(4)
	tray_box.name = "Tray"
	tray_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_column.add_child(tray_box)
	# Hand, on the table.
	hand_column = UiKit.vbox(4)
	hand_column.name = "HandColumn"
	hand_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_row.add_child(hand_column)
	var hand_row: HBoxContainer = UiKit.hbox(8)
	hand_row.name = "Hand"
	hand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_column.add_child(hand_row)
	var n: int = h.hand.slots.size()
	for i: int in n:
		var slot_i: int = i
		var sv: SlotView = SlotView.new()
		sv.name = "Slot%d" % (slot_i + 1)
		sv.slot = slot_i
		sv.key_text = UiInput.short_key(UiInput.hand_action(slot_i))
		sv.pressed.connect(func() -> void: slot_pressed.emit(slot_i))
		sv.mouse_entered.connect(func() -> void: hovered_slot = slot_i)
		sv.mouse_exited.connect(func() -> void:
			if hovered_slot == slot_i:
				hovered_slot = -1)
		hand_row.add_child(sv)
		slots.append(sv)
	deck_label = UiKit.dim("")
	deck_label.custom_minimum_size = Vector2(88, 36)
	deck_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hand_row.add_child(deck_label)
	# Hint line and drawback lines sit just above the table.
	hint = UiKit.label("")
	hint.name = "Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	drawback_box = UiKit.vbox(2)
	drawback_box.name = "DrawbackPreview"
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
	socket_rail = SocketRail.new()
	add_child(socket_rail)
	_socket_player = AudioStreamPlayer.new()
	_socket_player.name = "SocketSfx"
	add_child(_socket_player)
	_tooltips(h, codex)


func _group_tooltip(dg: DiceGroupData, rules: RulesData, bag: bool) -> String:
	var names: PackedStringArray = PackedStringArray()
	for d: DiceData in dg.dice:
		names.append(d.display_name if not d.display_name.is_empty() else String(d.id))
	var secs: float = BagPrice.reload_seconds(rules, dg.dice.size()) if bag else dg.cooldown_seconds
	var word: String = "Reload" if bag else "Cooldown"
	return "%s: %s. %s %s s." % [dg.display_name, ", ".join(names), word, str(secs)]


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
	# Countdowns show real seconds at the current game speed.
	var rate: float = float(b.rules.tick_rate) * b.effective_speed_percent() / float(GameSpeed.FULL)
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
	_advance_tumble(delta)
	# Dice groups, in tray order. Key 1 is the first tray.
	for i: int in trays.size():
		var tray: DiceTray = trays[i]
		var gid: StringName = tray.id
		var g: GroupState = h.group(gid)
		var dg: DiceGroupData = h.dice_group_data(gid)
		var secs: float = float(g.remaining) / float(GroupState.SCALE) / rate
		if b.rules.auto_roll_dice:
			# Dice roll themselves: the row is a readout, not a button.
			var auto_state: String = "HOLD" if g.holding else "rolls in %.1f s" % secs
			tray.button.text = "%s  %s" % [dg.display_name, auto_state]
			tray.button.disabled = true
		else:
			var state: String = "READY" if g.is_ready() else ("HOLD" if g.holding else "%.1f s" % secs)
			var key: String = _tray_key(h, gid)
			tray.button.text = "%s  %s  [%s]" % [dg.display_name, state, key]
			tray.button.disabled = not g.is_ready()
		var total_secs: float = BagPrice.reload_seconds(b.rules, dg.dice.size()) if h.is_bag(gid) else dg.cooldown_seconds
		var total: float = maxf(total_secs * float(b.rules.tick_rate) * GroupState.SCALE, 1.0)
		tray.bar.value = 0.0 if g.holding else 1.0 - clampf(float(g.remaining) / total, 0.0, 1.0)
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
		fv.custom_minimum_size = Vector2(_face_px(), _face_px())
		fv.gui_input.connect(_on_face_input.bind(fv))
		fv.mouse_entered.connect(func() -> void: hovered_face = fv.uid)
		fv.mouse_exited.connect(func() -> void:
			if hovered_face == fv.uid:
				hovered_face = -1)
		tray_box.add_child(fv)
		faces.append(fv)
	var targeting: CardTargeting = b.card_targeting(u, selected_slot) if selected_slot >= 0 else null
	show_drawbacks(preview)
	_update_sockets(b, u, selected_slot)
	for i: int in faces.size():
		var fv: FaceView = faces[i]
		fv.visible = i < h.tray.size()
		if not fv.visible:
			continue
		var f: Face = h.tray[i]
		var life: float = clampf(float(f.expires_tick - b.tick) / float(maxi(f.expires_tick - f.added_tick, 1)), 0.0, 1.0)
		var marked: bool = (targeting != null and targeting.fills.has(f)) or f.uid == move_face
		fv.show_face(f, life, marked)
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
		var key_text: String = UiInput.short_key(UiInput.hand_action(i))
		if slots[i].key_text != key_text:
			slots[i].key_text = key_text
			slots[i].queue_redraw()
		slots[i].show_state(card, h.hand.keepsake_of[i] != null, secs, frac, playable, i == selected_slot)
		# Answer glow: ready cards that would hit, move or shield a telegraphed hex.
		slots[i].set_glow_pulse(glow_pulse)
		slots[i].set_answer_glow(playable and b.answer_eligible(u, card))
		slots[i].set_blanks_waiting(b.blanks_to_reroll(u, card) if card != null else -1)
		slots[i].tooltip_text = card_tooltip(card if card != null else h.hand.keepsake_of[i])
	deck_label.text = "Deck %d   Discard %d" % [h.hand.pile.size(), h.hand.discard.size()]
	# Resume countdown (the core holds the clock until it runs out).
	if b.clock.paused and b.resume_countdown > 0:
		countdown.text = "Resuming in %.1f s" % (float(b.resume_countdown) / rate)
	elif b.clock.paused:
		countdown.text = "Paused"
	else:
		countdown.text = ""


const BASIC_USE_TEXT: Dictionary[StringName, String] = {
	&"force": "Force: click to Charge your next card (+1 per Force, up to +3). Fills [F] sockets.",
	&"motion": "Motion: click, then pick a hex to Move at once (no cooldown, no other cost). Fills [M] sockets.",
	&"ward": "Ward: click to Cover for 2 Ward per Ward. Fills [W] sockets.",
	&"spring": "Spring: click to wind your locked slot with the most time left, right-click to wind the Move (1 s per Spring). Fills [S] sockets.",
	&"hook": "Hook: click to Haul the nearest monster within 3 one hex towards you. Fills the rare slot.",
	&"fork": "Fork: click to Spark 1 damage to the nearest monster within 2. Fills the rare slot.",
	&"poppet": "Poppet: click to give the hero with the least HP within 4 3 Ward. Fills the rare slot.",
	&"key": "Skeleton Key: click to Pick the guards of the nearest guarded monster within 3. Fills the rare slot.",
}

## The socket kind's art type (AssetLookup.socket_type_name), or "" for a kind
## with no art.
static func socket_art_type(kind: SocketData.Kind) -> String:
	match kind:
		SocketData.Kind.FORCE:
			return "force"
		SocketData.Kind.SPRING:
			return "spring"
		SocketData.Kind.MOTION:
			return "motion"
		SocketData.Kind.WARD:
			return "ward"
		SocketData.Kind.ANY:
			return "any"
		SocketData.Kind.RARE:
			return "rare"
	return ""


## Draws the selected card's sockets from the battle state: filled from the
## host's socketed faces, valid or invalid from the Tray face under the pointer
## (or for 0.3 s after a refused key), else empty. Reads state only.
func _update_sockets(b: Battle, u: Unit, selected_slot: int) -> void:
	var h: HeroState = u.hero
	var card: CardData = null
	if selected_slot >= 0 and selected_slot < h.hand.slots.size():
		card = h.hand.slots[selected_slot]
	socket_states.clear()
	if card == null or card.sockets.is_empty() or selected_slot >= slots.size():
		socket_rail.hide_rail()
		return
	var hover: Face = h.find_face(hovered_face) if hovered_face >= 0 else null
	var held: bool = h.socket_slot == selected_slot
	var open: Array[SocketRail.Entry] = []
	var needs: Array[SocketRail.Entry] = []
	for i: int in card.sockets.size():
		var s: SocketData = card.sockets[i]
		var e: SocketRail.Entry = SocketRail.Entry.new()
		e.index = i
		e.type = socket_art_type(s.kind)
		e.needs = s.required
		var f: Face = h.socketed[i] if held and i < h.socketed.size() else null
		if f != null:
			e.state = "filled"
			e.face_token = f.label()
		elif _clock < _reject_until:
			e.state = "invalid"
		elif hover != null:
			e.state = "valid" if b._cards._face_fits(hover, s) else "invalid"
		socket_states.append(e.state)
		if s.required:
			needs.append(e)
		else:
			open.append(e)
	var order: Array[SocketRail.Entry] = needs + open
	var rect: Rect2 = slots[selected_slot].get_global_rect()
	var ok: bool = socket_rail.show_entries(order, rect.size.x)
	if ok:
		socket_rail.position = Vector2(rect.position.x + (rect.size.x - socket_rail.size.x) / 2.0, rect.position.y - SocketRail.RAIL_H + 8.0) - global_position


## True while the socket row is drawn. False means a socket's art is missing and
## the caller should say it in text.
func sockets_drawn() -> bool:
	return socket_rail != null and socket_rail.drawn


## A face went into socket `index` of the selected card (the FACE_SOCKETED
## event): the fill effect and click.
func socket_filled(index: int) -> void:
	socket_rail.play_fill_effect(index)
	_play_socket_sound("fill", AssetLookup.socket_fill_sfx())


## A dice key added nothing: the knock, and the open sockets show invalid for 0.3 s.
func socket_rejected() -> void:
	_reject_until = _clock + 0.3
	_play_socket_sound("reject", AssetLookup.socket_reject_sfx())


func _play_socket_sound(kind: String, stream: AudioStream) -> void:
	if stream == null:
		return
	socket_sounds.append(kind)
	_socket_player.stream = stream
	_socket_player.play()


func _face_tooltip(f: Face) -> String:
	var lines: PackedStringArray = PackedStringArray([f.text()])
	for k: StringName in Face.ALL:
		if f.has(k):
			lines.append(BASIC_USE_TEXT.get(k, ""))
	return "\n".join(lines)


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


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_table()


## Sizes the table band and everything on it so the columns do not overlap
## from 1280×720 up to 4K. Call after forcing `size` in a test.
func layout_for(viewport: Vector2) -> void:
	size = viewport
	_fit_table()


func _tray_key(h: HeroState, gid: StringName) -> String:
	if gid == ClassData.CLASS_DICE_GROUP:
		return UiInput.short_key(UiInput.CLASS_DICE_ACTION)
	var belt: int = h.bag_ids().find(gid)
	if belt >= 0 and belt < UiInput.DICE_HOTKEY_COUNT:
		return UiInput.short_key(UiInput.dice_action(belt))
	return ""


func dice_key_list() -> String:
	var n: int = UiInput.DICE_HOTKEY_COUNT
	if not trays.is_empty():
		var bags: int = 0
		for tray: DiceTray in trays:
			if tray.id != ClassData.CLASS_DICE_GROUP:
				bags += 1
		n = mini(maxi(bags, 1), UiInput.DICE_HOTKEY_COUNT)
	if n >= UiInput.DICE_HOTKEY_COUNT:
		return "%s-%s" % [UiInput.short_key(UiInput.dice_action(0)), UiInput.short_key(UiInput.dice_action(n - 1))]
	var parts: PackedStringArray = PackedStringArray()
	for i: int in n:
		parts.append(UiInput.short_key(UiInput.dice_action(i)))
	return ", ".join(parts)


func card_key_list() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var n: int = slots.size() if not slots.is_empty() else UiInput.CARD_KEYS.size()
	for i: int in n:
		parts.append(UiInput.short_key(UiInput.hand_action(i)))
	return " ".join(parts)


## Plays a tumble for `group` that lands on `labels`, the faces the sim
## already rolled (the DICE_ROLLED detail, which on a client is the host's
## roll). Does not read or write the battle.
func start_roll(group: StringName, labels: PackedStringArray) -> void:
	var tray: DiceTray = _tray(group)
	if tray == null or _config == null:
		return
	var seconds: float = _config.tumble_seconds
	var count: int = mini(labels.size(), tray.dice.size())
	for i: int in count:
		tray.dice[i].begin_tumble(labels[i], seconds, tray.dice[i].category)
	presentation_sfx.emit("dice_tumble")
	if seconds <= 0.0:
		presentation_sfx.emit("dice_land")


## Sim labels currently shown on a group's dice. Empty until that die has landed.
func landed_tokens(group: StringName) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var tray: DiceTray = _tray(group)
	if tray == null:
		return out
	for die: DieView in tray.dice:
		if die.landed:
			out.append(die.result_token)
	return out


## True when every die that tumbled is upright and showing its face.
func roll_readable(group: StringName) -> bool:
	var tray: DiceTray = _tray(group)
	if tray == null:
		return false
	var any: bool = false
	for die: DieView in tray.dice:
		if die.result_token.is_empty():
			continue
		any = true
		if not die.readable():
			return false
	return any


func _tray(group: StringName) -> DiceTray:
	for tray: DiceTray in trays:
		if tray.id == group:
			return tray
	return null


## Steps every tumbling die. The fight screen calls this from `update_from`.
func advance_presentation(delta: float) -> void:
	_advance_tumble(delta)


func _advance_tumble(delta: float) -> void:
	for tray: DiceTray in trays:
		var just_landed: bool = false
		var still: bool = false
		for die: DieView in tray.dice:
			if die.advance(delta):
				just_landed = true
			if die.tumbling:
				still = true
		if just_landed and not still:
			presentation_sfx.emit("dice_land")


func _face_px() -> float:
	return FACE_PX * _ui_scale


func _fit_table() -> void:
	if table == null or size.x < 64.0:
		return
	var width: float = size.x - 24.0
	var dice_n: int = 0
	for tray: DiceTray in trays:
		dice_n += tray.dice.size()
	var cards: int = maxi(slots.size(), 1)
	var face_n: int = maxi(_reserved_faces, 1)
	var chrome: float = 220.0
	var need: float = float(cards) * CARD_W + float(dice_n) * DIE_PX + float(face_n) * FACE_PX + chrome + GAP * float(cards + dice_n + face_n)
	_ui_scale = clampf(width * 0.94 / maxf(need, 1.0), 0.5, 2.0)
	var die_px: float = DIE_PX * _ui_scale
	var face_px: float = _face_px()
	var card := Vector2(CARD_W * _ui_scale, CARD_H * _ui_scale)
	var dice_stack: float = 36.0 + die_px + 8.0 + 44.0 + 16.0
	var col_h: float = maxf(card.y, dice_stack)
	var max_h: float = maxf(size.y - 220.0, 150.0)
	var table_h: float = minf(col_h + 24.0, max_h)
	card.y = minf(card.y, table_h - 28.0)
	for slot: SlotView in slots:
		slot.custom_minimum_size = card
	for tray: DiceTray in trays:
		for die: DieView in tray.dice:
			die.custom_minimum_size = Vector2(die_px, die_px)
		tray.button.custom_minimum_size = Vector2(die_px * float(maxi(tray.dice.size(), 1)), 32.0 * clampf(_ui_scale, 0.8, 1.4))
	for fv: FaceView in faces:
		fv.custom_minimum_size = Vector2(face_px, face_px)
	var face_w: float = face_px * float(face_n) + 4.0 * float(maxi(face_n - 1, 0))
	tray_box.custom_minimum_size = Vector2(face_w, face_px)
	_anchor_bottom(table, 12.0, -12.0, -table_h, -8.0)
	_anchor_bottom(hint, 40.0, -40.0, -table_h - 40.0, -table_h - 6.0)
	_anchor_bottom(drawback_box, 40.0, -40.0, -table_h - 112.0, -table_h - 44.0)


func _anchor_bottom(node: Control, left: float, right: float, top: float, bottom: float) -> void:
	if node == null:
		return
	node.anchor_left = 0.0
	node.anchor_right = 1.0
	node.anchor_top = 1.0
	node.anchor_bottom = 1.0
	node.offset_left = left
	node.offset_right = right
	node.offset_top = top
	node.offset_bottom = bottom


## Over-bright gold the loaded die flashes (modulate above 1 brightens).
const LOADED_GOLD: Color = Color(1.55, 1.3, 0.6)


## A loaded die (LOAD_DIE, such as Witness). The die it loads, the first of
## the group's tray, flashes gold and a small ring (the status pip flare)
## opens over it; the group's button pops; the HUD line says the next roll is
## loaded. Returns the ring, or null when the hero has no such tray.
func mark_loaded(group: StringName, group_name: String) -> TextureRect:
	say("Loaded: your next %s roll keeps the better of two." % group_name, 2.0)
	var b: Button = group_buttons.get(group, null)
	if b != null and b.is_inside_tree():
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2(1.15, 1.15)
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	var tray: DiceTray = _tray(group)
	if tray == null or tray.dice.is_empty():
		return null
	var die: DieView = tray.dice[0]
	die.modulate = LOADED_GOLD
	die.create_tween().tween_property(die, "modulate", Color.WHITE, 0.6)
	var ring: TextureRect = TextureRect.new()
	ring.name = "LoadedRing"
	ring.texture = AssetLookup.loaded_die_ring()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side: float = maxf(maxf(die.size.x, die.size.y), 32.0) * 1.4
	ring.size = Vector2(side, side)
	ring.position = die.size / 2.0 - ring.size / 2.0
	ring.pivot_offset = ring.size / 2.0
	ring.scale = Vector2(0.6, 0.6)
	die.add_child(ring)
	if ring.is_inside_tree():
		var tw: Tween = ring.create_tween().set_parallel(true)
		tw.tween_property(ring, "scale", Vector2(1.2, 1.2), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring, "modulate:a", 0.0, 0.5).set_delay(0.15)
		tw.chain().tween_callback(ring.queue_free)
	return ring


## The draw pop on slot `i`.
func pop_slot(i: int) -> void:
	if i >= 0 and i < slots.size():
		slots[i].pop()
