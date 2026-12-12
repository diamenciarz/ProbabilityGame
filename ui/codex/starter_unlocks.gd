class_name StarterUnlocks
extends Resource
## What every player has from the start (codex.md, Unlocks). Stored as
## data/progression/starter_unlocks.tres so designers open more classes
## without code changes. Read fresh from data on every start, never saved
## into a player's UnlockState.

## Starter classes. Their decks, keepsakes and dice groups are Known too.
@export var starter_classes: Array[StringName] = []
## Base dice, always Known.
@export var base_dice: Array[StringName] = []
