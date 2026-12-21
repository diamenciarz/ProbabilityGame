extends GutTest
## Updater: semver comparison, GitHub Release JSON, asset selection, error
## mapping, and Windows staging / swap-script generation, on temp files with
## a fake release source (docs/versioning.md). No network.

const DIR: String = "user://gut_updater"
const OLD_BYTES: String = "old build"
const NEW_BYTES: String = "new build, a little longer"


## Serves one release JSON and files from memory.
class FakeSource:
	extends ReleaseSource
	var latest: Dictionary = {}
	var files: Dictionary = {}
	var downloads: int = 0
	var fail_with: String = ""

	func fetch_latest() -> Dictionary:
		await _yield()
		if fail_with != "":
			last_error = fail_with
			return {}
		return latest

	func fetch_text(url: String) -> String:
		await _yield()
		if fail_with != "":
			last_error = fail_with
			return ""
		var bytes: PackedByteArray = files.get(url, PackedByteArray())
		return bytes.get_string_from_utf8()

	func download(url: String, path: String) -> bool:
		await _yield()
		downloads += 1
		if fail_with != "" or not files.has(url):
			last_error = fail_with if fail_with != "" else "The download failed."
			return false
		var folder: String = path.get_base_dir()
		if not DirAccess.dir_exists_absolute(folder):
			DirAccess.make_dir_recursive_absolute(folder)
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(files[url])
		f.close()
		return true


## Fails the `fail_on`-th file move (the move of the new exe into place).
class SecondMoveFails:
	extends Updater
	var moves: int = 0
	var fail_on: int = 2

	func _rename(from: String, to: String) -> Error:
		moves += 1
		return FAILED if moves == fail_on else super(from, to)


var exe: String
var source: FakeSource


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	exe = ProjectSettings.globalize_path(DIR.path_join("BellAndBrine.exe"))
	_write(exe, OLD_BYTES.to_utf8_buffer())
	source = FakeSource.new()


func after_each() -> void:
	_clean()


func _clean() -> void:
	_wipe(ProjectSettings.globalize_path(DIR))


func _wipe(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		for f: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(f))
		for d: String in DirAccess.get_directories_at(path):
			_wipe(path.path_join(d))
			DirAccess.remove_absolute(path.path_join(d))
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _write(path: String, bytes: PackedByteArray) -> void:
	var folder: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(folder):
		DirAccess.make_dir_recursive_absolute(folder)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## Publishes version `tag` serving `served` as the exe, with a size and
## SHA-256 that describe `described`.
func _publish(tag: String, served: String, described: String = served) -> void:
	var described_bytes: PackedByteArray = described.to_utf8_buffer()
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(described_bytes)
	var digest: String = ctx.finish().hex_encode()
	source.files["exe"] = served.to_utf8_buffer()
	source.files["sha"] = ("%s  BellAndBrine.exe\n" % digest).to_utf8_buffer()
	source.latest = {
		"tag_name": tag,
		"name": "Bell & Brine %s" % tag,
		"body": "Notes for %s" % tag,
		"draft": false,
		"prerelease": false,
		"assets": [
			{"name": "BellAndBrine.exe", "size": described_bytes.size(), "browser_download_url": "exe"},
			{"name": "BellAndBrine.exe.sha256", "size": 80, "browser_download_url": "sha"},
		],
	}


func _updater(version: String = "0.1.10+abc1234") -> Updater:
	return Updater.new(source, exe, version)


# --- Versions ------------------------------------------------------------------

func test_semver_parse_and_display() -> void:
	assert_eq(BuildVersion.normalize("v1.2.3"), "1.2.3")
	assert_eq(BuildVersion.display("v0.1.4+abc"), "0.1.4+abc")
	var p: Dictionary = BuildVersion.parse("v1.2.3-rc.1+sha")
	assert_eq(int(p["major"]), 1)
	assert_eq(int(p["minor"]), 2)
	assert_eq(int(p["patch"]), 3)
	assert_eq(str(p["pre"]), "rc.1")
	assert_true(BuildVersion.parse("").is_empty())
	assert_true(BuildVersion.parse("dev").is_empty())
	assert_eq(int(BuildVersion.parse("142+3fa9c1d")["major"]), 142)
	assert_eq(int(BuildVersion.parse("build-7")["major"]), 7)


