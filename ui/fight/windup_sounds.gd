class_name WindupSounds
extends Node
## Plays each monster intent's wind-up sound (art guide section 36) from the
## moment its telegraph appears until it resolves or is cancelled. One player
## per intent, on the board so the engine pans it by the monster's place on
## screen. The file is 2.5 s: its body (0 to 1.75 s) repeats exactly every
## beat, and its last 0.75 s escalates. Each frame the play position is kept at
## 2.5 s minus the time left, so the escalation lands with the overlay's; a
## longer warning loops the body until 2.5 s remain. It never touches the rules.

const LENGTH: float = 2.5
const BODY_END: float = 1.75
## The body's loop period: one beat at 96 BPM, as a whole number of samples.
const LOOP: float = 27562.0 / 44100.0
## Seek when the play position is further than this from where it should be.
const DRIFT: float = 0.1
const MAX_VOICES: int = 8
## Under the music: the files peak at -12 dBFS, and this trims them further.
const VOLUME_DB: float = -3.0
const FADE_OUT: float = 0.06

var board: BoardView
var battle: Battle
## No players (autoplay, muted): the sounds are still chosen and recorded.
var silent: bool = false
## Intent uid -> player (null when silent or the file is missing).
var playing: Dictionary[int, AudioStreamPlayer2D] = {}
## "monster/intent" for every wind-up started, in order (tests read this).
var started: PackedStringArray = PackedStringArray()
var _seen: Dictionary[int, bool] = {}


func attach(p_board: BoardView, p_battle: Battle) -> void:
	board = p_board
	battle = p_battle


## Where in the file the sound should be with `secs_left` before the hit:
## 2.5 s minus the time left, looped through the body when the warning is longer.
static func target_position(secs_left: float) -> float:
	var p: float = LENGTH - secs_left
	if p < 0.0:
		return fposmod(p, LOOP)
	return minf(p, LENGTH)


## Call once a frame. `paused`: the fight clock is paused, so the sounds hold.
func update(paused: bool = false) -> void:
	if battle == null:
		return
	var live: Dictionary[int, Intent] = {}
	for it: Intent in battle.intents:
		if not battle.hostile(it):
			continue
		live[it.uid] = it
		if not _seen.has(it.uid):
			_seen[it.uid] = true
			_start(it)
	for uid: int in playing.keys():
		if not live.has(uid):
			_stop(uid)
			continue
		var p: AudioStreamPlayer2D = playing[uid]
		if p == null:
			continue
		var it: Intent = live[uid]
		p.position = board.unit_position(it.owner_id)
		p.stream_paused = paused
		if paused:
			continue
		var target: float = target_position(_secs_left(it))
		if target >= LENGTH - 0.02:
			continue
		if absf(p.get_playback_position() - target) > DRIFT or not p.playing:
			p.play(target)


func _secs_left(it: Intent) -> float:
	return float(battle.intent_due_tick(it) - battle.tick) / float(battle.rules.tick_rate)


func _start(it: Intent) -> void:
	var u: Unit = battle.unit(it.owner_id)
	if u == null or u.enemy == null or it.data == null:
		return
	var secs: float = _secs_left(it)
	if secs <= 0.05:
		return
	started.append("%s/%s" % [u.enemy.id, it.data.id])
	var stream: AudioStream = AssetLookup.monster_windup_sound(u.enemy.id, it.data.id)
	var live_players: int = playing.values().filter(func(p: Variant) -> bool: return p != null).size()
	if stream == null or silent or board == null or live_players >= MAX_VOICES:
		playing[it.uid] = null
		return
	var p: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	p.name = "Windup%d" % it.uid
	p.stream = stream
	p.volume_db = VOLUME_DB
	p.attenuation = 0.0
	p.max_distance = 100000.0
	p.panning_strength = 1.0
	p.position = board.unit_position(it.owner_id)
	board.add_child(p)
	p.play(target_position(secs))
	playing[it.uid] = p


func _stop(uid: int) -> void:
	var p: AudioStreamPlayer2D = playing.get(uid, null)
	playing.erase(uid)
	if p == null or not is_instance_valid(p):
		return
	if not p.is_inside_tree():
		p.queue_free()
		return
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, FADE_OUT)
	tw.tween_callback(p.queue_free)

