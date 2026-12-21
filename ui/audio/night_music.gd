class_name NightMusic
extends Node
## Plays a night's music stems in sync on the Music bus (docs/campaign/
## first-night.md section 1.10, art guide section 17). The stems share tempo
## and length, so they start together and every layer change is a volume fade:
## ambience and night always, the boss layer while a boss is up, and the peal
## layer on top in a boss's last phase. A phase break drops to the ambience
## for one Bell and brings the next layers back on a Bell downbeat. Music is
## layer 5 of the sound layers, so GameFeel's ducking (warnings,
## your own sounds) is applied on top of the fades.

## Tempo and Bell length the stems were written to (tools/art/gen_music.py).
## If the Bell changes, change BELL_SECONDS (and BPM to keep 8 beats a Bell)
## here and in the generator, and regenerate the stems.
const BPM: float = 96.0
const BEATS_PER_BELL: int = 8
const BELL_SECONDS: float = 60.0 / BPM * BEATS_PER_BELL
const BUS: StringName = &"Music"
const LAYERS: Array[String] = ["ambience", "night", "boss", "peal"]
## Seconds for a layer to fade fully in or out, and to cut to the ambience.
const FADE_S: float = 2.0
const CUT_S: float = 0.3
## Layers playing in each mode.
const MODES: Dictionary[String, Array] = {
	"night": ["ambience", "night"],
	"boss": ["ambience", "night", "boss"],
	"peal": ["ambience", "night", "boss", "peal"],
	"break": ["ambience"],
	"clear": ["ambience"],
}

## No playback when true (headless tests, autoplay); the state still changes.
var muted: bool = false
## Source of layer-5 ducking, if any.
var feel: GameFeel
var table: NightArt
## "off", or a key of MODES.
var mode: String = "off"
## Seconds since play_night, unwrapped. Bell downbeats are multiples of BELL_SECONDS.
var clock: float = 0.0
## Stings started, by path (tests read this).
var stings: PackedStringArray = PackedStringArray()

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _levels: Dictionary[String, float] = {}
var _sting: AudioStreamPlayer
var _resume_mode: String = ""
var _resume_at: float = -1.0
var _fade_s: float = FADE_S


## Starts the night's stems together at the top of the loop.
func play_night(p_table: NightArt) -> void:
	table = p_table
	clock = 0.0
	mode = "night"
	for layer: String in LAYERS:
		_levels[layer] = 1.0 if layer in MODES["night"] else 0.0
	if muted or table == null:
		return
	for layer: String in LAYERS:
		var stream: AudioStream = AssetLookup.find(table.music.get(layer, "")) as AudioStream if table.music.has(layer) else null
		if stream == null and table.night > 1:
			# A Night without its own stems yet plays the First Night's.
			var first: NightArt = NightArt.for_night(1)
			if first != null and first.music.has(layer):
				stream = AssetLookup.find(first.music[layer]) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "Music_" + layer
		p.bus = BUS
		p.stream = stream
		p.volume_db = _db(_levels[layer])
		add_child(p)
		_players[layer] = p
	for p: AudioStreamPlayer in _players.values():
		p.play()
	_sting = AudioStreamPlayer.new()
	_sting.name = "Sting"
	_sting.bus = BUS
	add_child(_sting)


## Fades to the layers of `new_mode` ("night", "boss" or "peal").
func set_mode(new_mode: String) -> void:
	if mode == "off" or not MODES.has(new_mode):
		return
	mode = new_mode
	_resume_mode = ""
	_resume_at = -1.0
	_fade_s = FADE_S


## A boss phase break: a sting, the ambience alone for one Bell, then
## `next_mode`'s layers come back on the next Bell downbeat.
func phase_break(sting_path: String, next_mode: String) -> void:
	if mode == "off":
		return
	_play_sting(sting_path)
	mode = "break"
	_fade_s = CUT_S
	_resume_mode = next_mode
	_resume_at = next_downbeat(clock + BELL_SECONDS * 0.99)


## The boss is down: its sting, and back to the night layers.
func boss_defeated(sting_path: String) -> void:
	if mode == "off":
		return
	_play_sting(sting_path)
	set_mode("night")


## The room is clear: drop to the ambience (first-night.md section 1.9).
func room_clear() -> void:
	if mode == "off":
		return
	mode = "clear"
	_resume_at = -1.0
	_fade_s = FADE_S * 0.5


func stop() -> void:
	mode = "off"
	for p: AudioStreamPlayer in _players.values():
		p.stop()


## The first Bell downbeat at or after `t` seconds on the music clock.
static func next_downbeat(t: float) -> float:
	return ceilf(t / BELL_SECONDS - 0.0001) * BELL_SECONDS


## Target level (0 to 1) of a layer in the current mode.
func target(layer: String) -> float:
	if mode == "off":
		return 0.0
	return 1.0 if layer in MODES[mode] else 0.0


func level(layer: String) -> float:
	return _levels.get(layer, 0.0)


## Advances the music clock and the fades by `delta` seconds (also called by tests).
func advance(delta: float) -> void:
	if mode == "off":
		return
	clock += delta
	if _resume_at >= 0.0 and clock >= _resume_at:
		var next: String = _resume_mode
		set_mode(next)
	var step: float = delta / maxf(_fade_s, 0.001)
	for layer: String in LAYERS:
		_levels[layer] = move_toward(_levels.get(layer, 0.0), target(layer), step)
	var duck: float = feel.duck_db(5) if feel != null else 0.0
	for layer: String in _players:
		_players[layer].volume_db = _db(_levels[layer]) - duck
	_keep_in_sync()


func _process(delta: float) -> void:
	advance(delta)


func _play_sting(path: String) -> void:
	if path.is_empty():
		return
	stings.append(path)
	if muted or _sting == null:
		return
	var stream: AudioStream = AssetLookup.find(path) as AudioStream
	if stream == null:
		return
	_sting.stream = stream
	_sting.play()


## Stems drift apart by a few ms over time; pull them back to the night stem.
func _keep_in_sync() -> void:
	var lead: AudioStreamPlayer = _players.get("night", null)
	if lead == null or not lead.playing:
		return
	var pos: float = lead.get_playback_position()
	for p: AudioStreamPlayer in _players.values():
		if p != lead and p.playing and absf(p.get_playback_position() - pos) > 0.05:
			p.seek(pos)


static func _db(lin: float) -> float:
	return linear_to_db(maxf(lin, 0.0001))
