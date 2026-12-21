class_name FightHud
extends Control
## The fight HUD (docs/ui/hud.md, docs/design/ui-table.md). One container
## column fills the screen: a top bar (hero panel, Bell bar, keys help), the
## free board area, the hint line, and a flat tabletop along the bottom. On
## the table each dice group is a bag holding its own rolled dice, and the
## card hand sits beside the bags. Containers place everything, so no two
## regions overlap from 1280×720 up. It shows state and reports clicks; the
## fight screen turns clicks into commands.

signal slot_pressed(slot: int)
signal roll_pressed(group: StringName)
signal move_pressed()
signal face_pressed(uid: int, alt: bool)
## A presentation sound: "dice_tumble" when a bag starts, "dice_land" when it stops.
signal presentation_sfx(file: String)

const CARD_W: float = 120.0
const CARD_H: float = 168.0
const DIE_PX: float = 48.0
const FACE_PX: float = 48.0
const GAP: float = 8.0
## Outer margin of the HUD and the gap between its bands.
const EDGE: float = 12.0
## Width of each side of the top bar (hero panel, keys help).
const SIDE_W: float = 340.0
## Smallest board area the table may leave, in pixels of height.
const MIN_BOARD_H: float = 220.0
## Largest table scale, so big screens give the board the room.
const MAX_SCALE: float = 1.2
## Leviathan Slumber: the eye shuts. Wired to bosses/leviathan_eye_close.wav.
const EYE_CLOSE_SFX: String = "bosses/leviathan_eye_close"
## Detune badge, over the singer and beside the stave note.
const DETUNE_BADGE: StringName = &"detune_fork_icon"

## One dice group on the table: a bag with its tag (name, state, key), its
## reload bar, and a pocket that holds its dice while they tumble and its
## rolled faces once they land.
class DiceTray extends RefCounted:
	var id: StringName = &""
	var root: PanelContainer
	var dice_row: HBoxContainer
	var face_row: HBoxContainer
	var pocket: PanelContainer
	var dice: Array[DieView] = []
	## The bag's tag. A button: pressing it rolls the group when dice do not roll themselves.
	var button: Button
	var icon: TextureRect
	var bar: ProgressBar
	var colour: Color = DiceBagArt.FALLBACK_COLOUR
	## Faces this bag can show at full size.
	var room: int = 2

var hero_name: Label
var hero_hp: ProgressBar
var hero_hp_text: Label
var hero_extra: Label
var bell_dial: BellDial
## Night 5 stave. The Bell bar is hidden while this is shown.
var stave: Label
var slumber_eye: TextureRect
## Tuning-fork icon beside the stave while a Detune is live.
var detune_fork: TextureRect
## True once the Slumber eye has played its close.
var _eye_closed: bool = false
var destroy_label: Label
var gloam_icon: GloamClapperIcon
var hint: Label
## A road beat's street line, under the Bell bar. Hidden when empty.
var street_line: Label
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
## Every rolled face, in Tray order. Each sits in the pocket of the bag it came from.
var faces: Array[FaceView] = []
var top_bar: HBoxContainer
## The free band between the top bar and the hint line: the board shows here.
var board_area: Control
var table: Control
var table_row: HBoxContainer
## The bags, one per dice group, on the left of the table.
var bags_row: HBoxContainer
var hand_column: VBoxContainer
var side_column: VBoxContainer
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


