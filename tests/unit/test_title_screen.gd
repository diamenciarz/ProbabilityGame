extends GutTest
## Loads the title screen and UI theme the way the game does, so a broken
## resource path or script error fails CI.

const TITLE_SCENE: String = "res://scenes/ui/title_screen.tscn"
const THEME_PATH: String = "res://assets/ui/theme/bell_and_brine_theme.tres"


func test_theme_loads_with_fonts_and_styles() -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	assert_not_null(theme)
	assert_not_null(theme.default_font)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		assert_true(theme.has_stylebox(state, "Button"), "Button/%s" % state)
	assert_true(theme.has_stylebox("panel", "PanelContainer"))
	assert_true(theme.has_stylebox("panel", "SlotFrame"))
	assert_true(theme.has_stylebox("panel", "TooltipPanel"))


func test_title_screen_instantiates_with_menu() -> void:
	var packed: PackedScene = load(TITLE_SCENE) as PackedScene
	assert_not_null(packed)
	var screen: Control = packed.instantiate() as Control
	add_child_autofree(screen)
	await wait_process_frames(2)
	for button_name: String in ["PlayButton", "CodexButton", "SettingsButton", "CreditsButton", "QuitButton"]:
		var button: Button = screen.find_child(button_name, true, false) as Button
		assert_not_null(button, button_name)
	assert_not_null(screen.find_child("VersionLabel", true, false), "VersionLabel")
	assert_not_null(screen.find_child("NoticeLabel", true, false), "NoticeLabel")
	var logo: TextureRect = screen.get_node("Logo") as TextureRect
	assert_not_null(logo.texture)



func test_theme_has_router_type_variations() -> void:
	var theme: Theme = load(THEME_PATH) as Theme
	for variation: String in ["TitleLabel", "HeaderLabel", "TitleButton", "SlotFrame"]:
		assert_true(theme.is_type_variation(variation, theme.get_type_variation_base(variation)), variation)
