class_name PartyScaleData
extends Resource
## Party-size tables for one boss. Index 0 is 1 hero alive at fight start.
## Saved under res://data/party/ and referenced from EnemyData.party_scale.

## Toll Ring count. Old Gloam: 1, 2, 2, 3, 3, 4.
@export var toll_rings: PackedInt32Array = PackedInt32Array()
## Heroes each Clapper Swing hits. Old Gloam: 1, 1, 2, 2, 3, 3.
@export var clapper_hits: PackedInt32Array = PackedInt32Array()
## Adds surfaced by each toll. Old Gloam: 1, 2, 4, 7, 8, 10.
@export var toll_spawns: PackedInt32Array = PackedInt32Array()
## Bells sooner an add reaches the attention wait. Old Gloam: 0, 0, 1, 1, 2, 2.
@export var attention_bells_sooner: PackedInt32Array = PackedInt32Array()
## Extra HP percent for every add (not the boss), by party size.
## Old Gloam: 0, 0, 150, 300, 350, 400.
@export var add_hp_percent: PackedInt32Array = PackedInt32Array()
## Boss adds alive at once: base + per_player * heroes alive at fight start.
## Old Gloam: base 4 and 4 per player.
@export var add_cap_base: int = 4
@export var add_cap_per_player: int = 2
## Intent ids that grow into this many concentric hex rings.
@export var ring_intent_ids: PackedStringArray = PackedStringArray()
## Intent ids that strike this many heroes from one stand hex.
@export var swing_intent_ids: PackedStringArray = PackedStringArray()
## Heroes one ring or swing must catch before that hit spawns extra adds.
## 0 turns the rule off. The count is heroes in that one resolving intent.
@export var clump_heroes: int = 0
## Adds that one such hit spawns. One hit spawns this many, not one per hero.
@export var clump_adds: int = 1
## The add spawned by a clump hit. Null leaves the rule off.
@export var clump_add: EnemyData


func at(table: PackedInt32Array, players: int) -> int:
	if table.is_empty():
		return 0
	return table[clampi(players, 1, table.size()) - 1]


func is_ring(intent_id: StringName) -> bool:
	return ring_intent_ids.has(String(intent_id))


func is_swing(intent_id: StringName) -> bool:
	return swing_intent_ids.has(String(intent_id))
