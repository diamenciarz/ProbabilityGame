class_name NightArtDirector
extends Node
## Plays the per-monster art from the NightArt tables during a fight: intent
## declare and resolve effects and sounds, boss phase sprites and transitions,
## Brinebloat swells and bursts, adds surfacing, the boss's death, and the
## night's music. The fight screen feeds it every BattleEvent; it never touches
## the rules. The board draws the per-intent telegraph files itself, through
## NightArt.intent_art.

var board: BoardView
var battle: Battle
var music: NightMusic
## The night's table, or null when the fight has no night music.
var table: NightArt
## Effects started, by file (tests read this).
var vfx_played: PackedStringArray = PackedStringArray()

var _play: Callable


## `night` is the campaign night, or 0 to pick the night from the monsters on
## the board. `play_sfx` is the screen's sound call (a Callable taking a file).
func attach(p_board: BoardView, p_battle: Battle, feel: GameFeel, night: int, play_sfx: Callable, muted: bool) -> void:
	board = p_board
	battle = p_battle
	_play = play_sfx
	music = NightMusic.new()
	music.name = "NightMusic"
	music.feel = feel
	music.muted = muted
	add_child(music)
	table = NightArt.for_night(night) if night > 0 else null
	if table == null:
		table = _table_from_units()
	if table != null:
		music.play_night(table)
	for u: Unit in battle.units:
		if u.alive and u.enemy != null and u.on_board():
			_arrived(u, false)


## True when the table plays this intent's resolve sound (the screen skips its generic one).
static func has_resolve_sound(intent_id: StringName) -> bool:
	return NightArt.intent_art(intent_id).has("resolve_sfx")


func on_event(e: BattleEvent) -> void:
	var T := BattleEvent.Type
	match e.type:
		T.TELEGRAPH_STARTED:
			_sfx(NightArt.intent_art(e.key), "declare_sfx")
		T.TELEGRAPH_RESOLVED:
			var art: Dictionary = NightArt.intent_art(e.key)
			if not art.is_empty():
				_resolve(art, e)
		T.PHASE_CHANGED:
			_phase(e.actor, e.key)
		T.BURST:
			var u: Unit = battle.unit(e.target)
			if u != null and u.enemy != null:
				var art: Dictionary = NightArt.enemy_art(u.enemy.id)
				_vfx(art, "burst_vfx", _pos(e.target))
				_sfx(art, "burst_sfx")
		T.STATUS_APPLIED:
			var u: Unit = battle.unit(e.target)
			if u != null and u.enemy != null and e.key == &"proving":
				var art: Dictionary = NightArt.enemy_art(u.enemy.id)
				_vfx(art, "swell_vfx", _pos(e.target))
				_sfx(art, "swell_sfx")
		T.SURFACED:
			var u: Unit = battle.unit(e.target)
			if u != null and u.enemy != null:
				_arrived(u, true)
		T.UNIT_DIED:
			var u: Unit = battle.unit(e.target)
			if u != null and u.enemy != null:
				var art: Dictionary = NightArt.enemy_art(u.enemy.id)
				_vfx(art, "death_vfx", _pos(e.target))
				_sfx(art, "death_sfx")
				if art.has("death_sting"):
					music.boss_defeated(String(art["death_sting"]))
		T.BATTLE_ENDED:
			if e.key == &"win":
				music.room_clear()
		T.PROJECTILE_LAUNCHED:
			_sfx(NightArt.intent_art(e.key), "launch_sfx")
		T.PROJECTILE_HIT:
			_sfx(NightArt.intent_art(e.key), "hit_sfx")
		T.PROJECTILE_GONE:
			_sfx(NightArt.intent_art(e.key), "wall_sfx")
		T.PROJECTILE_TURNED:
			_sfx(NightArt.intent_art(e.key), "turn_sfx")
		T.UNIT_SPLIT:
			var art: Dictionary = NightArt.enemy_art(e.key)
			_vfx(art, "split_vfx", FightPalette.hex_center(e.hex))
			_sfx(art, "split_sfx")


## A monster on the board: surfacing effects, and for a boss its phase art and the boss layer.
func _arrived(u: Unit, surfaced: bool) -> void:
	var art: Dictionary = NightArt.enemy_art(u.enemy.id)
	if surfaced:
		_vfx(art, "surface_vfx", _pos(u.id))
		_sfx(art, "surface_sfx")
	if u.enemy.phases.is_empty():
		return
	var phase: BossPhaseData = u.enemy.phases[clampi(u.phase_index, 0, u.enemy.phases.size() - 1)]
	var p_art: Dictionary = NightArt.phase_art(phase.id)
	_set_frames(u.id, p_art)
	if not surfaced:
		_vfx(p_art, "enter_vfx", _pos(u.id))
		_sfx(p_art, "enter_sfx")
	music.set_mode(String(p_art.get("music", "boss")))


func _phase(boss_id: int, phase_id: StringName) -> void:
	var art: Dictionary = NightArt.phase_art(phase_id)
	if art.is_empty():
		return
	_set_frames(boss_id, art)
	_vfx(art, "enter_vfx", _pos(boss_id))
	_sfx(art, "enter_sfx")
	music.phase_break(String(art.get("sting", "")), String(art.get("music", "boss")))


func _set_frames(unit_id: int, art: Dictionary) -> void:
	var frames: SpriteFrames = NightArt.find("frames", String(art.get("frames", ""))) as SpriteFrames
	var v: UnitView = board.view_of(unit_id) if board != null else null
	if frames == null or v == null or v.sprite == null:
		return
	v.sprite.sprite_frames = frames
	v.play(&"idle")


func _resolve(art: Dictionary, e: BattleEvent) -> void:
	_sfx(art, "resolve_sfx")
	if e.hexes.is_empty():
		return
	var at: Vector2 = Vector2.ZERO
	for h: Vector2i in e.hexes:
		at += FightPalette.hex_center(h)
	at /= e.hexes.size()
	var turn: float = 0.0
	if art.get("aim", "") == "line" and e.actor >= 0:
		var from: Vector2 = _pos(e.actor)
		at = from
		turn = (FightPalette.hex_center(e.hexes[e.hexes.size() - 1]) - from).angle()
	var node: Node = _vfx(art, "resolve_vfx", at)
	if node is Node2D:
		(node as Node2D).rotation = turn


func _vfx(art: Dictionary, key: String, at: Vector2) -> Node:
	if not art.has(key):
		return null
	var file: String = String(art[key])
	vfx_played.append(file)
	return board.vfx(file, at) if board != null else null


func _sfx(art: Dictionary, key: String) -> void:
	if art.has(key) and _play.is_valid():
		_play.call(String(art[key]))


func _pos(id: int) -> Vector2:
	return board.unit_position(id) if board != null else Vector2.ZERO


func _table_from_units() -> NightArt:
	for t: NightArt in NightArt.all():
		for u: Unit in battle.units:
			if u.enemy != null and t.enemies.has(u.enemy.id):
				return t
	return null
