class_name ReleaseInfo
extends RefCounted
## One published build, read from the GitHub "latest release" JSON
## (docs/versioning.md). A release must carry the exe and its .sha256 file.

const EXE_NAME: String = "BellAndBrine.exe"
const SHA_NAME: String = "BellAndBrine.exe.sha256"

var tag: String = ""
var build: int = 0
var title: String = ""
var exe_url: String = ""
var exe_size: int = 0
var sha_url: String = ""


## Parses the release JSON. Returns null when anything needed is missing.
static func from_json(data: Dictionary) -> ReleaseInfo:
	var info: ReleaseInfo = ReleaseInfo.new()
	info.tag = str(data.get("tag_name", ""))
	info.build = BuildVersion.build_from_tag(info.tag)
	info.title = str(data.get("name", info.tag))
	var assets: Variant = data.get("assets", [])
	if assets is Array:
		for a: Variant in assets:
			if not a is Dictionary:
				continue
			var asset: Dictionary = a
			var url: String = str(asset.get("browser_download_url", ""))
			match str(asset.get("name", "")):
				EXE_NAME:
					info.exe_url = url
					var size: Variant = asset.get("size", 0)
					info.exe_size = int(size) if (size is int or size is float) else 0
				SHA_NAME:
					info.sha_url = url
	if info.build <= 0 or info.exe_url == "" or info.exe_size <= 0 or info.sha_url == "":
		return null
	return info


## The hex digest from a sha256sum line ("<hex>  BellAndBrine.exe"), lower
## case, or "" when the text is not one.
static func parse_sha256(text: String) -> String:
	var digest: String = text.strip_edges().get_slice(" ", 0).to_lower()
	if digest.length() != 64 or not digest.is_valid_hex_number():
		return ""
	return digest
