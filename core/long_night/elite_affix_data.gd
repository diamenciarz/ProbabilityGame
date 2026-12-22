class_name EliteAffixData
extends Resource
## One Long Night elite affix (docs/campaign/long-night.md section 3).

enum Kind { BARNACLED, RIPOSTING, SNAPPING, SWOLLEN, INKED }

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.BARNACLED
@export var guard: GuardData
@export var status: StatusData
@export var status_stacks: int = 0
@export var ink_aim: bool = false


static func load_all() -> Array[EliteAffixData]:
	var out: Array[EliteAffixData] = []
	var dir: DirAccess = DirAccess.open("res://data/long_night/affixes")
	if dir == null:
		return out
	var names: PackedStringArray = PackedStringArray()
	for file: String in dir.get_files():
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			names.append(name)
	names.sort()
	for name: String in names:
		var affix: EliteAffixData = load("res://data/long_night/affixes".path_join(name)) as EliteAffixData
		if affix != null:
			out.append(affix)
	return out


## A copy of `base` with this affix applied. The original resource is unchanged.
func apply(base: EnemyData) -> EnemyData:
	if base == null:
		return null
	var e: EnemyData = base.duplicate(true) as EnemyData
	e.elite_affix = id
	match kind:
		Kind.BARNACLED, Kind.RIPOSTING:
			if guard != null:
				var guards: Array[GuardData] = e.guards.duplicate()
				var replaced: bool = false
				for i: int in guards.size():
					if guards[i] != null and guards[i].kind == guard.kind:
						guards[i] = guard
						replaced = true
						break
				if not replaced:
					guards.append(guard)
				e.guards = guards
		Kind.SNAPPING:
			if e.snap_intent == null:
				e.snap_intent = _snap_from(e)
		Kind.SWOLLEN:
			if status != null:
				var statuses: Array[StatusData] = e.start_statuses.duplicate()
				var stacks: PackedInt32Array = e.start_status_stacks.duplicate()
				var found: bool = false
				for i: int in statuses.size():
					if statuses[i] != null and statuses[i].id == status.id:
						if i < stacks.size():
							stacks[i] = maxi(stacks[i], status_stacks)
						found = true
						break
				if not found:
					statuses.append(status)
					stacks.append(status_stacks)
				e.start_statuses = statuses
				e.start_status_stacks = stacks
		Kind.INKED:
			e.ink_aim = true
	return e


func _snap_from(e: EnemyData) -> IntentData:
	var snap := IntentData.new()
	snap.id = StringName("%s_snap" % String(e.id))
	snap.speed = IntentData.Speed.SNAP
	snap.anchor = IntentData.Anchor.AIMED
	snap.offsets = [Vector2i(1, 0)]
	var dmg: int = 4
	if e.intent != null and e.intent.damage > 0:
		dmg = e.intent.damage
	snap.damage = dmg
	return snap
