class_name ReleaseSource
extends RefCounted
## Where the Updater reads releases from. The game uses GitHubReleaseSource;
## tests use a fake. Every method is a coroutine: call it with await.
## Failures return empty values, never errors.

## Why the last call failed, for the UI. "" after a success.
var last_error: String = ""
## HTTP status of the last call, or 0 when none was made.
var last_code: int = 0


## The latest release JSON, or {} on any failure.
func fetch_latest() -> Dictionary:
	await _yield()
	return {}


## A small text file (the .sha256), or "" on any failure.
func fetch_text(_url: String) -> String:
	await _yield()
	return ""


## Downloads `url` to the file at `path`. False on any failure.
func download(_url: String, _path: String) -> bool:
	await _yield()
	return false


## Lets a subclass without real I/O still be a coroutine.
func _yield() -> void:
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	if loop != null:
		await loop.process_frame
