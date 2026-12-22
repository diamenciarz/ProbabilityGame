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
## Set by layout(): the row of action buttons at the bottom, right-aligned.
var footer: HBoxContainer
## Set by layout() or header_bar(): the top row with Back, breadcrumbs and title.
var header: HBoxContainer
var back_button: Button
var breadcrumb_label: Label
var title_label: Label
## The screen's title, also its step in the breadcrumbs of screens above it.
var screen_title: String = ""
## False hides the app's key prompts line (the fight, whose table sits there).
var show_prompts: bool = true

## Page margins. The bottom one keeps the footer clear of the key prompts line.
const PAGE_MARGIN_X: int = 48
const PAGE_MARGIN_TOP: int = 28
const PAGE_MARGIN_BOTTOM: int = 52
## Joins the breadcrumbs.
const CRUMB_SEPARATOR: String = "  ›  "


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Builds the screen's Controls. Called once, after `app` and `args` are set.
func build() -> void:
	pass


## Called each time the screen becomes the top screen again.
func on_shown() -> void:
	focus_first()


## This screen's step in the breadcrumbs. Empty leaves it out.
func crumb() -> String:
	return screen_title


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
		if c == null or not c.visible or c == back_button:
			continue
		if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled):
			return c
		var inner: Control = _first_focusable(c)
		if inner != null:
			return inner
	return null


## Standard layout: a background panel, the header (Back, breadcrumbs,
## title), a content column and a footer for the screen's actions. Returns
## the content column.
func layout(title: String, with_back: bool = true) -> VBoxContainer:
	var bg: Panel = Panel.new()
	bg.name = "Background"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Page"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", PAGE_MARGIN_X)
	margin.add_theme_constant_override(&"margin_right", PAGE_MARGIN_X)
	margin.add_theme_constant_override(&"margin_top", PAGE_MARGIN_TOP)
	margin.add_theme_constant_override(&"margin_bottom", PAGE_MARGIN_BOTTOM)
	add_child(margin)
	var column: VBoxContainer = UiKit.vbox(14)
	column.name = "PageColumn"
	margin.add_child(column)
	column.add_child(header_bar(title, with_back))
	var rule: HSeparator = HSeparator.new()
	rule.name = "HeaderRule"
	column.add_child(rule)
	content = UiKit.vbox(12)
	content.name = "Content"
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(content)
	footer = UiKit.hbox()
	footer.name = "Footer"
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)
	return content


## The header every menu shares: Back on the left (when the screen has one),
## then the breadcrumbs over the title. Overlays such as the pause menu put it
## at the top of their panel.
func header_bar(title: String, with_back: bool = true) -> HBoxContainer:
	screen_title = title
	header = UiKit.hbox(20)
	header.name = "Header"
	if with_back:
		back_button = UiKit.button("Back", func() -> void: app.back())
		back_button.name = "BackButton"
		back_button.custom_minimum_size = Vector2(112, 40)
		back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(back_button)
	var titles: VBoxContainer = UiKit.vbox(0)
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	var trail: PackedStringArray = app.breadcrumbs(self) if app != null else PackedStringArray()
	breadcrumb_label = UiKit.dim(CRUMB_SEPARATOR.join(trail))
	breadcrumb_label.name = "Breadcrumbs"
	breadcrumb_label.clip_text = true
	breadcrumb_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	breadcrumb_label.visible = not trail.is_empty()
	titles.add_child(breadcrumb_label)
	title_label = UiKit.label(title, &"TitleLabel")
	title_label.name = "Title"
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(title_label)
	return header


## A column inside a scroll area that fills the content, for screens whose
## rows can outgrow a short window. Call after layout().
func scroll_body() -> VBoxContainer:
	var v: VBoxContainer = UiKit.vbox(12)
	v.name = "Body"
	content.add_child(UiKit.scroll(v))
	return v


## Changes the title after build (screens whose title follows their state).
func set_title(title: String) -> void:
	screen_title = title
	if title_label != null:
		title_label.text = title


## Paints a full-screen backdrop and an optional header banner behind the
## menu layout. Missing art (or AssetLookup.enabled == false) leaves the
## plain Background panel. Call after layout().
func dress_screen_art(backdrop: Texture2D, banner: Texture2D = null) -> void:
	if backdrop != null:
		var painted: TextureRect = TextureRect.new()
		painted.name = "PaintedBackdrop"
		painted.texture = backdrop
		painted.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		painted.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		painted.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painted.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(painted)
		move_child(painted, 0)
		var shade: ColorRect = ColorRect.new()
		shade.name = "PaintedShade"
		shade.color = Color(FightPalette.INK, 0.42)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
		move_child(shade, 1)
		var bg: Panel = get_node_or_null("Background") as Panel
		if bg != null:
			bg.modulate.a = 0.18
	if banner != null and header != null:
		var plate: TextureRect = TextureRect.new()
		plate.name = "PaintedBanner"
		plate.texture = banner
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plate.custom_minimum_size = Vector2(720, 96)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(plate)
		header.move_child(plate, 0)

