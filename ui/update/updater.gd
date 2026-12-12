class_name Updater
extends RefCounted
## Update logic with no UI (docs/versioning.md): find a newer release, then
## download, verify and swap the exe. The release source and the exe path
## are injected, so tests run it on temp files with a fake source.
##
## Swap: the new exe is downloaded next to the running one as
## "<exe>.new", checked against the release's size and SHA-256, then the
## running exe is renamed to "<exe>.old" (Windows allows renaming a running
## exe) and the new one is moved into its place. Any failure puts the
## original back. The next start deletes "<exe>.old".

var source: ReleaseSource
var exe_path: String
var current_version: String
## Why the last check or install failed, for the UI. "" after a success.
var last_error: String = ""


func _init(release_source: ReleaseSource, executable_path: String, version: String) -> void:
	source = release_source
	exe_path = executable_path
	current_version = version


func new_path() -> String:
	return exe_path + ".new"


func old_path() -> String:
	return exe_path + ".old"


## The latest release when it is newer than this build, else null. Network
## or parse failures also give null (and set last_error).
func check() -> ReleaseInfo:
	last_error = ""
	var data: Dictionary = await source.fetch_latest()
	if data.is_empty():
		last_error = "Could not reach the update server."
		return null
	var info: ReleaseInfo = ReleaseInfo.from_json(data)
	if info == null:
		last_error = "The latest release is incomplete."
		return null
	return info if BuildVersion.is_newer(info.build, current_version) else null


## Downloads `info` to <exe>.new, verifies it and swaps it in. On false the
## original exe is in place and no .new file is left behind.
func install(info: ReleaseInfo) -> bool:
	last_error = ""
	_remove(new_path())
	var expected: String = ReleaseInfo.parse_sha256(await source.fetch_text(info.sha_url))
	if expected == "":
		return _fail("Could not read the release checksum.")
	if not await source.download(info.exe_url, new_path()):
		return _fail("The download failed.")
	if _size(new_path()) != info.exe_size:
		return _fail("The download has the wrong size.")
	if FileAccess.get_sha256(new_path()).to_lower() != expected:
		return _fail("The download failed its checksum.")
	return swap()


## Moves <exe> to <exe>.old and <exe>.new to <exe>. Restores <exe> if the
## second move fails.
func swap() -> bool:
	if not FileAccess.file_exists(new_path()):
		return _fail("Nothing to install.")
	if FileAccess.file_exists(old_path()) and not _remove(old_path()):
		return _fail("An older update is still being cleaned up.")
	if _rename(exe_path, old_path()) != OK:
		return _fail("Could not move the running game aside.")
	if _rename(new_path(), exe_path) != OK:
		_rename(old_path(), exe_path)
		return _fail("Could not put the new build in place.")
	return true


## Puts <exe>.old back as <exe> after a swap, dropping the new exe.
func rollback() -> bool:
	if not FileAccess.file_exists(old_path()):
		return false
	_remove(exe_path)
	return _rename(old_path(), exe_path) == OK


## Starts the swapped-in exe with `launch` (exe path -> process id, as
## OS.create_process). On failure rolls back and returns false; the caller
## keeps running. On true the caller should quit.
func relaunch(launch: Callable) -> bool:
	var pid: Variant = launch.call(exe_path)
	if pid is int and int(pid) > 0:
		return true
	rollback()
	last_error = "Could not start the new build."
	return false


## Deletes <exe>.old left by the previous update. True when none is left.
func cleanup_old() -> bool:
	return not FileAccess.file_exists(old_path()) or _remove(old_path())


## Every file move goes through here, so tests can make one fail.
func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


func _fail(reason: String) -> bool:
	last_error = reason
	_remove(new_path())
	return false


static func _remove(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(path) == OK


static func _size(path: String) -> int:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1
