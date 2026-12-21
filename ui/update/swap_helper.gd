class_name SwapHelper
extends RefCounted
## Staging paths and the Windows swap-and-relaunch script (docs/versioning.md).
## The running exe stays locked, so the new file is downloaded beside it and
## a helper waits for this process to exit, swaps, and starts the new build.
## Tests generate the script and exercise staging on temp files; they never
## run the helper.

const STAGING_DIR_NAME: String = "update_staging"
const SCRIPT_NAME: String = "apply_update.bat"
const BACKUP_SUFFIX: String = ".old"


## Folder next to the exe that holds the downloaded build and the helper.
static func staging_dir(exe_path: String) -> String:
	return exe_path.get_base_dir().path_join(STAGING_DIR_NAME)


## Where the downloaded asset is written.
static func staged_path(exe_path: String, asset_name: String) -> String:
	var name: String = asset_name.strip_edges()
	if name == "":
		name = exe_path.get_file()
	return staging_dir(exe_path).path_join(name)


static func script_path(exe_path: String) -> String:
	return staging_dir(exe_path).path_join(SCRIPT_NAME)


static func backup_path(exe_path: String) -> String:
	return exe_path + BACKUP_SUFFIX


## True when `path` sits inside the staging folder of `exe_path`.
static func is_staged(exe_path: String, path: String) -> bool:
	var staging: String = staging_dir(exe_path).replace("\\", "/").rstrip("/")
	var candidate: String = path.replace("\\", "/")
	return candidate == staging or candidate.begins_with(staging + "/")


## Windows .bat that waits for `pid`, swaps `staged` into `exe`, relaunches,
## and puts the original back if the swap fails. Paths are quoted.
static func windows_script(pid: int, exe: String, staged: String, backup: String) -> String:
	var lines: PackedStringArray = PackedStringArray([
		"@echo off",
		"setlocal EnableExtensions",
		"set \"EXE=%s\"" % _bat(exe),
		"set \"STAGED=%s\"" % _bat(staged),
		"set \"BACKUP=%s\"" % _bat(backup),
		"set \"PID=%d\"" % pid,
		"if \"%PID%\"==\"0\" goto swap",
		":wait",
		"tasklist /FI \"PID eq %PID%\" 2>nul | find \"%PID%\" >nul",
		"if %ERRORLEVEL%==0 (",
		"  timeout /t 1 /nobreak >nul",
		"  goto wait",
		")",
		":swap",
		"if exist \"%BACKUP%\" del /f /q \"%BACKUP%\"",
		"move /Y \"%EXE%\" \"%BACKUP%\"",
		"if errorlevel 1 goto restore_running",
		"move /Y \"%STAGED%\" \"%EXE%\"",
		"if errorlevel 1 goto rollback",
		"start \"\" \"%EXE%\"",
		"del /f /q \"%BACKUP%\" >nul 2>&1",
		"goto cleanup",
		":rollback",
		"if exist \"%BACKUP%\" move /Y \"%BACKUP%\" \"%EXE%\"",
		":restore_running",
		"if exist \"%EXE%\" start \"\" \"%EXE%\"",
		":cleanup",
		"del /f /q \"%~f0\"",
	])
	return "\r\n".join(lines) + "\r\n"


## Writes the helper next to the staged build. False when the folder or
## file cannot be created.
static func write_script(exe_path: String, pid: int, staged: String) -> bool:
	var dir: String = staging_dir(exe_path)
	if not DirAccess.dir_exists_absolute(dir):
		if DirAccess.make_dir_recursive_absolute(dir) != OK:
			return false
	var path: String = script_path(exe_path)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(windows_script(pid, exe_path, staged, backup_path(exe_path)))
	f.close()
	return FileAccess.file_exists(path)


## Command and arguments that start the helper detached on Windows.
static func launch_args(exe_path: String) -> PackedStringArray:
	return PackedStringArray(["/C", "start", "", "/MIN", script_path(exe_path)])


static func _bat(path: String) -> String:
	return path.replace("\"", "")
