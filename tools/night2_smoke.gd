extends "res://tools/night1_smoke.gd"
## Night 2 smoke run (docs/architecture.md, Night smoke): tools/night1_smoke.gd
## playing the Brewery Wharves, from a campaign save with Night 1 cleared.
## Usage:
##   godot --headless --path . -s tools/night2_smoke.gd -- [--classes a,b] [--seeds 1,2,3] [--out f.json]


func default_night() -> int:
	return 2
