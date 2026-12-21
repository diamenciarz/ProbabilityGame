class_name Updater
extends RefCounted
## Update logic with no UI (docs/versioning.md): find a newer release, then
## download and verify it into a staging folder. Applying the swap is a
## helper that runs after this process exits, because Windows locks the
## running exe. The release source and the exe path are injected, so tests
## run it on temp files with a fake source.

var source: ReleaseSource
var exe_path: String
var current_version: String
## Why the last check or install failed, for the UI. "" after a success.
var last_error: String = ""
## Staged file from the last successful install, or "".
var staged_file: String = ""


func _init(release_source: ReleaseSource, executable_path: String, version: String) -> void:
	source = release_source
	exe_path = executable_path
	current_version = version


func exe_name() -> String:
	return exe_path.get_file()


func staging_dir() -> String:
	return SwapHelper.staging_dir(exe_path)


func staged_path(asset_name: String = "") -> String:
	return SwapHelper.staged_path(exe_path, asset_name if asset_name != "" else exe_name())


func backup_path() -> String:
	return SwapHelper.backup_path(exe_path)


func script_path() -> String:
	return SwapHelper.script_path(exe_path)


## The latest release when it is newer than this build, else null. Network
## or parse failures also give null (and set last_error).
func check() -> ReleaseInfo:
	last_error = ""
	var data: Dictionary = await source.fetch_latest()
	if data.is_empty():
		last_error = source.last_error if source.last_error != "" else "Could not reach the update server."
		return null
	var info: ReleaseInfo = ReleaseInfo.from_json(data, exe_name())
	if info == null:
		last_error = "The latest release has no Windows build."
		if str(data.get("tag_name", "")).strip_edges() == "" \
				or BuildVersion.parse(str(data.get("tag_name", ""))).is_empty():
			last_error = "The latest release could not be read."
		return null
	return info if BuildVersion.is_newer(info.version, current_version) else null


## Downloads `info` into the staging folder and checks size (and SHA-256
## when the release published one). On false the running exe is untouched
## and a partial download is removed.
func install(info: ReleaseInfo) -> bool:
	last_error = ""
	staged_file = ""
	if info == null:
		return _fail("Nothing to install.")
	if not _ensure_staging():
		return _fail("Could not create the update folder.")
	_remove_staged(info.asset_name)
	var dest: String = staged_path(info.asset_name)
	var expected: String = info.sha256
	if expected == "" and info.sha_url != "":
		expected = ReleaseInfo.parse_sha256(await source.fetch_text(info.sha_url))
		if expected == "":
			return _fail("Could not read the release checksum.")
	if not await source.download(info.asset_url, dest):
		var reason: String = source.last_error if source.last_error != "" else "The download failed."
		_remove(dest)
		return _fail(reason)
	staged_file = dest
	if _size(dest) != info.asset_size:
		return _fail("The download has the wrong size.")
	if expected != "":
		if FileAccess.get_sha256(dest).to_lower() != expected:
			return _fail("The download failed its checksum.")
	return true


## Writes the swap helper for `pid` and returns its path, or "" on failure.
func prepare_swap(pid: int) -> String:
	last_error = ""
	if staged_file == "" or not FileAccess.file_exists(staged_file):
		last_error = "Nothing to install."
		return ""
	if not SwapHelper.write_script(exe_path, pid, staged_file):
		last_error = "Could not write the update helper."
		return ""
	return script_path()


## Starts the helper with `launch` (script path -> process id). On failure
## the staged file stays and the running build is unchanged.
func launch_helper(launch: Callable) -> bool:
	var path: String = script_path()
	if not FileAccess.file_exists(path):
		last_error = "Could not write the update helper."
		return false
	var pid: Variant = launch.call(path)
	if pid is int and int(pid) > 0:
		return true
	last_error = "Could not start the update helper."
	return false


## Applies a staged file immediately. Used by tests on unlocked temp files
## and as the rollback-safe swap itself. Restores the original on failure.
func apply_staged() -> bool:
	last_error = ""
	if staged_file == "" or not FileAccess.file_exists(staged_file):
		return _fail("Nothing to install.")
	if FileAccess.file_exists(backup_path()) and not _remove(backup_path()):
		return _fail("An older update is still being cleaned up.")
	if FileAccess.file_exists(exe_path) and _rename(exe_path, backup_path()) != OK:
		return _fail("Could not move the running game aside.")
	if _rename(staged_file, exe_path) != OK:
		if FileAccess.file_exists(backup_path()):
			_rename(backup_path(), exe_path)
		return _fail("Could not put the new build in place.")
	staged_file = ""
	return true


## Puts the backup exe back after a swap, dropping the new exe.
func rollback() -> bool:
	if not FileAccess.file_exists(backup_path()):
		return false
	_remove(exe_path)
	return _rename(backup_path(), exe_path) == OK


## Deletes leftover staging files and the previous exe backup.
func cleanup() -> bool:
	var ok: bool = true
	if FileAccess.file_exists(backup_path()) and not _remove(backup_path()):
		ok = false
	var dir: String = staging_dir()
	if DirAccess.dir_exists_absolute(dir):
		for f: String in DirAccess.get_files_at(dir):
			if not _remove(dir.path_join(f)):
				ok = false
		DirAccess.remove_absolute(dir)
	staged_file = ""
	return ok


## Every file move goes through here, so tests can make one fail.
func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


func _ensure_staging() -> bool:
	var dir: String = staging_dir()
	if DirAccess.dir_exists_absolute(dir):
		return true
	return DirAccess.make_dir_recursive_absolute(dir) == OK


func _fail(reason: String) -> bool:
	last_error = reason
	if staged_file != "":
		_remove(staged_file)
	staged_file = ""
	return false


func _remove_staged(asset_name: String) -> void:
	_remove(staged_path(asset_name))


static func _remove(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(path) == OK


static func _size(path: String) -> int:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1
