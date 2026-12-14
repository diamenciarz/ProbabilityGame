class_name TelegraphCues
extends Node
## Plays the intent wind-ups and the final ticks (art guide section 35). On a
## monster's TELEGRAPH_STARTED it swaps the monster's sprite to the wind-up
## SpriteFrames for that intent (frame 0 anticipation, frame 1 held) until the
## monster has no live intent; and once per due moment it plays the three
## rising ticks of the last 0.75 s. It never touches the rules. With the art
## missing it does nothing and the screen keeps its older 1 s warning sound.

var board: BoardView
var battle: Battle
## Wind-ups playing: unit id -> the SpriteFrames the unit had before.
var active: Dictionary[int, SpriteFrames] = {}
## Intent uids already ticked, and due ticks already ticked (one sound per moment).
var _ticked: Dictionary[int, bool] = {}
var _ticked_due: Dictionary[int, bool] = {}
var _play: Callable


func attach(p_board: BoardView, p_battle: Battle, play_sfx: Callable) -> void:
	board = p_board
	battle = p_battle
	_play = play_sfx


## True when the final-ticks sound exists, so the screen skips its older warning.
static func has_final_ticks() -> bool:
	return IntentTelegraphArt.final_ticks() != null


func on_event(e: BattleEvent) -> void:
	if e.type == BattleEvent.Type.TELEGRAPH_STARTED:
		start_windup(e.actor, e.key)


## Swaps a monster's sprite to its wind-up for `intent_id`, if the art exists.
func start_windup(unit_id: int, intent_id: StringName) -> bool:
	if board == null or battle == null:
		return false
	var u: Unit = battle.unit(unit_id)
	var v: UnitView = board.view_of(unit_id)
	if u == null or u.enemy == null or v == null or v.sprite == null or v.sprite.sprite_frames == null:
		return false
	var current: SpriteFrames = v.sprite.sprite_frames
	var base: SpriteFrames = active.get(unit_id, current)
	var frames: SpriteFrames = IntentTelegraphArt.windup(frames_name(base), intent_id)
	if frames == null:
		end_windup(unit_id)
		return false
	active[unit_id] = base
	v.sprite.sprite_frames = frames
	v.sprite.play(IntentTelegraphArt.WINDUP_ANIM)
	return true


## Puts the unit's own SpriteFrames back, unless something else (a boss phase
## break) has replaced the sprite's frames since.
func end_windup(unit_id: int) -> void:
	if not active.has(unit_id):
		return
	var base: SpriteFrames = active[unit_id]
	active.erase(unit_id)
	var v: UnitView = board.view_of(unit_id) if board != null else null
	if v == null or v.sprite == null or v.sprite.sprite_frames == null:
		return
	if v.sprite.sprite_frames.has_animation(IntentTelegraphArt.WINDUP_ANIM):
		v.sprite.sprite_frames = base
		v.sprite.play(&"down" if v.dead and base.has_animation(&"down") else &"idle")


## The name a wind-up is keyed by: the SpriteFrames file name without `_frames`
## (spawnling, old_gloam_phase2), or &"" for frames not loaded from a file.
static func frames_name(frames: SpriteFrames) -> StringName:
	if frames == null or frames.resource_path == "":
		return &""
	return StringName(frames.resource_path.get_file().get_basename().trim_suffix("_frames"))


## Ends wind-ups of monsters with no live intent and plays the final ticks.
## Call once a frame after the board refresh.
func update() -> void:
	if battle == null:
		return
	var live: Dictionary[int, bool] = {}
	var window: int = int(ceil(IntentTelegraphArt.escalate_window() * float(battle.rules.tick_rate)))
	var ticks: AudioStream = IntentTelegraphArt.final_ticks()
	for it: Intent in battle.intents:
		live[it.owner_id] = true
		if ticks == null or _ticked.has(it.uid) or not battle.hostile(it):
			continue
		var due: int = battle.intent_due_tick(it)
		if due - battle.tick <= window:
			_ticked[it.uid] = true
			if not _ticked_due.has(due):
				_ticked_due[due] = true
				if _play.is_valid():
					_play.call(IntentTelegraphArt.FINAL_TICKS)
	for id: int in active.keys():
		var u: Unit = battle.unit(id)
		if not live.has(id) or u == null or not u.alive:
			end_windup(id)
