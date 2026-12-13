class_name HeroSetup
extends RefCounted
## One hero in a BattleSetup.

var class_data: ClassData
var player_id: int = 0
## Personal Burdens and Boons.
var modifiers: Array[ModifierData] = []
## Relics this hero carries into the fight.
var relics: Array[RelicData] = []
## HP this hero starts the fight with. -1 starts at full HP. Clamped to 1..max.
var start_hp: int = -1