static func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func build(battle: Battle, hero: Unit, codex: CodexIndex) -> void:
	name = "Hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h: HeroState = hero.hero
	_config = TableUiConfig.load_default()
	_reserved_faces = h.tray_size
	var margin := MarginContainer.new()
	margin.name = "HudMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ignore(margin)
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, int(EDGE))
	add_child(margin)
	var column: VBoxContainer = UiKit.vbox(int(GAP))
	column.name = "HudColumn"
	_ignore(column)
	margin.add_child(column)
	# Top bar: hero panel left, Bell bar centre, keys help right. The two
	# sides share the spare width equally, so the Bell bar stays centred.
	top_bar = UiKit.hbox(int(GAP))
	top_bar.name = "TopBar"
	_ignore(top_bar)
	column.add_child(top_bar)
	var left: HBoxContainer = UiKit.hbox(0)
	left.name = "TopLeft"
	_ignore(left)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size.x = SIDE_W
	top_bar.add_child(left)
	var hp_panel: PanelContainer = UiKit.panel()
	hp_panel.name = "HeroPanel"
	hp_panel.custom_minimum_size = Vector2(SIDE_W, 0)
	hp_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left.add_child(hp_panel)
	var hv: VBoxContainer = UiKit.vbox(4)
	hp_panel.add_child(hv)
	hero_name = UiKit.header(h.class_data.display_name)
	hero_name.clip_text = true
	hv.add_child(hero_name)
	hero_hp = ProgressBar.new()
	hero_hp.show_percentage = false
	hero_hp.custom_minimum_size = Vector2(0, 14)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = FightPalette.HEAL.darkened(0.2)
	hero_hp.add_theme_stylebox_override(&"fill", fill)
	hv.add_child(hero_hp)
	hero_hp_text = UiKit.label("")
	hv.add_child(hero_hp_text)
	hero_extra = UiKit.dim("")
	hv.add_child(hero_extra)
	var centre: VBoxContainer = UiKit.vbox(2)
	centre.name = "TopCentre"
	_ignore(centre)
	top_bar.add_child(centre)
	var bell_row: HBoxContainer = UiKit.hbox(4)
	bell_row.name = "BellRow"
	bell_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ignore(bell_row)
	centre.add_child(bell_row)
	bell_dial = BellDial.new()
	bell_dial.name = "BellDial"
	bell_row.add_child(bell_dial)
	detune_fork = TextureRect.new()
	detune_fork.name = "DetuneFork"
	detune_fork.visible = false
	detune_fork.custom_minimum_size = Vector2(28, 28)
	detune_fork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detune_fork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detune_fork.texture = detune_badge()
	bell_row.add_child(detune_fork)
	stave = UiKit.label("")
	stave.name = "Stave"
	stave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stave.visible = false
	bell_row.add_child(stave)
	slumber_eye = TextureRect.new()
	slumber_eye.name = "SlumberEye"
	slumber_eye.visible = false
	slumber_eye.custom_minimum_size = Vector2(48, 48)
	slumber_eye.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slumber_eye.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bell_row.add_child(slumber_eye)
	destroy_label = UiKit.label("")
	destroy_label.name = "DestroyTimer"
	destroy_label.visible = false
	bell_row.add_child(destroy_label)
	gloam_icon = GloamClapperIcon.new()
	gloam_icon.name = "GloamClapper"
	gloam_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell_row.add_child(gloam_icon)
	street_line = UiKit.label("")
	street_line.name = "StreetLine"
	street_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	street_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	street_line.clip_text = true
	street_line.visible = false
	_ignore(street_line)
	centre.add_child(street_line)
	var right: HBoxContainer = UiKit.hbox(0)
	right.name = "TopRight"
	right.alignment = BoxContainer.ALIGNMENT_END
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size.x = SIDE_W
	_ignore(right)
	top_bar.add_child(right)
	var dice_keys: String = "" if battle.rules.auto_roll_dice else "Bags %s   " % dice_key_list()
	var class_keys: String = "" if battle.rules.auto_roll_dice else "   %s class dice" % UiInput.short_key(UiInput.CLASS_DICE_ACTION)
	var help: Label = UiKit.dim("%sCards %s%s   Shift Move   click a face for its basic use\nRight-click or Esc cancels   Esc or P pauses" % [dice_keys, card_key_list(), class_keys])
	help.name = "HelpKeys"
	help.custom_minimum_size.x = SIDE_W
	help.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ignore(help)
	right.add_child(help)
	# Board area: nothing of the HUD is drawn here except the transient
	# drawback lines (bottom) and the resume countdown (centre).
	board_area = Control.new()
	board_area.name = "BoardArea"
	board_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ignore(board_area)
	column.add_child(board_area)
	drawback_box = UiKit.vbox(2)
	drawback_box.name = "DrawbackPreview"
	drawback_box.alignment = BoxContainer.ALIGNMENT_END
	drawback_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	drawback_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ignore(drawback_box)
	board_area.add_child(drawback_box)
	countdown = UiKit.header("")
	countdown.name = "Countdown"
	countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ignore(countdown)
	board_area.add_child(countdown)
	# Hint line, just above the table.
	hint = UiKit.label("")
	hint.name = "Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.clip_text = true
	hint.custom_minimum_size.y = 26.0
	_ignore(hint)
	column.add_child(hint)
	# Tabletop, bottom band: bags left, hand centre, Move and deck right.
	table = Control.new()
	table.name = "Table"
	_ignore(table)
	column.add_child(table)
	var surface := TableTop.new()
	surface.name = "TableSurface"
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table.add_child(surface)
	var tmargin := MarginContainer.new()
	tmargin.name = "TableMargin"
	tmargin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ignore(tmargin)
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		tmargin.add_theme_constant_override(side, 10)
	table.add_child(tmargin)
	table_row = UiKit.hbox(16)
	table_row.name = "TableRow"
	_ignore(table_row)
	tmargin.add_child(table_row)
	bags_row = UiKit.hbox(int(GAP))
	bags_row.name = "Bags"
	_ignore(bags_row)
	table_row.add_child(bags_row)
	var group_ids: Array[StringName] = h.dice_group_ids()
	var styles: Array[StringName] = DiceBagArt.belt_styles(group_ids)
	for gi: int in group_ids.size():
		var gid: StringName = group_ids[gi]
		var dg: DiceGroupData = h.dice_group_data(gid)
		if dg == null:
			continue
		var style_id: StringName = styles[gi] if gi < styles.size() else &""
		var tray: DiceTray = _build_bag(gid, dg, style_id, _group_tooltip(dg, battle.rules, h.is_bag(gid)))
		bags_row.add_child(tray.root)
		group_buttons[gid] = tray.button
		group_bars[gid] = tray.bar
		trays.append(tray)
	hand_column = UiKit.vbox(4)
	hand_column.name = "HandColumn"
	hand_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_column.alignment = BoxContainer.ALIGNMENT_END
	_ignore(hand_column)
	table_row.add_child(hand_column)
	var hand_row: HBoxContainer = UiKit.hbox(int(GAP))
	hand_row.name = "Hand"
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ignore(hand_row)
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
	side_column = UiKit.vbox(6)
	side_column.name = "SideColumn"
	side_column.alignment = BoxContainer.ALIGNMENT_END
	_ignore(side_column)
	table_row.add_child(side_column)
	move_button = UiKit.button("", func() -> void: move_pressed.emit())
	move_button.name = "MoveButton"
	move_button.focus_mode = Control.FOCUS_NONE
	move_button.clip_text = true
	move_button.custom_minimum_size = Vector2(150, 52)
	move_button.add_theme_font_size_override(&"font_size", 15)
	side_column.add_child(move_button)
	deck_label = UiKit.dim("")
	deck_label.name = "DeckCount"
	deck_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_label.custom_minimum_size = Vector2(150, 0)
	side_column.add_child(deck_label)
	socket_rail = SocketRail.new()
	add_child(socket_rail)
	_socket_player = AudioStreamPlayer.new()
	_socket_player.name = "SocketSfx"
	add_child(_socket_player)
	_tooltips(h, codex)
	_fit_table()


