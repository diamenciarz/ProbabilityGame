class_name UpdateFlow
extends Node
## In-game update for the Windows build (docs/versioning.md). MenuApp owns
## one. On start it clears leftovers from the last update and checks for a
## newer build without blocking the title screen. Settings > Updates checks
## on demand. Never runs headless, in the editor, in tests or under
## --autoplay: see allowed().

## Short status for Settings > Updates and the title screen.
signal status_changed(text: String)
## Emitted when a newer release is found, with that ReleaseInfo.
signal update_available(info: ReleaseInfo)

var app: MenuApp
var status: String = ""
## Title-screen line: empty unless a newer build is waiting.
var title_status: String = ""
var pending: ReleaseInfo
var _busy: bool = false
var _updater: Updater
var _ask: ConfirmationDialog
var _note: AcceptDialog


func _init(menu_app: MenuApp) -> void:
	app = menu_app
	name = "UpdateFlow"


func _ready() -> void:
	_ask = ConfirmationDialog.new()
	_ask.title = "Update available"
	_ask.ok_button_text = "Update"
	_ask.cancel_button_text = "Later"
	_ask.confirmed.connect(_on_update)
	add_child(_ask)
	_note = AcceptDialog.new()
	_note.title = "Update"
	add_child(_note)


## True only in an exported Windows build with a window, not under --autoplay.
static func allowed() -> bool:
	return OS.has_feature("template") and OS.has_feature("windows") \
		and DisplayServer.get_name() != "headless" \
		and not OS.get_cmdline_user_args().has("--autoplay")


## Why updates cannot run here, or "" when they can.
static func blocked_reason() -> String:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--autoplay"):
		return "Updates only work in the Windows build."
	if not OS.has_feature("windows"):
		return "Updates only work in the Windows build."
	if not OS.has_feature("template"):
		return "Updates only work in the Windows build."
	return ""


## The release URL: the settings override, or ProbabilityGame's public releases.
func release_url() -> String:
	var custom: String = app.settings.get_string("updates", "release_url").strip_edges()
	return custom if custom != "" else GitHubReleaseSource.DEFAULT_URL


func make_updater() -> Updater:
	return Updater.new(GitHubReleaseSource.new(self, release_url()), OS.get_executable_path(), BuildVersion.current())


## Called once after the title screen opens. Silent unless a newer build exists.
## Does not block the caller: the check runs as a coroutine.
func on_launch() -> void:
	if not allowed():
		return
	var u: Updater = make_updater()
	if not u.cleanup():
		get_tree().create_timer(5.0).timeout.connect(func() -> void: u.cleanup())
	if app.settings.get_bool("updates", "check_on_launch"):
		check(false)


## Reads the latest release. `manual` (the Settings button) reports the
## outcome in `status`; a launch check stays silent unless there is an update.
func check(manual: bool) -> void:
	if _busy:
		return
	if not allowed():
		_set_status(blocked_reason() if manual else "")
		return
	_busy = true
	_set_status("Checking for updates...")
	_updater = make_updater()
	var info: ReleaseInfo = await _updater.check()
	_busy = false
	if info == null:
		pending = null
		title_status = ""
		if _updater.last_error != "":
			_set_status(_updater.last_error if manual else "")
		else:
			_set_status("You have the latest build." if manual else "")
		return
	pending = info
	title_status = "Update %s available" % BuildVersion.display(info.version)
	_set_status("%s is available." % info.title)
	update_available.emit(info)
	_ask.dialog_text = _offer_text(info)
	_ask.popup_centered()


## Downloads, verifies and arms the swap helper, then quits so the helper
## can replace the exe. Safe to call from Settings.
func apply_pending() -> void:
	_on_update()


func _offer_text(info: ReleaseInfo) -> String:
	var current: String = BuildVersion.display(_updater.current_version)
	if current == "":
		current = "dev"
	var text: String = "%s is available (you have %s)." % [info.title, current]
	if info.notes != "":
		var notes: String = info.notes
		if notes.length() > 400:
			notes = notes.substr(0, 400) + "..."
		text += "\n\n%s" % notes
	text += "\n\nUpdate now? The game restarts when it is done."
	return text


func _on_update() -> void:
	if pending == null or _busy:
		return
	if not allowed():
		_set_status(blocked_reason())
		return
	_busy = true
	_note.dialog_text = "Downloading %s..." % pending.title
	_note.get_ok_button().visible = false
	_note.popup_centered()
	if _updater == null:
		_updater = make_updater()
	var ok: bool = await _updater.install(pending)
	if ok:
		var script: String = _updater.prepare_swap(OS.get_process_id())
		ok = script != "" and _updater.launch_helper(_launch_helper)
	if ok:
		get_tree().quit()
		return
	_busy = false
	_set_status("Update failed: %s" % _updater.last_error)
	_note.dialog_text = "The update failed: %s\nYou are still on your current build." % _updater.last_error
	_note.get_ok_button().visible = true
	_note.popup_centered()


func _launch_helper(_script: String) -> int:
	return OS.create_process("cmd.exe", SwapHelper.launch_args(OS.get_executable_path()))


func _set_status(text: String) -> void:
	status = text
	status_changed.emit(text)
