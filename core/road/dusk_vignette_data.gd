class_name DuskVignetteData
extends Resource
## The short dusk vignette before a later night's story intro (onboarding.md
## 5): one shot per hero in the party, at work or on their way, then the
## party together at the night's meeting spot. Not played; about 20 s. One
## file per night, `data/dusk/night_<n>.tres`; a night without a file has no
## vignette. A hero with no caption or painting gets the default line and a
## plain card, so a night can ship its file before its art.

const DIR: String = "res://data/dusk"

@export var night: int = 2
## The night's meeting spot, shown on the last shot.
@export_multiline var meeting_spot: String = ""
## How long the whole vignette runs, split evenly between its shots.
@export var total_seconds: float = 20.0
## Class id -> that hero's line. Missing ids use `default_line`.
@export var captions: Dictionary[StringName, String] = {}
## Class id -> that hero's painted shot. Missing ids show a plain card.
@export var shots: Dictionary[StringName, Texture2D] = {}
## The party-together shot at the meeting spot.
@export var together_shot: Texture2D
## `%s` is the hero's name.
@export var default_line: String = "%s finishes the day's work as the lamps come on."


static func path_for(n: int) -> String:
	return DIR.path_join("night_%d.tres" % n)


## Night `n`'s vignette, or null when it has none.
static func for_night(n: int) -> DuskVignetteData:
	var p: String = path_for(n)
	return load(p) as DuskVignetteData if ResourceLoader.exists(p) else null


## The line under hero `class_id`'s shot.
func caption_for(class_id: StringName, hero_name: String) -> String:
	var c: String = captions.get(class_id, "")
	return c if c != "" else default_line % hero_name


## Seconds each shot stays up for a vignette of `heroes` hero shots.
func seconds_per_shot(heroes: int) -> float:
	return total_seconds / float(maxi(heroes, 0) + 1)
