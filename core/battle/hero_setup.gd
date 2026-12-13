class_name HeroSetup
extends RefCounted
## One hero in a BattleSetup.

var class_data: ClassData
var player_id: int = 0
## Personal Burdens and Boons.
var modifiers: Array[ModifierData] = []
## Relics this hero carries into the fight.
var relics: Array[RelicData] = []
