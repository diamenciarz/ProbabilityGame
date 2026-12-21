class_name ReleaseInfo
extends RefCounted
## One published Windows build, read from the GitHub "latest release" JSON
## (docs/versioning.md). A release counts when it has a usable .exe asset.

const DEFAULT_EXE_NAME: String = "BellAndBrine.exe"
const WINDOWS_ZIP_HINTS: PackedStringArray = ["windows", "win64", "win32", "win-"]

var tag: String = ""
var version: String = ""
var title: String = ""
var notes: String = ""
var asset_name: String = ""
var asset_url: String = ""
var asset_size: int = 0
var sha256: String = ""
var sha_url: String = ""
var is_zip: bool = false


## Parses the release JSON. `preferred_exe` is the running executable's file
## name. Returns null when the release is a draft, a pre-release, has no
## version tag, or has no Windows asset.
static func from_json(data: Dictionary, preferred_exe: String = DEFAULT_EXE_NAME) -> ReleaseInfo:
	if data.is_empty():
		return null
	if bool(data.get("draft", false)) or bool(data.get("prerelease", false)):
		return null
	var info: ReleaseInfo = ReleaseInfo.new()
	info.tag = str(data.get("tag_name", "")).strip_edges()
	info.version = BuildVersion.normalize(info.tag)
	if BuildVersion.parse(info.version).is_empty():
		return null
	info.title = str(data.get("name", info.tag)).strip_edges()
	if info.title == "":
		info.title = info.tag
	info.notes = str(data.get("body", "")).strip_edges()
	var assets: Variant = data.get("assets", [])
	if not assets is Array:
		return null
	var chosen: Dictionary = select_windows_asset(assets, preferred_exe)
	if chosen.is_empty():
		return null
	info.asset_name = str(chosen.get("name", ""))
	info.asset_url = str(chosen.get("browser_download_url", ""))
	var size: Variant = chosen.get("size", 0)
	info.asset_size = int(size) if (size is int or size is float) else 0
	info.is_zip = info.asset_name.to_lower().ends_with(".zip")
	if info.is_zip:
		return null
	info.sha256 = digest_sha256(str(chosen.get("digest", "")))
	var sidecar: Dictionary = find_sidecar(assets, info.asset_name)
	if not sidecar.is_empty():
		info.sha_url = str(sidecar.get("browser_download_url", ""))
		if info.sha256 == "":
			info.sha256 = digest_sha256(str(sidecar.get("digest", "")))
	if info.asset_url == "" or info.asset_size <= 0:
		return null
	return info


## Picks the Windows asset: the running exe's name, then BellAndBrine.exe,
## then another .exe, then a Windows .zip. Empty when none match.
static func select_windows_asset(assets: Array, preferred_exe: String = DEFAULT_EXE_NAME) -> Dictionary:
	var preferred: String = preferred_exe.strip_edges()
	if preferred == "":
		preferred = DEFAULT_EXE_NAME
	var exact: Dictionary = {}
	var default_exe: Dictionary = {}
	var any_exe: Dictionary = {}
	var zip_asset: Dictionary = {}
	for a: Variant in assets:
		if not a is Dictionary:
			continue
		var asset: Dictionary = a
		var name: String = str(asset.get("name", "")).strip_edges()
		if name == "":
			continue
		var lower: String = name.to_lower()
		if lower.ends_with(".sha256") or lower.ends_with(".sha256sum"):
			continue
		if lower == preferred.to_lower():
			exact = asset
		elif lower == DEFAULT_EXE_NAME.to_lower():
			default_exe = asset
		elif lower.ends_with(".exe") and not lower.ends_with(".console.exe"):
			if any_exe.is_empty():
				any_exe = asset
		elif lower.ends_with(".zip") and _looks_like_windows_zip(lower):
			if zip_asset.is_empty():
				zip_asset = asset
	if not exact.is_empty():
		return exact
	if not default_exe.is_empty():
		return default_exe
	if not any_exe.is_empty():
		return any_exe
	return zip_asset


## The `.sha256` sidecar for `asset_name`, or {}.
static func find_sidecar(assets: Array, asset_name: String) -> Dictionary:
	var want: PackedStringArray = [
		(asset_name + ".sha256").to_lower(),
		(asset_name + ".sha256sum").to_lower(),
		"sha256sums",
		"sha256sums.txt",
	]
	for a: Variant in assets:
		if not a is Dictionary:
			continue
		var asset: Dictionary = a
		var lower: String = str(asset.get("name", "")).strip_edges().to_lower()
		if want.has(lower):
			return asset
	return {}


## Hex digest from a GitHub asset digest ("sha256:<hex>") or a sha256sum
## line ("<hex>  file"), lower case, or "" when the text is not one.
static func parse_sha256(text: String) -> String:
	var digest: String = digest_sha256(text)
	if digest != "":
		return digest
	digest = text.strip_edges().get_slice(" ", 0).to_lower()
	if digest.begins_with("sha256:"):
		digest = digest.trim_prefix("sha256:")
	if digest.length() != 64 or not digest.is_valid_hex_number():
		return ""
	return digest


## The hex part of a "sha256:<hex>" digest, or "" when it is not one.
static func digest_sha256(digest: String) -> String:
	var text: String = digest.strip_edges().to_lower()
	if text.begins_with("sha256:"):
		text = text.trim_prefix("sha256:")
	if text.length() != 64 or not text.is_valid_hex_number():
		return ""
	return text


static func _looks_like_windows_zip(lower_name: String) -> bool:
	for hint: String in WINDOWS_ZIP_HINTS:
		if lower_name.contains(hint):
			return true
	return lower_name.ends_with(".zip") and not lower_name.contains("linux") \
		and not lower_name.contains("macos") and not lower_name.contains("osx")
