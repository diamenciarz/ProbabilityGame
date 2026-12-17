class_name MenuScreen
extends Control
## Base for every menu screen. MenuApp creates a screen, sets `app` and
## `args`, adds it to the tree and calls build(). Screens build plain Controls
## with UiKit and never style them; the app root's Theme does that.

var app: MenuApp
var args: Dictionary = {}
## Overlays (the pause menu) keep the screen below them visible.
var is_overlay: bool = false
## Set by layout(): the main column under the header.
var content: VBoxContainer
## Set by layout(): the row of buttons at the bottom.
var footer: HBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Builds the screen's Controls. Called once, after `app` and `args` are set.
func build() -> void:
	pass


## Called each time the screen becomes the top screen again.
func on_shown() -> void:
	focus_first()


## What MenuApp's MusicController plays while this screen is on top
## (MusicController.MENU, COMBAT, COMBAT_INTENSE, or OWN when the screen plays
## its own music and the controller fades out).
func music_mode() -> StringName:
	return MusicController.MENU


## True when going back would lose a choice; MenuApp then asks to confirm.
func has_unsaved_choice() -> bool:
	return false


## Lets a screen consume Back itself (for example the Codex link trail).
func handle_back() -> bool:
	return false


## Tab / Shift+Tab, LB / RB. Return true if the screen has tabs.
func on_tab(_direction: int) -> bool:
	return false


## Start / P. Return true if the screen handled it (the fight opens the
## pause menu).
func on_pause_pressed() -> bool:
	return false


## Gives focus to the first focusable Control, so one element always has
## visible focus.
func focus_first() -> void:
	var c: Control = _first_focusable(self)
	if c != null:
		c.grab_focus()


func _first_focusable(n: Node) -> Control:
	for child: Node in n.get_children():
		var c: Control = child as Control
		if c == null or not c.visible:
			continue
		if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled):
			return c
		var inner: Control = _first_focusable(c)
		if inner != null:
			return inner
	return null


## Standard layout: a background panel, a header and a content column, and a
## footer with Back. Returns the content column.
func layout(title: String, with_back: bool = true) -> VBoxContainer:
	var bg: Panel = Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	add_child(margin)
	var column: VBoxContainer = UiKit.vbox(16)
	margin.add_child(column)
	column.add_child(UiKit.label(title, &"TitleLabel"))
	content = UiKit.vbox(12)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(content)
	footer = UiKit.hbox()
	column.add_child(footer)
	if with_back:
		footer.add_child(UiKit.button("Back", func() -> void: app.back()))
	return content
