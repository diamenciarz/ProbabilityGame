class_name MusicController
extends Node
## Menu and combat music on the Music bus (art guide section 37). MenuApp
## owns one and calls follow() with the top screen each time the screen stack
## changes. Menus loop menu.ogg; a fight plays one of the combat tracks; a
## screen with its own music (a Night 1 fight's NightMusic stems, a story
## sequence with a cue) gets silence from here. Every change is a crossfade
## between two players, so two tracks never play at full level together and
## the controller is silent while another music source plays.

const BUS: StringName = &"Music"
## Screen music modes (MenuScreen.music_mode()).
const MENU: StringName = &"menu"
const COMBAT: StringName = &"combat"
const COMBAT_INTENSE: StringName = &"combat_intense"
const OWN: StringName = &"own"
## Seconds for a crossfade, and for fading out under another music source.
const FADE_S: float = 1.5
## Faster fade when another source (NightMusic, a story cue) takes over.
const YIELD_S: float = 0.5
const SILENT_DB: float = -60.0

## MENU, COMBAT (also for COMBAT_INTENSE), OWN, or &"off" before the first follow().
var mode: StringName = &"off"
## Path of the track playing or fading in, empty when silent.
var track: String = ""
## Every track started, in order (tests read this).
var history: PackedStringArray = PackedStringArray()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _players: Array[AudioStreamPlayer] = []
## Index into _players of the one fading in or holding; the other fades out.
var _active: int = 0
var _levels: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _targets: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _fade_s: float = FADE_S
var _last_combat: int = 0
## The fight screen the current combat track belongs to (a pause overlay or
## a second follow() for the same fight keeps the track).
var _combat_owner: int = 0


func _ready() -> void:
	rng.randomize()
	for i: int in 2:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "MusicPlayer%d" % i
		p.bus = BUS
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)


## Picks the music for `screen` (the top screen under any overlay).
func follow(screen: MenuScreen) -> void:
	var want: StringName = screen.music_mode() if screen != null else MENU
	match want:
		OWN:
			fade_out()
		COMBAT, COMBAT_INTENSE:
			var owner_id: int = screen.get_instance_id() if screen != null else 0
			if mode == COMBAT and owner_id == _combat_owner and track != "":
				return
			_combat_owner = owner_id
			play_combat(want == COMBAT_INTENSE)
		_:
			play_menu()


func play_menu() -> void:
	_combat_owner = 0
	if mode == MENU and track == AssetLookup.MENU_MUSIC:
		return
	mode = MENU
	_switch_to(AssetLookup.MENU_MUSIC, AssetLookup.menu_music())


## A combat track: the intense one (combat_03) for a boss or a last tide,
## otherwise combat_01 or combat_02, never the same as the last fight's.
func play_combat(intense: bool) -> void:
	mode = COMBAT
	var n: int = pick_combat(intense)
	_switch_to(AssetLookup.COMBAT_MUSIC % n, AssetLookup.combat_music(n))


## Track number (1 to COMBAT_MUSIC_TRACKS) for the next fight.
func pick_combat(intense: bool) -> int:
	var n: int = AssetLookup.COMBAT_MUSIC_INTENSE
	if not intense:
		var normal: Array[int] = []
		for i: int in range(1, AssetLookup.COMBAT_MUSIC_TRACKS + 1):
			if i != AssetLookup.COMBAT_MUSIC_INTENSE and i != _last_combat:
				normal.append(i)
		if not normal.is_empty():
			n = normal[rng.randi_range(0, normal.size() - 1)]
	_last_combat = n
	return n


## Fades this controller's music out (another source owns the music).
func fade_out() -> void:
	mode = OWN
	track = ""
	_fade_s = YIELD_S
	_targets[0] = 0.0
	_targets[1] = 0.0


## True while a player of this controller is audible or fading.
func is_playing() -> bool:
	for p: AudioStreamPlayer in _players:
		if p.playing:
			return true
	return false


## The player fading in or holding the current track (tests read it).
func active_player() -> AudioStreamPlayer:
	return _players[_active] if not _players.is_empty() else null


func level(index: int) -> float:
	return _levels[index]


func players() -> Array[AudioStreamPlayer]:
	return _players


## Advances the fades by `delta` seconds (also called by tests).
func advance(delta: float) -> void:
	var step: float = delta / _fade_s
	for i: int in _players.size():
		_levels[i] = move_toward(_levels[i], _targets[i], step)
		var p: AudioStreamPlayer = _players[i]
		p.volume_db = linear_to_db(maxf(_levels[i], 0.001))
		if _levels[i] <= 0.0 and _targets[i] <= 0.0 and p.playing:
			p.stop()


func _process(delta: float) -> void:
	advance(delta)


func _switch_to(path: String, stream: AudioStream) -> void:
	if _players.is_empty():
		return
	if path == track and _players[_active].playing:
		_targets[_active] = 1.0
		return
	_fade_s = FADE_S
	track = path if stream != null else ""
	# The other player takes the new track; the current one fades out.
	var outgoing: int = _active
	_targets[outgoing] = 0.0
	if stream == null:
		return
	_active = 1 - outgoing
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var p: AudioStreamPlayer = _players[_active]
	p.stream = stream
	_levels[_active] = 0.0
	_targets[_active] = 1.0
	p.volume_db = SILENT_DB
	p.play()
	history.append(path)