func test_semver_compare_orders_tags_not_text() -> void:
	assert_eq(BuildVersion.compare("0.1.10", "0.1.9"), 1, "10 is newer than 9, though '10' < '9' as text")
	assert_eq(BuildVersion.compare("v1.2.3", "1.2.3+sha"), 0)
	assert_eq(BuildVersion.compare("1.2.3-rc.1", "1.2.3"), -1)
	assert_eq(BuildVersion.compare("1.2.3-rc.2", "1.2.3-rc.1"), 1)
	assert_true(BuildVersion.is_newer("v0.1.11", "0.1.10+abc1234"))
	assert_false(BuildVersion.is_newer("0.1.10", "0.1.10+bbbbbbb"))
	assert_false(BuildVersion.is_newer("9.0.0", ""), "a build without a version never updates")
	assert_false(BuildVersion.is_newer("not-a-version", "0.1.10"))


# --- JSON and assets -----------------------------------------------------------

func test_release_json_reads_tag_notes_and_exe() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var info: ReleaseInfo = ReleaseInfo.from_json(source.latest)
	assert_not_null(info)
	assert_eq(info.version, "0.1.11")
	assert_eq(info.asset_size, NEW_BYTES.length())
	assert_eq(info.notes, "Notes for v0.1.11")
	assert_eq(info.sha_url, "sha")
	assert_null(ReleaseInfo.from_json({}))
	assert_null(ReleaseInfo.from_json({"tag_name": "nightly", "assets": []}))


func test_release_json_rejects_draft_prerelease_and_missing_asset() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var draft: Dictionary = source.latest.duplicate(true)
	draft["draft"] = true
	assert_null(ReleaseInfo.from_json(draft))
	var pre: Dictionary = source.latest.duplicate(true)
	pre["prerelease"] = true
	assert_null(ReleaseInfo.from_json(pre))
	var no_exe: Dictionary = source.latest.duplicate(true)
	no_exe["assets"] = [{"name": "notes.txt", "size": 4, "browser_download_url": "n"}]
	assert_null(ReleaseInfo.from_json(no_exe))


func test_asset_selection_prefers_the_running_exe_then_default() -> void:
	var assets: Array = [
		{"name": "linux.zip", "size": 10, "browser_download_url": "l"},
		{"name": "ProbabilityGame-windows.zip", "size": 11, "browser_download_url": "z"},
		{"name": "Other.exe", "size": 12, "browser_download_url": "o"},
		{"name": "BellAndBrine.exe", "size": 13, "browser_download_url": "b"},
		{"name": "CustomGame.exe", "size": 14, "browser_download_url": "c"},
	]
	assert_eq(str(ReleaseInfo.select_windows_asset(assets, "CustomGame.exe").get("name", "")), "CustomGame.exe")
	assert_eq(str(ReleaseInfo.select_windows_asset(assets, "Missing.exe").get("name", "")), "BellAndBrine.exe")
	var no_default: Array = [
		{"name": "linux.zip", "size": 10, "browser_download_url": "l"},
		{"name": "Other.exe", "size": 12, "browser_download_url": "o"},
	]
	assert_eq(str(ReleaseInfo.select_windows_asset(no_default, "Missing.exe").get("name", "")), "Other.exe")
	var zip_only: Array = [
		{"name": "linux.zip", "size": 10, "browser_download_url": "l"},
		{"name": "game-windows.zip", "size": 11, "browser_download_url": "z"},
	]
	assert_eq(str(ReleaseInfo.select_windows_asset(zip_only).get("name", "")), "game-windows.zip")
	assert_true(ReleaseInfo.select_windows_asset([], "BellAndBrine.exe").is_empty())


func test_parse_sha256_and_github_digest() -> void:
	var hex: String = "AB".repeat(32)
	assert_eq(ReleaseInfo.parse_sha256(hex + "  BellAndBrine.exe\n"), hex.to_lower())
	assert_eq(ReleaseInfo.parse_sha256("sha256:" + hex), hex.to_lower())
	assert_eq(ReleaseInfo.parse_sha256("not a digest"), "")
	_publish("v0.1.11", NEW_BYTES)
	var with_digest: Dictionary = source.latest.duplicate(true)
	(with_digest["assets"] as Array)[0]["digest"] = "sha256:" + hex.to_lower()
	var info: ReleaseInfo = ReleaseInfo.from_json(with_digest)
	assert_eq(info.sha256, hex.to_lower())


