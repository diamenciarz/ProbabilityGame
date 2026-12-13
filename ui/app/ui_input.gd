class_name UiInput
extends RefCounted
## Input actions for menus and fights (menus.md, Navigation), added in code so
## project.godot stays untouched. Arrows and WASD move focus, Enter or Space
## confirms, Esc goes back, Tab / Shift+Tab or LB / RB switch tabs, F1 or
## Select opens the Codex, Start opens the pause menu.

const TAB_NEXT: StringName = &"ui_tab_next"
const TAB_PREV: StringName = &"ui_tab_prev"
const OPEN_CODEX: StringName = &"open_codex"
const PAUSE_MENU: StringName = &"pause_menu"

## Every rebindable action, in the order Settings > Controls lists them.
const REBINDABLE: Dictionary = {
	&"ui_up": "Move focus up",
	&"ui_down": "Move focus down",
	&"ui_left": "Move focus left",
	&"ui_right": "Move focus right",
	&"ui_accept": "Confirm",
	&"ui_cancel": "Back",
	&"ui_tab_next": "Next tab",
	&"ui_tab_prev": "Previous tab",
	&"open_codex": "Open Codex",
	&"pause_menu": "Pause menu",
	&"roll_class_dice": "Class dice",
	&"roll_dice_1": "Bag 1",
	&"roll_dice_2": "Bag 2",
	&"roll_dice_3": "Bag 3",
	&"roll_dice_4": "Bag 4",
	&"roll_dice_5": "Bag 5",
	&"roll_dice_6": "Bag 6",
	&"step": "Move",
	&"hand_slot_1": "Hand slot 1",
	&"hand_slot_2": "Hand slot 2",
	&"hand_slot_3": "Hand slot 3",
	&"hand_slot_4": "Hand slot 4",
	&"hand_slot_5": "Hand slot 5",
	&"hand_slot_6": "Hand slot 6",
}

## Bags, in belt order. Keys 1 to 6. Bags past the sixth stay on the table, with no default key.
const DICE_HOTKEY_COUNT: int = 6
const DICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
## Hand slots. Number keys belong to the dice groups; cards use this row.
const CARD_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N]

static var _defaults: Dictionary = {}


## Adds the game's actions and default events. Safe to call more than once.
static func setup() -> void:
	_add_key(&"ui_up", KEY_W)
	_add_key(&"ui_down", KEY_S)
	_add_key(&"ui_left", KEY_A)
	_add_key(&"ui_right", KEY_D)
	_add_key(TAB_NEXT, KEY_TAB)
	_add_key(TAB_PREV, KEY_TAB, true)
	_add_joy(TAB_NEXT, JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy(TAB_PREV, JOY_BUTTON_LEFT_SHOULDER)
	_add_key(OPEN_CODEX, KEY_F1)
	_add_joy(OPEN_CODEX, JOY_BUTTON_BACK)
	_add_key(PAUSE_MENU, KEY_P)
	_add_joy(PAUSE_MENU, JOY_BUTTON_START)
	_add_key(&"step", KEY_SHIFT)
	_add_key(&"roll_class_dice", KEY_Q)
	for i: int in DICE_HOTKEY_COUNT:
		_add_key(dice_action(i), DICE_KEYS[i])
	for i: int in CARD_KEYS.size():
		_add_key(hand_action(i), CARD_KEYS[i])
	if _defaults.is_empty():
		for action: StringName in REBINDABLE:
			_defaults[action] = InputMap.action_get_events(action).duplicate()


static func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


static func _add_key(action: StringName, key: Key, shift: bool = false) -> void:
	_ensure(action)
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = key
	ev.shift_pressed = shift
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


static func _add_joy(action: StringName, button: JoyButton) -> void:
	_ensure(action)
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


## Saved bindings: action -> Array of serialised events. Actions not in the
## dictionary keep their defaults.
static func apply_bindings(bindings: Dictionary) -> void:
	setup()
	for action: StringName in REBINDABLE:
		InputMap.action_erase_events(action)
		var list: Variant = bindings.get(String(action))
		if list is Array:
			for s: Variant in list:
				if s is String:
					var ev: InputEvent = deserialize(s)
					if ev != null:
						InputMap.action_add_event(action, ev)
		else:
			var defaults: Array = _defaults.get(action, [])
			for ev: Variant in defaults:
				if ev is InputEvent:
					InputMap.action_add_event(action, ev)


static func current_bindings() -> Dictionary:
	var out: Dictionary = {}
	for action: StringName in REBINDABLE:
		var list: Array = []
		for ev: InputEvent in InputMap.action_get_events(action):
			var s: String = serialize(ev)
			if s != "":
				list.append(s)
		out[String(action)] = list
	return out


static func serialize(ev: InputEvent) -> String:
	var k: InputEventKey = ev as InputEventKey
	if k != null:
		var code: int = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return "key:%d:%d" % [code, 1 if k.shift_pressed else 0]
	var jb: InputEventJoypadButton = ev as InputEventJoypadButton
	if jb != null:
		return "joyb:%d" % jb.button_index
	var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
	if jm != null:
		return "joya:%d:%d" % [jm.axis, 1 if jm.axis_value > 0.0 else -1]
	return ""


static func deserialize(s: String) -> InputEvent:
	var p: PackedStringArray = s.split(":")
	if p.size() >= 2 and p[0] == "key":
		var k: InputEventKey = InputEventKey.new()
		k.physical_keycode = p[1].to_int() as Key
		k.shift_pressed = p.size() > 2 and p[2] == "1"
		return k
	if p.size() == 2 and p[0] == "joyb":
		var jb: InputEventJoypadButton = InputEventJoypadButton.new()
		jb.button_index = p[1].to_int() as JoyButton
		return jb
	if p.size() == 3 and p[0] == "joya":
		var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
		jm.axis = p[1].to_int() as JoyAxis
		jm.axis_value = float(p[2].to_int())
		return jm
	return null


## `roll_dice_1` is the first bag in belt order.
static func dice_action(index: int) -> StringName:
	return StringName("roll_dice_%d" % (index + 1))


## `hand_slot_1` is the leftmost card.
static func hand_action(index: int) -> StringName:
	return StringName("hand_slot_%d" % (index + 1))


## The keyboard key shown on a tray or a card, such as "1" or "Z".
static func short_key(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = ev as InputEventKey
		if key == null:
			continue
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return OS.get_keycode_string(code)
	return ""


## Short readable text for the events of an action, split by device.
static func describe(action: StringName, pad: bool) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for ev: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if is_pad == pad:
			parts.append(ev.as_text().replace(" (Physical)", ""))
	return " / ".join(parts) if not parts.is_empty() else "unbound"
