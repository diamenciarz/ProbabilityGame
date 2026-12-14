class_name StoryPanelData
extends Resource
## One painted panel of a story sequence. The picture is a description until
## art exists; the caption is the line the player reads (and the narration).

@export_multiline var picture: String = ""
@export_multiline var caption: String = ""
## The painting under res://assets/story/, without .png (night1/intro_choir).
## Empty: the sequence's numbered panel (AssetLookup.STORY_SEQUENCES).
@export var art: String = ""
## How long the panel stays before the next one; 0 waits for Continue.
@export var seconds: float = 0.0
## The slow camera move over the panel: zoom (1 = the whole picture) and the
## point kept in the middle (0 to 1 across and down), from the first frame
## to the last.
@export var zoom_from: float = 1.0
@export var zoom_to: float = 1.0
@export var focus_from: Vector2 = Vector2(0.5, 0.5)
@export var focus_to: Vector2 = Vector2(0.5, 0.5)


## The camera at `t` (0 to 1 through the panel): {zoom, offset}, where offset
## is the picture's top left relative to a frame of `size`, clamped so the
## picture always covers the frame.
func camera(t: float, size: Vector2) -> Dictionary:
	var k: float = smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))
	var z: float = maxf(1.0, lerpf(zoom_from, zoom_to, k))
	var focus: Vector2 = focus_from.lerp(focus_to, k)
	var scaled: Vector2 = size * z
	var off: Vector2 = size * 0.5 - focus * scaled
	off.x = clampf(off.x, size.x - scaled.x, 0.0)
	off.y = clampf(off.y, size.y - scaled.y, 0.0)
	return {"zoom": z, "offset": off}