func test_github_body_and_http_errors() -> void:
	assert_eq(GitHubReleaseSource.parse_latest_body("{\"tag_name\":\"v1.0.0\"}").get("tag_name", ""), "v1.0.0")
	assert_true(GitHubReleaseSource.parse_latest_body("").is_empty())
	assert_true(GitHubReleaseSource.parse_latest_body("[]").is_empty())
	assert_true(GitHubReleaseSource.parse_latest_body("{not json").is_empty())
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_TIMEOUT, 0), "The update check timed out.")
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_CANT_CONNECT, 0), "Could not reach the update server.")
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_SUCCESS, 404), "No published Windows release was found.")
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_SUCCESS, 403), "GitHub rate-limited the update check. Try again later.")
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_SUCCESS, 429), "GitHub rate-limited the update check. Try again later.")
	assert_eq(GitHubReleaseSource.error_for(HTTPRequest.RESULT_SUCCESS, 200), "")
	assert_eq(GitHubReleaseSource.DEFAULT_URL, "https://api.github.com/repos/diamenciarz/ProbabilityGame/releases/latest")
	for h: String in GitHubReleaseSource.api_headers():
		assert_false(h.to_lower().contains("authorization"), "no token is sent")
		assert_false(h.to_lower().contains("bearer"), "no token is sent")


# --- Check ---------------------------------------------------------------------

func test_check_offers_only_a_newer_version() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var info: ReleaseInfo = await _updater("0.1.10+abc1234").check()
	assert_not_null(info)
	assert_eq(info.version, "0.1.11")
	assert_null(await _updater("0.1.11+abc1234").check())
	assert_null(await _updater("0.1.12+abc1234").check())


func test_offline_timeout_and_http_failures_are_quiet_nulls() -> void:
	var u: Updater = _updater()
	source.fail_with = "Could not reach the update server."
	assert_null(await u.check())
	assert_eq(u.last_error, "Could not reach the update server.")
	source.fail_with = "The update check timed out."
	assert_null(await u.check())
	assert_eq(u.last_error, "The update check timed out.")
	source.fail_with = "No published Windows release was found."
	assert_null(await u.check())
	assert_eq(u.last_error, "No published Windows release was found.")
	source.fail_with = "GitHub rate-limited the update check. Try again later."
	assert_null(await u.check())
	assert_string_contains(u.last_error, "rate-limited")
	assert_eq(_read(exe), OLD_BYTES)


func test_malformed_release_is_a_quiet_null() -> void:
	source.latest = {"tag_name": "nightly", "assets": []}
	var u: Updater = _updater()
	assert_null(await u.check())
	assert_ne(u.last_error, "")
	assert_eq(_read(exe), OLD_BYTES)


# --- Staging, script, install --------------------------------------------------

func test_staging_paths_sit_beside_the_exe() -> void:
	var u: Updater = _updater()
	assert_true(u.staging_dir().ends_with("update_staging"))
	assert_true(SwapHelper.is_staged(exe, u.staged_path("BellAndBrine.exe")))
	assert_false(SwapHelper.is_staged(exe, exe))
	assert_eq(u.backup_path(), exe + ".old")


func test_windows_swap_script_waits_swaps_relaunches_and_rolls_back() -> void:
	var staged: String = SwapHelper.staged_path(exe, "BellAndBrine.exe")
	var script: String = SwapHelper.windows_script(4242, exe, staged, exe + ".old")
	assert_string_contains(script, "PID=4242")
	assert_string_contains(script, "tasklist")
	assert_string_contains(script, "goto wait")
	assert_string_contains(script, "move /Y")
	assert_string_contains(script, ":rollback")
	assert_string_contains(script, "start \"\"")
	assert_string_contains(script, exe)
	assert_string_contains(script, staged)
	assert_false(script.contains("Authorization"))
	assert_true(SwapHelper.write_script(exe, 7, staged))
	assert_true(FileAccess.file_exists(SwapHelper.script_path(exe)))
	var written: String = FileAccess.get_file_as_string(SwapHelper.script_path(exe))
	assert_string_contains(written, "PID=7")


