extends GutTest
## Updater: version comparison and the download, verify and swap steps, on
## temp files with a fake release source (docs/versioning.md). No network.

const DIR: String = "user://gut_updater"
const OLD_BYTES: String = "old build"
const NEW_BYTES: String = "new build, a little longer"


## Serves one release JSON and files from memory.
class FakeSource:
	extends ReleaseSource
	var latest: Dictionary = {}
	var files: Dictionary = {}
	var downloads: int = 0

	func fetch_latest() -> Dictionary:
		await _yield()
		return latest

	func fetch_text(url: String) -> String:
		await _yield()
		var bytes: PackedByteArray = files.get(url, PackedByteArray())
		return bytes.get_string_from_utf8()

	func download(url: String, path: String) -> bool:
		await _yield()
		downloads += 1
		if not files.has(url):
			return false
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
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))


func _write(path: String, bytes: PackedByteArray) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## Publishes build `build` serving `served` as the exe, with a size and
## SHA-256 that describe `described`.
func _publish(build: int, served: String, described: String = served) -> void:
	var described_bytes: PackedByteArray = described.to_utf8_buffer()
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(described_bytes)
	var digest: String = ctx.finish().hex_encode()
	source.files["exe"] = served.to_utf8_buffer()
	source.files["sha"] = ("%s  BellAndBrine.exe\n" % digest).to_utf8_buffer()
	source.latest = {
		"tag_name": "build-%d" % build,
		"name": "Bell & Brine %d" % build,
		"assets": [
			{"name": "BellAndBrine.exe", "size": described_bytes.size(), "browser_download_url": "exe"},
			{"name": "BellAndBrine.exe.sha256", "size": 80, "browser_download_url": "sha"},
		],
	}


func _updater(version: String = "10+abc1234") -> Updater:
	return Updater.new(source, exe, version)


# --- Versions ------------------------------------------------------------------

func test_build_numbers_from_versions_and_tags() -> void:
	assert_eq(BuildVersion.build_number("142+3fa9c1d"), 142)
	assert_eq(BuildVersion.build_number("7"), 7)
	assert_eq(BuildVersion.build_number(""), 0)
	assert_eq(BuildVersion.build_number("dev"), 0)
	assert_eq(BuildVersion.build_from_tag("build-142"), 142)
	assert_eq(BuildVersion.build_from_tag("v142"), 0)


func test_newer_compares_build_numbers_not_text() -> void:
	assert_true(BuildVersion.is_newer(10, "9+aaaaaaa"))
	assert_false(BuildVersion.is_newer(9, "10+aaaaaaa"), "9 is older than 10, though '9' > '10' as text")
	assert_false(BuildVersion.is_newer(10, "10+bbbbbbb"))
	assert_false(BuildVersion.is_newer(500, ""), "a build without a version never updates")


func test_release_json_needs_both_assets() -> void:
	_publish(11, NEW_BYTES)
	var info: ReleaseInfo = ReleaseInfo.from_json(source.latest)
	assert_not_null(info)
	assert_eq(info.build, 11)
	assert_eq(info.exe_size, NEW_BYTES.length())
	var no_sha: Dictionary = source.latest.duplicate(true)
	(no_sha["assets"] as Array).pop_back()
	assert_null(ReleaseInfo.from_json(no_sha))
	assert_null(ReleaseInfo.from_json({}))


func test_parse_sha256() -> void:
	var hex: String = "AB".repeat(32)
	assert_eq(ReleaseInfo.parse_sha256(hex + "  BellAndBrine.exe\n"), hex.to_lower())
	assert_eq(ReleaseInfo.parse_sha256("not a digest"), "")


# --- Check ---------------------------------------------------------------------

func test_check_offers_only_a_newer_build() -> void:
	_publish(11, NEW_BYTES)
	var info: ReleaseInfo = await _updater("10+abc1234").check()
	assert_not_null(info)
	assert_eq(info.build, 11)
	assert_null(await _updater("11+abc1234").check())
	assert_null(await _updater("12+abc1234").check())


