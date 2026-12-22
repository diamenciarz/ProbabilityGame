class_name GuardData
extends Resource
## A guard that punishes blind hits (core rules 6.5). Saved under
## res://data/guards/ and listed on EnemyData.guards.

enum Kind {
	## Taken at step 7 instead of an intent; lasts until the next Bell. Hero
	## card and Move hits are parried: no damage, no status, and the hitter
	## takes `parry_damage`. Pushes, pulls, Bumps, the canal and monster
	## intents still hurt it.
	RIPOSTE,
	## A shell of `shell` points that absorbs damage before Ward and HP.
	BARNACLE,
	## The Unrung's mould: ordinary cards cannot crack it, and every hit it
	## absorbs reflects `reflect_damage`. A monster charged, pushed, skidded
	## or Bumped into it, or a Skeleton Key's Pick, shatters it.
	MOULD,
}

## When a monster takes Riposte.
enum When {
	## When no hero is in reach of its intent after it moves.
	NO_HERO_IN_REACH,
	## At the first Bell after its Snap intent resolves.
	AFTER_SNAP,
	## At the Bell after an intent that hits nothing (Long Night Riposting).
	AFTER_MISS,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.RIPOSTE
@export_group("Riposte")
@export var when: When = When.NO_HERO_IN_REACH
@export var parry_damage: int = 2
@export_group("Barnacle")
## Shell points. A broken shell does not grow back.
@export var shell: int = 0
## A shell that absorbs a hit entirely reflects this much to the hitter.
@export var reflect_damage: int = 1
## A single hit of at least this much breaks the whole shell, and all of
## its damage goes through.
@export var break_damage: int = 4


func icon_label() -> String:
	if kind == Kind.MOULD:
		return "M"
	return str(shell) if kind == Kind.BARNACLE else ""
