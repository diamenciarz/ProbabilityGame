class_name UpdateFlow
extends Node
## In-game update for the Windows build (docs/versioning.md). MenuApp owns
## one. On start it deletes the exe left by the last update and checks for a
## newer build; Settings > Updates checks on demand. A newer build opens an
## Update / Later dialog. Never runs headless, in the editor, in tests or
## under --autoplay: see allowed().

## Short status for Settings > Updates.
signal status_changed(text: String)

var app: MenuApp
var status: String = ""
var _busy: bool = false
var _updater: Updater
var _pending: ReleaseInfo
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


## The release URL: the settings override, or the public releases repo.
func release_url() -> String:
	var custom: String = app.settings.get_string("updates", "release_url").strip_edges()
	return custom if custom != "" else GitHubReleaseSource.DEFAULT_URL


func make_updater() -> Updater:
	return Updater.new(GitHubReleaseSource.new(self, release_url()), OS.get_executable_path(), BuildVersion.current())


## Called once after the title screen opens. Silent unless a newer build exists.
func on_launch() -> void:
	if not allowed():
		return
	var u: Updater = make_updater()
	if not u.cleanup_old():
		# The previous exe may still be closing; try once more shortly.
		get_tree().create_timer(5.0).timeout.connect(func() -> void: u.cleanup_old())
	if app.settings.get_bool("updates", "check_on_launch"):
		await check(false)


## Reads the latest release. `manual` (the Settings button) reports the
## outcome in `status`; a launch check stays silent unless there is an update.
func check(manual: bool) -> void:
	if _busy:
		return
	if not allowed():
		_set_status("Updates only work in the Windows build.")
		return
	_busy = true
	_set_status("Checking for updates...")
	_updater = make_updater()
	var info: ReleaseInfo = await _updater.check()
	_busy = false
	if info == null:
		if _updater.last_error != "":
			_set_status("Could not check for updates." if manual else "")
		else:
			_set_status("You have the latest build.")
		return
	_pending = info
	_set_status("Build %d is available." % info.build)
	_ask.dialog_text = "Build %d is available (you have build %d).\nUpdate now? The game restarts when it is done." % [info.build, BuildVersion.build_number(_updater.current_version)]
	_ask.popup_centered()


func _on_update() -> void:
	if _pending == null or _busy:
		return
	_busy = true
	_note.dialog_text = "Downloading build %d..." % _pending.build
	_note.get_ok_button().visible = false
	_note.popup_centered()
	var ok: bool = await _updater.install(_pending)
	if ok:
		ok = _updater.relaunch(func(path: String) -> int: return OS.create_process(path, []))
	if ok:
		get_tree().quit()
		return
	_busy = false
	_set_status("Update failed: %s" % _updater.last_error)
	_note.dialog_text = "The update failed: %s\nYou are still on your current build." % _updater.last_error
	_note.get_ok_button().visible = true
	_note.popup_centered()


func _set_status(text: String) -> void:
	status = text
	status_changed.emit(text)
