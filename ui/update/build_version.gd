class_name BuildVersion
extends RefCounted
## The game's build version (docs/versioning.md). CI writes a semver into
## application/config/version as "<major>.<minor>.<patch>+<short sha>", for
## example "0.1.142+3fa9c1d". Builds made outside CI have no version.

const SETTING: String = "application/config/version"


## The version of the running game, or "" outside CI builds.
static func current() -> String:
	return str(ProjectSettings.get_setting(SETTING, ""))


## Strips a leading "v"/"V" and surrounding space. Empty when `version` is empty.
static func normalize(version: String) -> String:
	var s: String = version.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	return s.strip_edges()


## Parses a version or release tag into comparable parts.
## Accepts "1.2.3", "v1.2.3", "1.2", "1.2.3-rc.1", "1.2.3+sha", "142",
## "142+sha" and "build-142". Returns {} when the text is not a version.
static func parse(version: String) -> Dictionary:
	var s: String = normalize(version)
	if s == "":
		return {}
	var plus: int = s.find("+")
	if plus >= 0:
		s = s.substr(0, plus)
	if s.begins_with("build-"):
		s = s.trim_prefix("build-")
	var pre: String = ""
	var dash: int = s.find("-")
	if dash >= 0:
		pre = s.substr(dash + 1)
		s = s.substr(0, dash)
		if pre == "" or not _valid_pre(pre):
			return {}
	var parts: PackedStringArray = s.split(".")
	if parts.is_empty() or parts.size() > 3:
		return {}
	var nums: Array[int] = [0, 0, 0]
	for i: int in parts.size():
		if parts[i] == "" or not parts[i].is_valid_int():
			return {}
		var n: int = parts[i].to_int()
		if n < 0 or str(n) != parts[i]:
			return {}
		nums[i] = n
	return {"major": nums[0], "minor": nums[1], "patch": nums[2], "pre": pre}


## -1 when `a` is older than `b`, 0 when they are equal or either is not a
## version, 1 when `a` is newer. Build metadata (`+sha`) is ignored.
static func compare(a: String, b: String) -> int:
	var pa: Dictionary = parse(a)
	var pb: Dictionary = parse(b)
	if pa.is_empty() or pb.is_empty():
		return 0
	for key: String in ["major", "minor", "patch"]:
		var left: int = int(pa[key])
		var right: int = int(pb[key])
		if left < right:
			return -1
		if left > right:
			return 1
	return _compare_pre(str(pa["pre"]), str(pb["pre"]))


## True when `latest` is a newer version than `current`. A build without a
## version (the editor, a local export) never updates itself.
static func is_newer(latest: String, current: String) -> bool:
	if parse(current).is_empty() or parse(latest).is_empty():
		return false
	return compare(latest, current) > 0


## Display form of a version or tag, without a leading "v". "" when empty.
static func display(version: String) -> String:
	var s: String = normalize(version)
	return s if s != "" else ""


static func _valid_pre(pre: String) -> bool:
	for part: String in pre.split("."):
		if part == "":
			return false
		for i: int in part.length():
			var c: String = part[i]
			var code: int = c.unicode_at(0)
			var ok: bool = (code >= 48 and code <= 57) or (code >= 65 and code <= 90) \
				or (code >= 97 and code <= 122) or c == "-"
			if not ok:
				return false
	return true


## Semver pre-release order: a version without a pre-release is newer than
## one with it. Numeric identifiers compare as integers; others as text.
static func _compare_pre(a: String, b: String) -> int:
	if a == b:
		return 0
	if a == "":
		return 1
	if b == "":
		return -1
	var ap: PackedStringArray = a.split(".")
	var bp: PackedStringArray = b.split(".")
	var n: int = mini(ap.size(), bp.size())
	for i: int in n:
		var c: int = _compare_pre_part(ap[i], bp[i])
		if c != 0:
			return c
	if ap.size() < bp.size():
		return -1
	if ap.size() > bp.size():
		return 1
	return 0


static func _compare_pre_part(a: String, b: String) -> int:
	var a_num: bool = a.is_valid_int()
	var b_num: bool = b.is_valid_int()
	if a_num and b_num:
		var ai: int = a.to_int()
		var bi: int = b.to_int()
		if ai < bi:
			return -1
		if ai > bi:
			return 1
		return 0
	if a_num:
		return -1
	if b_num:
		return 1
	if a < b:
		return -1
	if a > b:
		return 1
	return 0