## One bag: its colour and pattern on the body, its tag (icon, name, state,
## key) as a button, the reload bar, and the pocket with its dice and faces.
func _build_bag(group_id: StringName, dg: DiceGroupData, style_id: StringName, tooltip: String) -> DiceTray:
	var tray := DiceTray.new()
	tray.id = group_id
	if style_id != &"":
		tray.colour = DiceBagArt.colour(style_id)
	tray.room = maxi(dg.dice.size(), 2)
	tray.root = PanelContainer.new()
	tray.root.name = "DiceTray_%s" % String(group_id)
	tray.root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.root.size_flags_vertical = Control.SIZE_SHRINK_END
	var body := StyleBoxFlat.new()
	body.bg_color = Color(tray.colour.darkened(0.6), 0.94)
	body.border_color = tray.colour
	body.set_border_width_all(2)
	body.corner_radius_top_left = 6
	body.corner_radius_top_right = 6
	body.corner_radius_bottom_left = 16
	body.corner_radius_bottom_right = 16
	body.set_content_margin_all(6)
	tray.root.add_theme_stylebox_override(&"panel", body)
	var v: VBoxContainer = UiKit.vbox(4)
	_ignore(v)
	tray.root.add_child(v)
	var tag: HBoxContainer = UiKit.hbox(4)
	tag.name = "Tag"
	_ignore(tag)
	v.add_child(tag)
	tray.icon = TextureRect.new()
	tray.icon.name = "BagIcon"
	tray.icon.texture = DiceBagArt.bag_icon(style_id) if style_id != &"" else null
	tray.icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tray.icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tray.icon.custom_minimum_size = Vector2(24, 24)
	tray.icon.visible = tray.icon.texture != null
	_ignore(tray.icon)
	tag.add_child(tray.icon)
	var b: Button = UiKit.button("", func() -> void: roll_pressed.emit(group_id))
	b.name = "Roll_" + String(group_id)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = tooltip
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag_box := StyleBoxFlat.new()
	tag_box.bg_color = Color(tray.colour.darkened(0.25), 0.95)
	tag_box.set_corner_radius_all(4)
	tag_box.set_content_margin_all(3)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		b.add_theme_stylebox_override(state, tag_box)
	b.add_theme_color_override(&"font_disabled_color", FightPalette.BONE)
	b.add_theme_font_size_override(&"font_size", 14)
	tag.add_child(b)
	tray.button = b
	var bar := ProgressBar.new()
	bar.name = "Reload"
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size = Vector2(0, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = tray.colour.lightened(0.2)
	bar.add_theme_stylebox_override(&"fill", bar_fill)
	v.add_child(bar)
	tray.bar = bar
	tray.pocket = PanelContainer.new()
	tray.pocket.name = "Pocket"
	tray.pocket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := StyleBoxFlat.new()
	inner.bg_color = Color(0.0, 0.0, 0.0, 0.35)
	inner.set_corner_radius_all(10)
	inner.set_content_margin_all(4)
	tray.pocket.add_theme_stylebox_override(&"panel", inner)
	tray.pocket.clip_contents = true
	v.add_child(tray.pocket)
	tray.dice_row = UiKit.hbox(4)
	tray.dice_row.name = "Dice"
	tray.dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ignore(tray.dice_row)
	tray.pocket.add_child(tray.dice_row)
	for die_i: int in dg.dice.size():
		var dv := DieView.new()
		dv.name = "Die%d" % die_i
		dv.category = AssetLookup.dice_category(dg.dice[die_i])
		tray.dice_row.add_child(dv)
		tray.dice.append(dv)
	tray.face_row = UiKit.hbox(4)
	tray.face_row.name = "Faces"
	tray.face_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ignore(tray.face_row)
	tray.pocket.add_child(tray.face_row)
	return tray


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
	_show_rhythm(b)
	if not stave.visible:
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
	move_button.text = "%s\n%s  [Shift]" % [mo.display_name, "READY" if mg.is_ready() else "%.1f s" % msecs]
	move_button.tooltip_text = "%s\nCost: %s" % [mo.description, mo.cost_text]
	move_button.button_pressed = move_mode and move_face < 0
	# Rolled faces: each sits in the pocket of the bag it came from. A face
	# from no bag (a Gift, a Turnabout) sits in the first bag, the class dice.
	while faces.size() < h.tray.size():
		var fv: FaceView = FaceView.new()
		fv.name = "Face%d" % faces.size()
		fv.custom_minimum_size = Vector2(_face_px(), _face_px())
		fv.gui_input.connect(_on_face_input.bind(fv))
		fv.mouse_entered.connect(func() -> void: hovered_face = fv.uid)
		fv.mouse_exited.connect(func() -> void:
			if hovered_face == fv.uid:
				hovered_face = -1)
		var home: DiceTray = trays[0] if not trays.is_empty() else null
		if home != null:
			home.face_row.add_child(fv)
		else:
			add_child(fv)
		faces.append(fv)
	var targeting: CardTargeting = b.card_targeting(u, selected_slot) if selected_slot >= 0 else null
	show_drawbacks(preview)
	_update_sockets(b, u, selected_slot)
	var per_bag: Dictionary[StringName, int] = {}
	for i: int in faces.size():
		var fv: FaceView = faces[i]
		fv.visible = i < h.tray.size()
		if not fv.visible:
			continue
		var f: Face = h.tray[i]
		var bag: DiceTray = _bag_for(f.source_group)
		if bag != null:
			if fv.get_parent() != bag.face_row:
				fv.reparent(bag.face_row, false)
			per_bag[bag.id] = int(per_bag.get(bag.id, 0)) + 1
		var marked: bool = (targeting != null and targeting.fills.has(f)) or f.uid == move_face
		fv.show_face(f, marked)
		fv.tooltip_text = _face_tooltip(f)
	_fit_pockets(per_bag)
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
	deck_label.text = "Tray %d / %d\nDeck %d   Discard %d" % [h.tray.size(), h.tray_size, h.hand.pile.size(), h.hand.discard.size()]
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


## The bag a face from `group` sits in: its own, else the first bag.
func _bag_for(group: StringName) -> DiceTray:
	var own: DiceTray = _tray(group)
	if own != null:
		return own
	return trays[0] if not trays.is_empty() else null


## Shows each bag's dice only while they tumble, else the faces it still
## holds, shrunk to fit when the bag holds more than it has room for. A used
## face leaves the bag; a bag with nothing left stays empty until it rolls.
func _fit_pockets(per_bag: Dictionary[StringName, int]) -> void:
	var face_px: float = _face_px()
	for tray: DiceTray in trays:
		var count: int = int(per_bag.get(tray.id, 0))
		var tumbling: bool = false
		for die: DieView in tray.dice:
			if die.tumbling:
				tumbling = true
		tray.dice_row.visible = tumbling
		tray.face_row.visible = not tumbling
		if count <= 0:
			continue
		var room_w: float = face_px * float(tray.room) + 4.0 * float(tray.room - 1)
		var px: float = minf(face_px, (room_w - 4.0 * float(count - 1)) / float(count))
		px = maxf(px, 16.0)
		for child: Node in tray.face_row.get_children():
			var fv: FaceView = child as FaceView
			if fv != null and not is_equal_approx(fv.custom_minimum_size.x, px):
				fv.custom_minimum_size = Vector2(px, px)
				fv.size = Vector2(px, px)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_table()


## Sizes the cards, bags and dice for `viewport` so the table fits its width
## and leaves the board room. Call after forcing `size` in a test.
func layout_for(viewport: Vector2) -> void:
	size = viewport
	_fit_table()


## Rect of the free board band in this Control's coordinates: below the top
## bar, above the hint line. The board camera frames the arena in it.
func board_rect() -> Rect2:
	if board_area == null:
		return Rect2(Vector2.ZERO, size)
	return Rect2(board_area.global_position - global_position, board_area.size)


## Width the table needs at scale 1, from the cards, bags and side column.
func _table_need() -> float:
	var need: float = float(maxi(slots.size(), 1)) * (CARD_W + GAP)
	for tray: DiceTray in trays:
		need += float(maxi(tray.room, tray.dice.size())) * (FACE_PX + 4.0) + 20.0 + GAP
	return need + 150.0 + 16.0 * 2.0 + 20.0 + EDGE * 2.0


func _fit_table() -> void:
	if table == null or size.x < 64.0:
		return
	var avail: float = size.x - EDGE * 2.0
	var scale_w: float = avail / maxf(_table_need(), 1.0)
	# Cards no taller than the board band allows.
	var top_h: float = top_bar.get_combined_minimum_size().y if top_bar != null else 160.0
	var table_room: float = size.y - EDGE * 2.0 - top_h - 26.0 - GAP * 3.0 - MIN_BOARD_H
	var scale_h: float = (table_room - 20.0) / CARD_H
	_ui_scale = clampf(minf(scale_w, scale_h), 0.5, MAX_SCALE)
	var die_px: float = DIE_PX * _ui_scale
	var face_px: float = _face_px()
	var card := Vector2(CARD_W * _ui_scale, CARD_H * _ui_scale)
	for slot: SlotView in slots:
		slot.custom_minimum_size = card
		slot.size = card
		slot.pivot_offset = card / 2.0
	for tray: DiceTray in trays:
		for die: DieView in tray.dice:
			die.custom_minimum_size = Vector2(die_px, die_px)
		var pocket_w: float = face_px * float(tray.room) + 4.0 * float(tray.room - 1)
		pocket_w = maxf(pocket_w, die_px * float(tray.dice.size()) + 4.0 * float(tray.dice.size() - 1))
		tray.pocket.custom_minimum_size = Vector2(pocket_w + 8.0, maxf(face_px, die_px) + 8.0)
		tray.button.custom_minimum_size = Vector2(0, 26.0)
	for fv: FaceView in faces:
		if fv.custom_minimum_size.x > face_px:
			fv.custom_minimum_size = Vector2(face_px, face_px)
	var dice_h: float = 26.0 + 6.0 + 8.0 + maxf(face_px, die_px) + 8.0 + 12.0
	var table_h: float = maxf(card.y, dice_h) + 20.0
	table.custom_minimum_size = Vector2(0, table_h)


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


## Night 5: the Bell bar becomes the stave, and the finale shows the Slumber eye.
func _show_rhythm(b: Battle) -> void:
	var on: bool = b._night5 != null and b._night5.rhythm_on()
	stave.visible = on
	bell_dial.visible = not on
	slumber_eye.visible = on and b._night5.goal() != null
	var enc: EncounterData = b.setup.encounter
	destroy_label.visible = enc != null and enc.objective == EncounterData.Objective.DESTROY
	if destroy_label.visible:
		var left: int = maxi(enc.destroy_bells - b.bell_index, 0)
		destroy_label.text = "%d" % left
	detune_fork.visible = on and _any_detune(b)
	if detune_fork.visible and detune_fork.texture == null:
		detune_fork.texture = detune_badge()
	if not on:
		_eye_closed = false
		return
	var notes: PackedStringArray = PackedStringArray()
	for o: float in b._night5.offsets:
		if absf(o) < 0.01:
			notes.append("●")
		elif o < 0.0:
			notes.append("↑%.1f" % absf(o))
		else:
			notes.append("↓%.1f" % o)
	stave.text = "  ".join(notes)
	var big: bool = b.board.arena != null and b.board.arena.id == &"tower_steps" and b.bell_index < 2
	stave.add_theme_font_size_override(&"font_size", 28 if big else 16)
	var closed: bool = false
	if slumber_eye.visible:
		var g: RhythmGoalData = b._night5.goal()
		var art: StringName = &"leviathan_eye_half"
		if b._night5.slumber >= g.meter_size:
			art = &"leviathan_eye_closed"
			closed = true
		elif b._night5.slumber < 5:
			art = &"leviathan_eye_wide"
		slumber_eye.texture = AssetLookup.night5_art(art)
	if closed and not _eye_closed:
		presentation_sfx.emit(EYE_CLOSE_SFX)
	_eye_closed = closed


## The tuning-fork painting for a live Detune, or null when the file is missing.
func detune_badge() -> Texture2D:
	return AssetLookup.night5_art(DETUNE_BADGE)


## The eye-shut one-shot, or null when the file is missing.
func eye_close_sound() -> AudioStream:
	return AssetLookup.night5_sound(EYE_CLOSE_SFX)


func _any_detune(b: Battle) -> bool:
	for it: Intent in b.intents:
		if it.data != null and it.data.shift_bell != 0.0:
			return true
	return false


## The draw pop on slot `i`.
func pop_slot(i: int) -> void:
	if i >= 0 and i < slots.size():
		slots[i].pop()