func test_install_stages_the_new_exe_without_touching_the_running_one() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	assert_true(await u.install(info), u.last_error)
	assert_eq(_read(exe), OLD_BYTES, "the running exe stays in place until the helper swaps")
	assert_eq(_read(u.staged_file), NEW_BYTES)
	assert_true(SwapHelper.is_staged(exe, u.staged_file))
	assert_ne(u.prepare_swap(99), "")
	assert_true(FileAccess.file_exists(u.script_path()))
	assert_true(u.apply_staged(), u.last_error)
	assert_eq(_read(exe), NEW_BYTES)
	assert_eq(_read(u.backup_path()), OLD_BYTES)
	assert_true(u.cleanup())
	assert_false(FileAccess.file_exists(u.backup_path()))
	assert_false(DirAccess.dir_exists_absolute(u.staging_dir()))


func test_wrong_checksum_keeps_the_original() -> void:
	_publish("v0.1.11", NEW_BYTES, NEW_BYTES.reverse())
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	assert_false(await u.install(info))
	assert_string_contains(u.last_error, "checksum")
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.staged_path("BellAndBrine.exe")))


func test_wrong_size_keeps_the_original() -> void:
	_publish("v0.1.11", NEW_BYTES + "!", NEW_BYTES)
	var u: Updater = _updater()
	assert_false(await u.install(await u.check()))
	assert_string_contains(u.last_error, "size")
	assert_eq(_read(exe), OLD_BYTES)


func test_failed_download_keeps_the_original() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	source.files.erase("exe")
	assert_false(await u.install(info))
	assert_eq(source.downloads, 1)
	assert_eq(_read(exe), OLD_BYTES)


func test_swap_restores_the_original_when_the_new_exe_cannot_move_in() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: SecondMoveFails = SecondMoveFails.new(source, exe, "0.1.10+abc1234")
	assert_true(await u.install(await u.check()), u.last_error)
	assert_false(u.apply_staged())
	assert_eq(u.moves, 3, "aside, in (fails), back")
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.backup_path()))


func test_swap_stops_before_moving_when_the_running_exe_cannot_move() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: SecondMoveFails = SecondMoveFails.new(source, exe, "0.1.10+abc1234")
	u.fail_on = 1
	assert_true(await u.install(await u.check()), u.last_error)
	assert_false(u.apply_staged())
	assert_eq(_read(exe), OLD_BYTES)


func test_failed_helper_launch_leaves_the_running_build() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: Updater = _updater()
	assert_true(await u.install(await u.check()))
	assert_ne(u.prepare_swap(1), "")
	assert_false(u.launch_helper(func(_path: String) -> int: return -1))
	assert_eq(_read(exe), OLD_BYTES)
	assert_string_contains(u.last_error, "helper")


func test_helper_launch_starts_the_script() -> void:
	_publish("v0.1.11", NEW_BYTES)
	var u: Updater = _updater()
	assert_true(await u.install(await u.check()))
	assert_ne(u.prepare_swap(1), "")
	var launched: Array[String] = []
	assert_true(u.launch_helper(func(path: String) -> int:
		launched.append(path)
		return 1234))
	assert_eq(launched, [u.script_path()])
	assert_eq(_read(exe), OLD_BYTES)


func test_updates_never_run_headless() -> void:
	assert_false(UpdateFlow.allowed())
	assert_eq(UpdateFlow.blocked_reason(), "Updates only work in the Windows build.")


func test_settings_button_checks_without_network_in_tests() -> void:
	var app: MenuApp = (load("res://tests/helpers/menu_fixture.gd") as GDScript).call(&"make_app")
	add_child_autofree(app)
	var screen: MenuScreen = app.push(&"settings")
	var b: Button = screen.find_child("CheckUpdatesButton", true, false) as Button
	var status: Label = screen.find_child("UpdateStatusLabel", true, false) as Label
	assert_not_null(b)
	assert_not_null(screen.find_child("UpdateVersionLabel", true, false))
	assert_not_null(screen.find_child("InstallUpdateButton", true, false))
	assert_not_null(screen.find_child("UpdateNotesLabel", true, false))
	b.pressed.emit()
	assert_eq(status.text, "Updates only work in the Windows build.")
	assert_eq(app.updates.get_child_count(), 2, "no HTTPRequest was made")


func test_title_screen_has_an_unobtrusive_update_label() -> void:
	var app: MenuApp = (load("res://tests/helpers/menu_fixture.gd") as GDScript).call(&"make_app")
	add_child_autofree(app)
	var screen: MenuScreen = app.push(&"title")
	assert_not_null(screen.find_child("UpdateLabel", true, false))
	var label: Label = screen.find_child("UpdateLabel", true, false) as Label
	assert_eq(label.text, "")
