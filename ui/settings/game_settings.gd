class_name GameSettings
extends RefCounted
## Player settings (menus.md, Settings). Saved to user://settings.cfg as a
## ConfigFile, one section per tab. Unknown or missing keys fall back to the
## defaults below, so old files keep loading.

const DEFAULT_PATH: String = "user://settings.cfg"

const AUDIO_BUSES: PackedStringArray = ["Master", "Music", "Effects", "Voice", "UI", "Bell"]
const WINDOW_MODES: PackedStringArray = ["Windowed", "Borderless", "Fullscreen"]
const RESOLUTIONS: PackedStringArray = ["1280x720", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
const FRAME_CAPS: PackedInt32Array = [0, 30, 60, 120, 144, 240]
const TELEGRAPH_PRESETS: PackedStringArray = ["Default", "Deuteranopia", "Protanopia", "Tritanopia", "Custom"]
## Gameplay > Hints (menus.md). "New only" is the default (first-night.md).
const HINT_MODES: PackedStringArray = ["All", "New only", "Off"]
## Gameplay > Explanations, for solo Drills and Trials (menus.md).
const EXPLANATION_MODES: PackedStringArray = ["On", "Off"]
## Aimed and marked colours per preset. Default is the art guide 4.2 pair.
const PRESET_COLOURS: Dictionary = {
	"Default": ["#FC6E0A", "#A861F2"],
	"Deuteranopia": ["#F0A30A", "#3B7DD8"],
	"Protanopia": ["#E8B10C", "#3F78E0"],
	"Tritanopia": ["#E5484D", "#1FA8A0"],
}

## section -> key -> default value. The value's type is the setting's type.
const DEFAULTS: Dictionary = {
	"audio": {
		"master": 80, "music": 70, "effects": 80, "voice": 80, "ui": 70, "bell": 80,
		"tick_tock_warning": true,
	},
	"video": {
		"window_mode": "Windowed", "resolution": "1920x1080", "frame_cap": 0, "vsync": true,
		"ui_scale": 100, "screen_shake": 100, "flash_reduction": false,
	},
	"controls": {
		"bindings": {}, "aim_assist": true, "hold_to_confirm_friendly_fire": true,
		"edge_pan": true,
	},
	"accessibility": {
		"telegraph_preset": "Default", "aimed_colour": "#FC6E0A", "marked_colour": "#A861F2",
		"element_icons_on_status": true, "text_size": 100, "dyslexia_font": false,
		"high_contrast_hud": false, "subtitles": true, "reduced_motion": false,
	},
	"gameplay": {
		"answer_previews": true, "drawback_previews": true, "skid_path_previews": true,
		"damage_numbers": true, "ally_hit_warnings": true, "auto_fill_sockets": true,
		"hints": "New only", "explanations": "On",
	},
	"network": {
		"default_port": 24600, "player_name": "Player", "player_key": "", "recent_addresses": [],
	},
	## release_url "" means diamenciarz/ProbabilityGame releases (docs/versioning.md).
	"updates": {
		"check_on_launch": true, "release_url": "",
	},
}

var _values: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	_values = DEFAULTS.duplicate(true)


func get_value(section: String, key: String) -> Variant:
	var s: Dictionary = _values.get(section, {})
	if s.has(key):
		return s[key]
	var d: Dictionary = DEFAULTS.get(section, {})
	return d.get(key)


## Sets a value. Values of the wrong type are refused (returns false).
func set_value(section: String, key: String, value: Variant) -> bool:
	var d: Dictionary = DEFAULTS.get(section, {})
	if not d.has(key):
		return false
	var want: int = typeof(d[key])
	if typeof(value) != want:
		if want == TYPE_INT and typeof(value) == TYPE_FLOAT:
			value = roundi(value)
		elif want == TYPE_FLOAT and typeof(value) == TYPE_INT:
			value = float(value)
		else:
			return false
	var s: Dictionary = _values[section]
	s[key] = value
	return true


func get_int(section: String, key: String) -> int:
	var v: Variant = get_value(section, key)
	return v if v is int else 0


func get_bool(section: String, key: String) -> bool:
	var v: Variant = get_value(section, key)
	return v if v is bool else false


func get_string(section: String, key: String) -> String:
	var v: Variant = get_value(section, key)
	return v if v is String else ""


## Join by IP: remembers an address, newest first, at most 5.
func remember_address(address: String) -> void:
	var list: Array = get_value("network", "recent_addresses")
	var out: Array = [address]
	for a: Variant in list:
		if a is String and a != address and out.size() < 5:
			out.append(a)
	set_value("network", "recent_addresses", out)


func recent_addresses() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var list: Array = get_value("network", "recent_addresses")
	for a: Variant in list:
		if a is String:
			out.append(a)
	return out


func save(path: String = DEFAULT_PATH) -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	for section: String in _values:
		var s: Dictionary = _values[section]
		for key: String in s:
			cfg.set_value(section, key, s[key])
	return cfg.save(path)


## Loads `path` over the defaults. A missing file leaves the defaults.
func load_from(path: String = DEFAULT_PATH) -> Error:
	reset()
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(path)
	if err != OK:
		return err
	for section: String in cfg.get_sections():
		for key: String in cfg.get_section_keys(section):
			set_value(section, key, cfg.get_value(section, key))
	return OK


## Applies what can be applied right now: bus volumes, window and frame
## settings (skipped headless), UI scale and key bindings.
func apply(tree: SceneTree) -> void:
	for bus_name: String in AUDIO_BUSES:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
		var pct: int = get_int("audio", bus_name.to_lower())
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(pct / 100.0, 0.0001)))
		AudioServer.set_bus_mute(idx, pct == 0)
	Engine.max_fps = get_int("video", "frame_cap")
	if tree != null and tree.root != null:
		tree.root.content_scale_factor = get_int("video", "ui_scale") / 100.0
	UiInput.apply_bindings(get_value("controls", "bindings"))
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_bool("video", "vsync") else DisplayServer.VSYNC_DISABLED)
	match get_string("video", "window_mode"):
		"Fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"Borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var parts: PackedStringArray = get_string("video", "resolution").split("x")
			if parts.size() == 2:
				DisplayServer.window_set_size(Vector2i(parts[0].to_int(), parts[1].to_int()))
