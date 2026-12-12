class_name ClassData
extends Resource
## A hero class (classes/overview.md). Saved under res://data/classes/.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: int = 20
@export var class_dice: DiceGroupData
@export var satchel_dice: DiceGroupData
## 0 = rules default.
@export var tray_size: int = 0
@export var gauge: GaugeData
@export var push_immune: bool = false
## May stand in canal hexes and takes no canal damage.
@export var canal_walker: bool = false
@export var arts: CardGroupData
@export var rites: CardGroupData
@export var calls: CardGroupData
