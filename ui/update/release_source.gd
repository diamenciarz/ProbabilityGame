class_name ReleaseSource
extends RefCounted
## Where the Updater reads releases from. The game uses GitHubReleaseSource;
## tests use a fake. Every method is a coroutine: call it with await.
## Failures return empty values, never errors.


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
