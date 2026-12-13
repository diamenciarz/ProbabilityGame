class_name HeroSetup
extends RefCounted
## One hero in a BattleSetup.

var class_data: ClassData
var player_id: int = 0
## HP this hero starts the fight with. -1 means full max HP, after the solo
## bonus and modifiers. A night passes the carried HP here.
var starting_hp: int = -1
## Personal Burdens and Boons.
var modifiers: Array[ModifierData] = []
## Relics this hero carries into the fight.
var relics: Array[RelicData] = []
