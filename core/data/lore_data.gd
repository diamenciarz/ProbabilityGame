class_name LoreData
extends Resource
## A Codex lore entry (codex.md, Lore). Stored in data/lore/. Short, at most
## about 150 words.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var codex_text: String = ""
## District or place it belongs to, used by the Codex Lore filter.
@export var place: String = ""
## Campaign night that unlocks it (0 = not tied to a night).
@export var night: int = 0
## Shown while Locked, for example "Reach Night 2 in the campaign".
@export var unlock_hint: String = ""
## Known from the start (city basics).
@export var always_known: bool = false
@export var icon: Texture2D
