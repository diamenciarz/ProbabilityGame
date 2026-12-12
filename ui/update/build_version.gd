class_name BuildVersion
extends RefCounted
## The game's build version (docs/versioning.md). CI writes it into
## application/config/version as "<build>+<short sha>", for example
## "142+3fa9c1d". Builds made outside CI have no version and count as build 0.

const SETTING: String = "application/config/version"
const TAG_PREFIX: String = "build-"


## The version of the running game, or "" outside CI builds.
static func current() -> String:
	return str(ProjectSettings.get_setting(SETTING, ""))


## Build number of a version string ("142+3fa9c1d" -> 142). 0 when it has none.
static func build_number(version: String) -> int:
	var head: String = version.get_slice("+", 0).strip_edges()
	return head.to_int() if head.is_valid_int() and head.to_int() > 0 else 0


## Build number of a release tag ("build-142" -> 142). 0 when it is not one.
static func build_from_tag(tag: String) -> int:
	if not tag.begins_with(TAG_PREFIX):
		return 0
	return build_number(tag.trim_prefix(TAG_PREFIX))


## True when `latest_build` is newer than the build in `current_version`.
## A build without a version (0) never updates itself.
static func is_newer(latest_build: int, current_version: String) -> bool:
	var mine: int = build_number(current_version)
	return mine > 0 and latest_build > mine
