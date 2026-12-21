extends "res://tools/night1_smoke.gd"
## Night 3 smoke run (docs/architecture.md, Night smoke): tools/night1_smoke.gd
## playing the Chancery Cut, from a campaign save with Nights 1 and 2 cleared.
## Usage:
##   godot --headless --path . -s tools/night3_smoke.gd -- [--classes a,b] [--seeds 1,2,3] [--out f.json]


func default_night() -> int:
	return 3
