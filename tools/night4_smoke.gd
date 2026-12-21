extends "res://tools/night1_smoke.gd"
## Night 4 smoke run (docs/architecture.md, Night smoke): tools/night1_smoke.gd
## playing the Foundry Locks, from a campaign save with Nights 1 to 3 cleared.
## Usage:
##   godot --headless --path . -s tools/night4_smoke.gd -- [--classes a,b] [--seeds 1,2,3] [--out f.json]


func default_night() -> int:
	return 4
