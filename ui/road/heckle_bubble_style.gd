class_name HeckleBubbleStyle
extends Resource
## How a heckle bubble looks (onboarding.md 4.3). Art owns the file
## (`res://data/art/heckle_bubble_style.tres`); HeckleBubble and HeckleLayer
## read it and never hard-code a look, so a reskin is a data edit.

const PATH: String = "res://data/art/heckle_bubble_style.tres"

## The painted bubble, a nine-patch drawn at `frame_scale` with its pointer
## in the lower-left margins (art-audio guide 27). Null uses
## AssetLookup.heckle_bubble(); with no painting at all, `panel` is drawn.
@export var frame: Texture2D
@export var frame_scale: float = 0.5
## Patch margins (left, top, right, bottom), in texture pixels.
@export var frame_margin: Vector4i = AssetLookup.HECKLE_BUBBLE_MARGIN
## Text padding inside the frame (left, top, right, bottom), in texture pixels.
@export var frame_content_margin: Vector4i = AssetLookup.HECKLE_BUBBLE_CONTENT_MARGIN
## The pointer's tip, in texture pixels from the frame's top left.
@export var frame_tip: Vector2 = AssetLookup.HECKLE_BUBBLE_TIP
## The fallback frame when there is no painting: a pale rounded panel with a
## dark outline.
@export var panel: StyleBox
## The frame of the small speech icon a bubble shrinks to when no side of its
## enemy is clear. Null uses `panel`.
@export var icon_panel: StyleBox
## Drawn inside the shrunk icon. Null shows `icon_text` instead.
@export var icon: Texture2D
@export var icon_text: String = "..."
@export var font: Font
@export var font_size: int = 18
@export var font_colour: Color = Color("#2B2320")
## Widest a bubble grows before its line wraps, in screen pixels.
@export var max_width: float = 280.0
## The watcher's tag: a square in their ring colour (art-audio guide 4.5).
@export var tag_size: float = 12.0
## Space between the enemy's body and the bubble.
@export var gap: float = 8.0
## Half the enemy's body, in hex widths, which a bubble keeps clear of.
@export var body_radius: float = 0.45
## Size of the shrunk icon.
@export var icon_size: Vector2 = Vector2(36, 30)


static var _cache: HeckleBubbleStyle


## The painting to draw, or null when there is none.
func frame_texture() -> Texture2D:
	return frame if frame != null else AssetLookup.heckle_bubble()


## The shipped style, or the defaults above when the file is missing.
static func load_default() -> HeckleBubbleStyle:
	if _cache == null:
		_cache = load(PATH) as HeckleBubbleStyle if ResourceLoader.exists(PATH) else null
		if _cache == null:
			_cache = HeckleBubbleStyle.new()
	return _cache