func test_network_failure_is_a_quiet_null() -> void:
	var u: Updater = _updater()
	assert_null(await u.check())
	assert_ne(u.last_error, "")
	assert_eq(_read(exe), OLD_BYTES)


# --- Install and swap -------------------------------------------------------------

func test_install_swaps_in_the_new_exe_and_keeps_the_old_one_aside() -> void:
	_publish(11, NEW_BYTES)
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	assert_true(await u.install(info), u.last_error)
	assert_eq(_read(exe), NEW_BYTES)
	assert_eq(_read(u.old_path()), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.new_path()))
	assert_true(u.cleanup_old())
	assert_false(FileAccess.file_exists(u.old_path()))


func test_wrong_checksum_keeps_the_original() -> void:
	_publish(11, NEW_BYTES, NEW_BYTES.reverse())
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	assert_false(await u.install(info))
	assert_string_contains(u.last_error, "checksum")
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.new_path()))
	assert_false(FileAccess.file_exists(u.old_path()))


func test_wrong_size_keeps_the_original() -> void:
	_publish(11, NEW_BYTES + "!", NEW_BYTES)
	var u: Updater = _updater()
	assert_false(await u.install(await u.check()))
	assert_string_contains(u.last_error, "size")
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.new_path()))


func test_failed_download_keeps_the_original() -> void:
	_publish(11, NEW_BYTES)
	var u: Updater = _updater()
	var info: ReleaseInfo = await u.check()
	source.files.erase("exe")
	assert_false(await u.install(info))
	assert_eq(source.downloads, 1)
	assert_eq(_read(exe), OLD_BYTES)


func test_swap_restores_the_original_when_the_new_exe_cannot_move_in() -> void:
	_publish(11, NEW_BYTES)
	var u: SecondMoveFails = SecondMoveFails.new(source, exe, "10+abc1234")
	assert_false(await u.install(await u.check()))
	assert_eq(u.moves, 3, "aside, in (fails), back")
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.old_path()))
	assert_false(FileAccess.file_exists(u.new_path()))


func test_swap_stops_before_moving_when_the_running_exe_cannot_move() -> void:
	_publish(11, NEW_BYTES)
	var u: SecondMoveFails = SecondMoveFails.new(source, exe, "10+abc1234")
	u.fail_on = 1
	assert_false(await u.install(await u.check()))
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.new_path()))


func test_failed_relaunch_rolls_back() -> void:
	_publish(11, NEW_BYTES)
	var u: Updater = _updater()
	assert_true(await u.install(await u.check()))
	assert_false(u.relaunch(func(_path: String) -> int: return -1))
	assert_eq(_read(exe), OLD_BYTES)
	assert_false(FileAccess.file_exists(u.old_path()))


func test_relaunch_starts_the_swapped_exe() -> void:
	_publish(11, NEW_BYTES)
	var u: Updater = _updater()
	assert_true(await u.install(await u.check()))
	var launched: Array[String] = []
	assert_true(u.relaunch(func(path: String) -> int:
		launched.append(path)
		return 1234))
	assert_eq(launched, [exe])
	assert_eq(_read(exe), NEW_BYTES)


func test_updates_never_run_headless() -> void:
	assert_false(UpdateFlow.allowed())


func test_settings_button_checks_without_network_in_tests() -> void:
	var app: MenuApp = (load("res://tests/helpers/menu_fixture.gd") as GDScript).call(&"make_app")
	add_child_autofree(app)
	var screen: MenuScreen = app.push(&"settings")
	var b: Button = screen.find_child("CheckUpdatesButton", true, false) as Button
	var status: Label = screen.find_child("UpdateStatusLabel", true, false) as Label
	assert_not_null(b)
	assert_not_null(screen.find_child("UpdateVersionLabel", true, false))
	b.pressed.emit()
	assert_eq(status.text, "Updates only work in the Windows build.")
	assert_eq(app.updates.get_child_count(), 2, "no HTTPRequest was made")
