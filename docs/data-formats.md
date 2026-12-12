# Data formats

Game content is stored as Godot `Resource` files (`.tres`). Each kind of content has a typed Resource class in `core/data/`, so designers can create and edit content in the inspector without writing code: in the FileSystem dock, right-click a folder under `data/`, choose **New > Resource**, and pick the class.

Every content type has an `id` (`StringName`). Ids are stable keys used in saves, network messages and references from other data, so do not rename one after it has shipped. File names should match the id (`data/dice/d6.tres` has id `d6`).

## DiceData

`core/data/dice_data.gd`, stored in `data/dice/`.

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | `StringName` | Stable id. |
| `display_name` | `String` | Name shown to players. |
| `faces` | `PackedInt32Array` | Value on each face, in face order. A standard d6 is `[1, 2, 3, 4, 5, 6]`. Faces can repeat or be any integer. |
| `icon` | `Texture2D` | Optional icon. |

`roll(rng: SimRng) -> int` picks a face uniformly using the simulation RNG and returns its value.

Sample: `data/dice/d6.tres`.

## CardData

`core/data/card_data.gd`, stored in `data/cards/`.

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | `StringName` | Stable id. |
| `display_name` | `String` | Name shown to players. |
| `description` | `String` | Rules text. |
| `dice` | `Array[DiceData]` | Dice rolled when the card is played. |
| `category` | `StringName` | `arts`, `rites` or `calls`. Sets the frame and rules hooks; categories do not share cooldowns. |
| `cooldown_seconds` | `float` | How long the card's hand slot stays locked after the card executes. |
| `telegraph_seconds` | `float` | Delay between the telegraph and the effect. |
| `range_hexes` | `int` | Range in hexes; 0 means self only. |
| `icon` | `Texture2D` | Optional icon. |

Sample: `data/cards/strike.tres`.

## Folders without classes yet

`data/classes/`, `data/enemies/` and `data/encounters/` exist for the content types that come next. Each will get a Resource class in `core/data/` and a section here when it is added.

## Tests

`tests/unit/test_data_resources.gd` loads the sample files and checks their fields, and loads every `.tres` in `data/dice/` and `data/cards/` so a broken content file fails CI.
