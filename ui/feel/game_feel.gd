class_name GameFeel
extends Node
## The juice layer (docs/campaign/first-night.md section 1). It listens to the
## fight's BattleEvents and adds hit-stop, screen shake, damage numbers, pops,
## card, dice and kill feedback and layered sound, all on this screen only.
## It never changes the simulation: it only touches sprites, the camera, its
## own labels and its own audio players. Every number is in GameFeelTuning
## (res://data/feel/game_feel.tres). Settings scale it: screen shake (0 to
## 100%), flash reduction and reduced motion.
##
## The pure parts (request_hitstop, request_shake, number_style, add_number,
## push_pop, play_sound) take the time from now_ms(), which tests can pin
## with `clock_ms`.

const ATKINSON: String = "res://assets/fonts/atkinson_hyperlegible/AtkinsonHyperlegible-Bold.ttf"
const CINZEL: String = "res://assets/fonts/cinzel/Cinzel-Variable.ttf"
const HIT_SOUNDS: Array[String] = ["hit_light", "hit_heavy", "hero_hurt"]
## Corrupted citizens are brought home, not killed (section 1.9).
const CITIZENS: Array[StringName] = [&"drowned_citizen", &"toll_taker"]
const BOSSES: Array[StringName] = [&"old_gloam", &"vat_mother", &"auditor", &"the_unrung", &"unrung", &"precentor"]
## Transient length kept when too many hits play at once (section 1.10).
const TRANSIENT_S: float = 0.03
## Answer's +1 pop: how long it lives, and where it sits against the hex centre.
const PLUS_ONE_LIFE_S: float = 0.5
const PLUS_ONE_OFFSET: Vector2 = Vector2(0, -24)

var tuning: GameFeelTuning
## Screen shake setting, 0 to 1.
var shake_scale: float = 1.0
var flash_reduction: bool = false
var reduced_motion: bool = false
## Silences sound (autoplay and tests); the bookkeeping still runs.
var muted: bool = false
## Recorded Bell and dice variants (SfxVariants): picks the stream behind bell_toll and dice_tumble.
var variants: SfxVariants = SfxVariants.new()
## Pinned time for tests; -1 uses the real clock.
var clock_ms: int = -1

var board: BoardView
var hud: FightHud
var battle: Battle
var hero_id: int = -1

## Hit-stop: unit id -> [[start_ms, ms], ...] inside the window, and the end of the current freeze.
var _freeze_log: Dictionary[int, Array] = {}
var _frozen_until: Dictionary[int, int] = {}
var _frozen_speed: Dictionary[int, float] = {}

var _shake_amp: float = 0.0
var _shake_start: int = 0
var _shake_end: int = 0
var _shake_dir: Vector2 = Vector2.ZERO
var _last_heavy_shake: int = -1000000
var _punch_end: int = 0
var _base_zoom: Vector2 = Vector2.ONE
var _zoom_known: bool = false

## Live damage numbers: {label, unit, total, style, last, born}.
var _numbers: Array[Dictionary] = []
## Live pops: {node, mine, born}.
var _pops: Array[Dictionary] = []
var _chain_count: int = -1
var _chain_last: int = -1000000

## Sound: one pool of players per layer (index = layer - 1).
var _layers: Array[Array] = []
var _player_start: Dictionary[AudioStreamPlayer, int] = {}
var _duck_db: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0, 0])
var _duck_until: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var _last_play: Dictionary[String, Array] = {}
var _hit_starts: Array[int] = []
var _next_pitch: Dictionary[String, float] = {}
## Sounds started, in order, with their layer (tests read this).
var sounds: Array[Dictionary] = []

var _hud_layer: Control
var _world_layer: Node2D
var _last_kill_at: Vector2 = Vector2.ZERO
var _boss_died: bool = false
var _flashes: Array[int] = []
## Hero combo: consecutive damaging hits inside CombatJuice.COMBO_WINDOW_MS.
var _combo_count: int = 0
var _combo_last: int = -1000000
var _phase_banner: Control
## Last boss phase banner payload, for tests and the fight HUD.
var last_phase_banner: Dictionary = {}


func _init(p_tuning: GameFeelTuning = null) -> void:
	tuning = p_tuning if p_tuning != null else GameFeelTuning.load_default()
	for i: int in 5:
		_layers.append([])


## Connects the feel layer to a fight screen's board and HUD.
func attach(p_board: BoardView, p_hud: FightHud, p_battle: Battle, p_hero_id: int, settings: GameSettings = null) -> void:
	board = p_board
	hud = p_hud
	battle = p_battle
	hero_id = p_hero_id
	if settings != null:
		configure(settings)
	if board != null:
		_world_layer = Node2D.new()
		_world_layer.name = "Feel"
		_world_layer.z_index = 10
		board.add_child(_world_layer)
	if hud != null:
		_hud_layer = Control.new()
		_hud_layer.name = "FeelHud"
		_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hud.add_child(_hud_layer)


func configure(settings: GameSettings) -> void:
	shake_scale = clampf(float(settings.get_int("video", "screen_shake")) / 100.0, 0.0, 1.0)
	flash_reduction = settings.get_bool("video", "flash_reduction")
	reduced_motion = settings.get_bool("accessibility", "reduced_motion")
	if hud != null:
		hud.glow_pulse = not reduced_motion


func now_ms() -> int:
	return clock_ms if clock_ms >= 0 else Time.get_ticks_msec()


# --- Hit-stop (1.2) -------------------------------------------------------------

## Freezes unit `id` for up to `ms` and returns the milliseconds granted:
## capped at hitstop_cap_ms, overlapping freezes take the longest (never the
## sum), and at most hitstop_window_max_ms per window; past that it is skipped.
func request_hitstop(id: int, ms: int) -> int:
	if reduced_motion or ms <= 0 or id < 0:
		return 0
	var now: int = now_ms()
	ms = mini(ms, tuning.hitstop_cap_ms)
	var entries: Array = _freeze_log.get(id, [])
	entries = entries.filter(func(x: Array) -> bool: return now - int(x[0]) < tuning.hitstop_window_ms)
	var used: int = 0
	for x: Array in entries:
		used += int(x[1])
	var until: int = _frozen_until.get(id, 0)
	var new_end: int = maxi(until, now + ms)
	var extra: int = new_end - maxi(until, now)
	if extra <= 0:
		_freeze_log[id] = entries
		return 0
	if used + extra > tuning.hitstop_window_max_ms:
		_freeze_log[id] = entries
		return 0
	entries.append([now, extra])
	_freeze_log[id] = entries
	_frozen_until[id] = new_end
	_freeze_view(id, true)
	return extra


## Hit-stop by the table's event kind, on the target and (where the table says) the hitter.
func hitstop(kind: StringName, target: int, hitter: int = -1) -> void:
	var ms: int = tuning.hitstop_ms.get(kind, 0)
	var who: int = tuning.hitstop_freezes.get(kind, 0)
	if ms <= 0 or who == 0 or who == 3:
		return
	request_hitstop(target, ms)
	if who == 2 and hitter >= 0 and hitter != target:
		request_hitstop(hitter, ms)


func is_frozen(id: int) -> bool:
	return _frozen_until.get(id, 0) > now_ms()


func _freeze_view(id: int, on: bool) -> void:
	if board == null:
		return
	var v: UnitView = board.view_of(id)
	if not is_instance_valid(v) or not is_instance_valid(v.sprite):
		return
	if on:
		if not _frozen_speed.has(id):
			_frozen_speed[id] = v.sprite.speed_scale
		v.sprite.speed_scale = 0.0
	elif _frozen_speed.has(id):
		v.sprite.speed_scale = _frozen_speed[id]
		_frozen_speed.erase(id)


# --- Screen shake (1.3) ---------------------------------------------------------

## Starts a shake of `tier` (0 to 3) away from `from_dir` and returns the tier
## actually used: a second tier 2+ inside the window is lowered to tier 1.
## Overlaps take the larger amplitude and the later end, never the sum.
func request_shake(tier: int, from_dir: Vector2 = Vector2.ZERO) -> int:
	if tier <= 0:
		return 0
	tier = mini(tier, tuning.shake_amplitude_px.size() - 1)
	var now: int = now_ms()
	if tier >= 2:
		if now - _last_heavy_shake < tuning.shake_heavy_window_ms:
			tier = 1
		else:
			_last_heavy_shake = now
	var amp: float = minf(tuning.shake_amplitude_px[tier], tuning.shake_max_px) * shake_scale
	var dur: int = mini(tuning.shake_duration_ms[tier], tuning.shake_max_ms)
	if amp <= 0.0 or dur <= 0:
		return tier
	if now < _shake_end:
		_shake_amp = maxf(_shake_amp, amp)
		_shake_end = mini(maxi(_shake_end, now + dur), _shake_start + tuning.shake_max_ms)
	else:
		_shake_amp = amp
		_shake_start = now
		_shake_end = now + dur
		_shake_dir = from_dir.normalized()
	return tier


## The camera offset for now: first half pushed away from the source, then damped noise.
func shake_offset() -> Vector2:
	var now: int = now_ms()
	if now >= _shake_end or _shake_amp <= 0.0:
		return Vector2.ZERO
	var t: float = float(now - _shake_start) / float(maxi(1, _shake_end - _shake_start))
	var decay: float = 1.0 - t
	if t < 0.5 and _shake_dir != Vector2.ZERO:
		return _shake_dir * _shake_amp * sin(t * 2.0 * PI)
	return Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).limit_length(1.0) * _shake_amp * decay


## Tier 3 camera punch.
func punch() -> void:
	if reduced_motion:
		return
	_punch_end = now_ms() + tuning.punch_ms


# --- Damage numbers (1.4) -------------------------------------------------------

## The style for a hit: heal, reflected, hurt_self, hurt_ally, boosted, element, absorbed or plain.
func number_style(info: Dictionary) -> StringName:
	if info.get("heal", false):
		return &"heal"
	if info.get("reflected", false):
		return &"reflected"
	if info.get("on_me", false):
		return &"hurt_self"
	if info.get("on_ally", false):
		return &"hurt_ally"
	if int(info.get("amount", 0)) <= 0 and int(info.get("absorbed", 0)) > 0:
		return &"absorbed"
	if info.get("boosted", false):
		return &"boosted"
	if info.get("element", false):
		return &"element"
	return &"plain"


## A tracked node that was never created stays. A freed one does not.
## Freed instances compare equal to null, so a null check keeps them.
func _tracked_ok(node: Variant) -> bool:
	return typeof(node) == TYPE_NIL or is_instance_valid(node)


## Drops rows whose tracked node has been freed. `key` is "label" or "node".
func _drop_stale(rows: Array[Dictionary], key: String) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for row: Dictionary in rows:
		if _tracked_ok(row[key]):
			kept.append(row)
	return kept


## Shows `amount` on unit `id`, merging into a number on the same unit that
## changed within number_merge_ms (the strongest style wins). Returns the entry.
func add_number(id: int, amount: int, style: StringName, at: Vector2 = Vector2.ZERO, from_x: float = 0.0, tint: Color = Color(0, 0, 0, 0)) -> Dictionary:
	var now: int = now_ms()
	_numbers = _drop_stale(_numbers, "label")
	for d: Dictionary in _numbers:
		if int(d["unit"]) == id and now - int(d["last"]) <= tuning.number_merge_ms and d["style"] != &"heal" and style != &"heal":
			d["total"] = int(d["total"]) + amount
			if tuning.number_rank.get(style, 0) > tuning.number_rank.get(d["style"], 0):
				d["style"] = style
			d["last"] = now
			_style_label(d, tint)
			return d
	while _numbers.size() >= tuning.max_numbers:
		var old: Dictionary = _numbers.pop_front()
		if is_instance_valid(old["label"]):
			(old["label"] as Node).queue_free()
	var d: Dictionary = {"label": null, "unit": id, "total": amount, "style": style, "last": now, "born": now}
	if _world_layer != null:
		d["label"] = _make_number(at, from_x, style)
	_numbers.append(d)
	_style_label(d, tint)
	return d


## Raises the style of the live number on `id` that changed this instant
## (a status lands on the same tick as its damage).
func upgrade_number(id: int, style: StringName, tint: Color = Color(0, 0, 0, 0)) -> void:
	_numbers = _drop_stale(_numbers, "label")
	var now: int = now_ms()
	for d: Dictionary in _numbers:
		if int(d["unit"]) == id and now - int(d["last"]) <= tuning.number_merge_ms:
			if tuning.number_rank.get(style, 0) > tuning.number_rank.get(d["style"], 0):
				d["style"] = style
				_style_label(d, tint)


func live_numbers() -> int:
	return _numbers.size()


func _make_number(at: Vector2, from_x: float, style: StringName) -> Label:
	var l: Label = Label.new()
	l.name = "Number"
	l.size = Vector2(200, 50)
	l.pivot_offset = l.size / 2.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = at + Vector2(-100, -150)
	_world_layer.add_child(l)
	var drift: float = tuning.number_drift_px * (1.0 if at.x >= from_x else -1.0)
	var rise: float = tuning.number_rise_px * (tuning.heal_rise_factor if style == &"heal" else 1.0)
	var life: float = tuning.number_rise_ms / 1000.0
	var pop_s: float = tuning.number_pop_ms / 1000.0
	l.scale = Vector2.ONE * tuning.number_pop_from
	var tw: Tween = l.create_tween()
	var peak: float = 1.0 if reduced_motion else tuning.number_pop_peak
	tw.tween_property(l, "scale", Vector2.ONE * peak, pop_s * 0.6)
	tw.tween_property(l, "scale", Vector2.ONE, pop_s * 0.4)
	var mv: Tween = l.create_tween()
	mv.tween_property(l, "position", l.position + Vector2(drift, -rise), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var fade: Tween = l.create_tween()
	fade.tween_interval(life - tuning.number_fade_ms / 1000.0)
	fade.tween_property(l, "modulate:a", 0.0, tuning.number_fade_ms / 1000.0)
	fade.tween_callback(l.queue_free)
	return l


func _style_label(d: Dictionary, tint: Color) -> void:
	# Cast only after the validity check. `as` on a freed label is a script error,
	# and a freed label compares equal to null, so the cast cannot come first.
	if not is_instance_valid(d["label"]):
		return
	var l: Label = d["label"] as Label
	if l == null:
		return
	var style: StringName = d["style"]
	var ls: LabelSettings = LabelSettings.new()
	ls.font = load(ATKINSON) as Font
	ls.font_size = tuning.number_sizes.get(style, 28)
	ls.font_color = tint if style == &"element" and tint.a > 0.0 else tuning.number_colours.get(style, Color.WHITE)
	ls.outline_size = 4
	ls.outline_color = FightPalette.INK
	l.label_settings = ls
	var n: int = int(d["total"])
	match style:
		&"heal":
			l.text = "+%d" % n
		&"boosted":
			l.text = "^%d" % n
		&"reflected":
			l.text = "<-%d" % n
		&"absorbed":
			l.text = "(%d)" % n
		_:
			l.text = str(n)


# --- Pops (1.5) -----------------------------------------------------------------

## Shows a pop and returns {scale, semitones} after chain escalation: each pop
## of this player's within chain_window_ms is chain_step larger and a
## semitone higher, up to chain_max and chain_max_semitones. At most
## pops_own_max of this player's and pops_others_max of others' (at
## others_scale) show at once; the oldest of the same owner leaves first.
func push_pop(kind: StringName, text: String, at: Vector2, mine: bool = true, colour: Color = FightPalette.BRASS) -> Dictionary:
	var now: int = now_ms()
	var bonus: float = 0.0
	var semis: int = 0
	if mine:
		if now - _chain_last <= tuning.chain_window_ms:
			_chain_count += 1
		else:
			_chain_count = 0
		_chain_last = now
		bonus = minf(_chain_count * tuning.chain_step, tuning.chain_max)
		semis = mini(_chain_count * tuning.chain_semitone_step, tuning.chain_max_semitones)
	var size_scale: float = (1.0 + bonus) * (1.0 if mine else tuning.others_scale)
	_pops = _drop_stale(_pops, "node")
	var cap: int = tuning.pops_own_max if mine else tuning.pops_others_max
	var same: Array[Dictionary] = _pops.filter(func(p: Dictionary) -> bool: return p["mine"] == mine)
	while same.size() >= cap:
		var old: Dictionary = same.pop_front()
		_pops.erase(old)
		if is_instance_valid(old["node"]):
			(old["node"] as Node).queue_free()
	var stack: int = same.size()
	var node: Label = null
	if _world_layer != null:
		node = _make_pop(kind, text, at, size_scale, stack, colour)
	_pops.append({"node": node, "mine": mine, "born": now, "kind": kind})
	var ms: int = tuning.pop_hitstop_ms.get(kind, 0)
	return {"scale": size_scale, "semitones": semis, "hitstop_ms": ms, "stack": stack}


func live_pops(mine: bool) -> int:
	_pops = _drop_stale(_pops, "node")
	return _pops.filter(func(p: Dictionary) -> bool: return p["mine"] == mine).size()


func _make_pop(kind: StringName, text: String, at: Vector2, size_scale: float, stack: int, colour: Color) -> Label:
	var l: Label = Label.new()
	l.name = "Pop"
	l.text = text
	var ls: LabelSettings = LabelSettings.new()
	var fv: FontVariation = FontVariation.new()
	fv.base_font = load(CINZEL) as Font
	fv.variation_opentype = {"wght": 700}
	ls.font = fv
	ls.font_size = roundi(tuning.pop_sizes.get(kind, 40) * size_scale)
	ls.font_color = colour
	ls.outline_size = 6
	ls.outline_color = FightPalette.INK
	l.label_settings = ls
	l.size = Vector2(520, 80)
	l.pivot_offset = l.size / 2.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var y: float = CombatJuice.pop_stagger_y(stack, ls.font_size)
	l.position = _clear_of_telegraphs(at + Vector2(-260, y))
	_world_layer.add_child(l)
	var peak: float = 1.0 if reduced_motion else tuning.pop_peak_scale
	l.scale = Vector2.ONE * CombatJuice.pop_scale_at(0.0, reduced_motion, peak)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * peak, 0.12)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)
	var life_ms: int = tuning.pop_life_ms.get(kind, 900)
	var life: float = (life_ms if life_ms > 0 else 1500) / 1000.0
	tw.tween_interval(maxf(0.0, life - 0.44))
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)
	return l


## Pops nudge upwards until they no longer sit over a live telegraph hex.
func _clear_of_telegraphs(pos: Vector2) -> Vector2:
	var hexes: Dictionary[Vector2i, bool] = _telegraph_hexes()
	var centre: Vector2 = pos + Vector2(260, 40)
	for i: int in 6:
		if not hexes.has(HexCoord.from_pixel(centre).to_vector()):
			break
		centre.y -= HexCoord.HEX_HEIGHT * 0.75
	return centre - Vector2(260, 40)


func _telegraph_hexes() -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	if battle == null:
		return out
	for it: Intent in battle.intents:
		for h: Vector2i in battle.intent_hexes(it):
			out[h] = true
	return out


# --- Sound layers (1.10) --------------------------------------------------------

## Plays `file` on its layer. Applies the repeat rule (blocked inside
## repeat_block_ms, quieter and detuned inside repeat_window_ms), the
## transient-only rule for crowded hits, voice limits (layer 1 is never cut)
## and ducking. Others' sounds go on the Party layer, party_db quieter.
func play_sound(file: String, mine: bool = true, pitch_semitones: float = 0.0) -> bool:
	var now: int = now_ms()
	var layer: int = tuning.sound_layers.get(file, 2)
	if not mine and layer == 2:
		layer = 4
	var hist: Array = _last_play.get(file, [])
	hist = hist.filter(func(t: int) -> bool: return now - t < tuning.repeat_window_ms)
	if not hist.is_empty() and now - int(hist[-1]) < tuning.repeat_block_ms:
		return false
	var vol: float = -tuning.repeat_step_db * hist.size()
	var cents: float = randf_range(-tuning.repeat_pitch_cents, tuning.repeat_pitch_cents) if not hist.is_empty() else 0.0
	hist.append(now)
	_last_play[file] = hist
	if _next_pitch.has(file):
		pitch_semitones += _next_pitch[file]
		_next_pitch.erase(file)
	var transient: bool = false
	if HIT_SOUNDS.has(file):
		_hit_starts = _hit_starts.filter(func(t: int) -> bool: return now - t < tuning.transient_window_ms)
		_hit_starts.append(now)
		transient = _hit_starts.size() > tuning.transient_only_after
	if layer == 4:
		vol += tuning.party_db
	var d_db: float = tuning.duck_db[layer - 1]
	if d_db > 0.0:
		var from: int = tuning.duck_from_layer[layer - 1]
		for l: int in range(from, 6):
			_duck_db[l - 1] = maxf(_duck_db[l - 1], d_db)
			_duck_until[l - 1] = maxi(_duck_until[l - 1], now + tuning.duck_ms[layer - 1])
	var pitch: float = pow(2.0, (pitch_semitones + cents / 100.0) / 12.0)
	sounds.append({"file": file, "layer": layer, "volume_db": vol, "pitch": pitch, "transient": transient})
	if muted:
		return true
	var stream: AudioStream = variants.stream(file) if SfxVariants.has_variants(file) else AssetLookup.sfx(file)
	if stream == null:
		return true
	var p: AudioStreamPlayer = _voice(layer)
	p.stream = stream
	p.bus = SfxVariants.bus_for(file)
	p.volume_db = vol - _duck_now(layer)
	p.pitch_scale = pitch
	p.set_meta(&"base_db", vol)
	p.play()
	_player_start[p] = now
	if transient:
		get_tree().create_timer(TRANSIENT_S).timeout.connect(p.stop)
	return true


## Pitch the next play of `file` (ready clicks by slot, pop chains).
func pitch_next(file: String, semitones: float) -> void:
	_next_pitch[file] = semitones


func ready_click_semitones(slot: int) -> int:
	return slot * tuning.ready_click_semitones_per_slot


## Decibels layer `layer` (1 to 5) is ducked by right now. NightMusic reads layer 5.
func duck_db(layer: int) -> float:
	return _duck_now(layer)


func _duck_now(layer: int) -> float:
	return _duck_db[layer - 1] if now_ms() < _duck_until[layer - 1] else 0.0


## Voices still alive on this layer. A freed player is removed before it is cast.
func _live_voices(layer_index: int) -> Array[AudioStreamPlayer]:
	var pool: Array = _layers[layer_index]
	var live: Array[AudioStreamPlayer] = []
	var stale: bool = false
	for raw: Variant in pool:
		if not is_instance_valid(raw):
			stale = true
			continue
		var player: AudioStreamPlayer = raw as AudioStreamPlayer
		if player == null:
			stale = true
			continue
		live.append(player)
	if stale:
		pool.clear()
		for player: AudioStreamPlayer in live:
			pool.append(player)
	return live


## Stops every sound this layer started (the fight screen calls it on exit).
func stop_sounds() -> void:
	for pool: Array in _layers:
		for p: Variant in pool:
			if p is AudioStreamPlayer and is_instance_valid(p):
				(p as AudioStreamPlayer).stop()


func _voice(layer: int) -> AudioStreamPlayer:
	var live: Array[AudioStreamPlayer] = _live_voices(layer - 1)
	for p: AudioStreamPlayer in live:
		if not p.playing:
			return p
	var pool: Array = _layers[layer - 1]
	var limit: int = tuning.voice_limits[layer - 1]
	if limit == 0 or live.size() < limit:
		var np: AudioStreamPlayer = AudioStreamPlayer.new()
		np.name = "Layer%dVoice%d" % [layer, live.size()]
		add_child(np)
		pool.append(np)
		return np
	var oldest: AudioStreamPlayer = live[0]
	for p: AudioStreamPlayer in live:
		if _player_start.get(p, 0) < _player_start.get(oldest, 0):
			oldest = p
	oldest.stop()
	return oldest


# --- Events ---------------------------------------------------------------------

## Called by the fight screen for every BattleEvent, before its own handling.
func on_event(e: BattleEvent) -> void:
	var T := BattleEvent.Type
	match e.type:
		T.DAMAGE:
			_on_damage(e)
		T.STATUS_APPLIED:
			if battle != null:
				var sd: StatusData = battle.rules.status(e.key)
				if sd != null and sd.element != &"":
					upgrade_number(e.target, &"element", FightPalette.element(sd.element))
				_status_juice(e)
		T.TURNABOUT:
			_pop(&"turnabout", "TURNABOUT", e.target, true)
			_play_own("feel/turnabout", true)
		T.DOUBLES:
			_pop(&"doubles", "DOUBLES", e.actor, e.actor == hero_id)
			_play_own("feel/doubles", e.actor == hero_id)
		T.JACKPOT:
			_pop(&"jackpot", "JACKPOT", e.actor, e.actor == hero_id, FightPalette.LAMP)
			_play_own("feel/jackpot", e.actor == hero_id)
			if e.actor == hero_id:
				request_shake(3)
				punch()
		T.GAUGE_MAXED:
			if e.key == &"boiler":
				request_hitstop(e.actor, tuning.pop_hitstop_ms.get(&"overheat", 0))
				_pop(&"overheat", "OVERHEAT", e.actor, e.actor == hero_id, FightPalette.BONE)
				_play_own("feel/overheat", e.actor == hero_id)
				if e.actor == hero_id:
					request_shake(3)
					punch()
		T.VENT:
			hitstop(&"hit_heavy", e.target, e.actor)
			if e.actor == hero_id:
				request_shake(2)
		T.BUMPED:
			if e.amount >= 2 or e.key == &"skid":
				hitstop(&"hit_heavy", e.actor, e.target)
			if e.actor == hero_id or e.target == hero_id:
				request_shake(1)
			_collision_juice(e)
		T.ANSWER:
			if e.actor == hero_id:
				_answer_stamp(e.key)
		T.ANSWER_TRIGGERED:
			_play_own(AssetLookup.ANSWER_CHIME, e.actor == hero_id)
			answer_plus_one(e.hex, e.actor == hero_id)
		T.CARD_DRAWN:
			if e.actor == hero_id and battle != null and battle.tick > 0:
				pitch_next("slot_draw_pop", ready_click_semitones(e.amount))
				_name_glance(e.amount, e.key)
		T.FACE_ADDED:
			if e.actor == hero_id and hud != null and not hud.faces.is_empty():
				_settle(hud.faces[-1])
		T.DICE_ROLLED:
			if e.actor == hero_id and hud != null and hud.group_buttons.has(e.key):
				_dip(hud.group_buttons[e.key])
		T.ENRAGED:
			if e.actor == hero_id:
				_play_own("feel/drawback_paid", true)
		T.COMMAND_REJECTED:
			if e.actor == hero_id:
				_play_own("feel/card_reject", true)
		T.UNIT_DIED:
			_on_died(e)
		T.BATTLE_ENDED:
			if e.key == &"win":
				_room_clear()
		T.PHASE_CHANGED:
			boss_phase_break(e.actor, e.key, e.amount)
		T.SHELL_ABSORBED:
			_pop(&"guard", CombatJuice.pop_label(&"guard", e.amount), e.target, e.target == hero_id, FightPalette.BRASS)


## Phase break of a boss: 80 ms hit-stop on it and a tier 3 shake on every screen.
## Also the painted banner, vignette pulse and frame-swap pop (section 43).
func boss_phase_break(boss_id: int, phase_id: StringName = &"", phase_index: int = 0) -> void:
	hitstop(&"boss_phase", boss_id)
	request_hitstop(boss_id, CombatJuice.hitstop_ms_for_weight(&"boss_phase"))
	request_shake(3)
	punch()
	_boss_phase_flair(boss_id, phase_id, phase_index)


func _on_damage(e: BattleEvent) -> void:
	var target: Unit = battle.unit(e.target) if battle != null else null
	var source: Unit = battle.unit(e.actor) if battle != null else null
	var kind: StringName = &"hit_light"
	if e.amount >= 6:
		kind = &"hit_heavy"
	elif e.amount >= 4:
		kind = &"hit_medium"
	hitstop(kind, e.target, e.actor)
	_hit_juice(e, target, source)
	if e.target == hero_id and target != null and target.alive and target.hp * 4 < target.max_hp:
		play_sound("feel/heartbeat")
	if e.target == hero_id:
		var big_hitter: bool = source != null and source.enemy != null and (source.enemy.elite or BOSSES.has(source.enemy.id))
		if big_hitter:
			request_shake(3, _dir(e.actor, e.target))
			punch()
		else:
			request_shake(2 if e.amount >= 5 else 1, _dir(e.actor, e.target))
	elif e.actor == hero_id and e.amount >= 4:
		request_shake(1, _dir(e.actor, e.target))


## Shows the damage number for a DAMAGE event. Returns false if there was no
## unit to show it on, so the caller can fall back.
func show_damage(e: BattleEvent, boosted: bool = false, element: Color = Color(0, 0, 0, 0)) -> bool:
	if board == null or board.view_of(e.target) == null:
		return false
	var target: Unit = battle.unit(e.target)
	var absorbed: int = e.detail.trim_prefix("absorbed=").to_int() if e.detail.begins_with("absorbed=") else 0
	var info: Dictionary = {
		"amount": e.amount, "absorbed": absorbed, "boosted": boosted, "element": element.a > 0.0,
		"on_me": e.target == hero_id, "on_ally": target != null and target.is_hero() and e.target != hero_id,
		"reflected": e.key == &"parry" or e.key == &"reflect",
	}
	var style: StringName = number_style(info)
	var amount: int = e.amount if style != &"absorbed" else absorbed
	add_number(e.target, amount, style, _pos(e.target), _pos(e.actor).x, element)
	return true


func _on_died(e: BattleEvent) -> void:
	var u: Unit = battle.unit(e.target) if battle != null else null
	_last_kill_at = _pos(e.target)
	if u == null or u.enemy == null:
		return
	var mine: bool = e.actor == hero_id
	if BOSSES.has(u.enemy.id):
		_boss_died = true
	if CITIZENS.has(u.enemy.id):
		hitstop(&"kill_standard", e.target)
		_vfx("feel/citizen_saved", _last_kill_at)
		_play_own("feel/citizen_saved", mine)
		if mine:
			request_shake(1)
	elif u.enemy.elite or BOSSES.has(u.enemy.id):
		hitstop(&"kill_elite", e.target, e.actor)
		_vfx("feel/kill_elite", _last_kill_at)
		_play_own("feel/kill_elite", mine)
		if mine:
			request_shake(2)
	elif u.enemy.threat >= 2:
		hitstop(&"kill_standard", e.target)
		_vfx("feel/kill_standard", _last_kill_at)
		if mine:
			request_shake(1)
	else:
		_vfx("feel/kill_fodder", _last_kill_at)
		_play_own("feel/kill_fodder", mine)


# --- Card, dice, room clear -------------------------------------------------------

## The Answer bonus: a brass "+1" punches in on `hex` (scale 0.4 to 1.3 to 1,
## a short rise, gone in PLUS_ONE_LIFE_S). It sits in the world layer, so it
## draws over every tile and telegraph; its Ink keyline and Bone rim keep it
## readable on any telegraph colour. Others' pops draw smaller and softer.
## Reduced motion keeps the size still and only fades. Returns the node, or
## null with no board. A missing texture falls back to a "+1" Label.
func answer_plus_one(hex: Vector2i, mine: bool = true) -> Node2D:
	if _world_layer == null:
		return null
	var root: Node2D = Node2D.new()
	root.name = "AnswerPlusOne"
	root.position = HexCoord.from_vector(hex).to_pixel() + PLUS_ONE_OFFSET
	var base: float = 1.0 if mine else tuning.others_scale
	var opacity: float = 1.0 if mine else tuning.others_opacity
	var tex: Texture2D = AssetLookup.answer_plus_one()
	if tex != null:
		var s: Sprite2D = Sprite2D.new()
		s.name = "Sprite"
		s.texture = tex
		s.scale = Vector2.ONE * AssetLookup.HEX_ART_SCALE
		s.modulate.a = opacity
		root.add_child(s)
	else:
		var l: Label = Label.new()
		l.name = "Fallback"
		l.text = "+1"
		var ls: LabelSettings = LabelSettings.new()
		var fv: FontVariation = FontVariation.new()
		fv.base_font = load(CINZEL) as Font
		fv.variation_opentype = {"wght": 700}
		ls.font = fv
		ls.font_size = 72
		ls.font_color = FightPalette.BRASS.lightened(0.25)
		ls.outline_size = 12
		ls.outline_color = FightPalette.INK
		l.label_settings = ls
		l.size = Vector2(160, 90)
		l.position = -l.size / 2.0
		l.pivot_offset = l.size / 2.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.modulate.a = opacity
		root.add_child(l)
	root.scale = Vector2.ONE * base * (1.0 if reduced_motion else 0.4)
	_world_layer.add_child(root)
	var tw: Tween = root.create_tween()
	if not reduced_motion:
		tw.tween_property(root, "scale", Vector2.ONE * base * 1.3, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "scale", Vector2.ONE * base, 0.1)
		tw.tween_interval(PLUS_ONE_LIFE_S - 0.34)
		var rise: Tween = root.create_tween()
		rise.tween_property(root, "position:y", root.position.y - 18.0, PLUS_ONE_LIFE_S).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_interval(PLUS_ONE_LIFE_S - 0.12)
	tw.tween_property(root, "modulate:a", 0.0, 0.12)
	tw.tween_callback(root.queue_free)
	return root


func _answer_stamp(card_id: StringName) -> void:
	_play_own("feel/answer_stamp", true)
	var sv: SlotView = _slot_with(card_id)
	if sv == null or _hud_layer == null:
		return
	var l: Label = Label.new()
	l.name = "AnswerStamp"
	l.text = "½"
	var ls: LabelSettings = LabelSettings.new()
	ls.font = load(CINZEL) as Font
	ls.font_size = tuning.pop_sizes.get(&"answer", 48)
	ls.font_color = FightPalette.HOSTILE.darkened(0.2)
	ls.outline_size = 6
	ls.outline_color = FightPalette.BONE
	l.label_settings = ls
	l.size = Vector2(80, 80)
	l.pivot_offset = l.size / 2.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_layer.add_child(l)
	l.global_position = sv.get_global_rect().get_center() - l.size / 2.0
	l.scale = Vector2.ONE * (1.0 if reduced_motion else 1.6)
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(tuning.pop_life_ms.get(&"answer", 600) / 1000.0 - 0.28)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


func _slot_with(card_id: StringName) -> SlotView:
	if hud == null:
		return null
	for sv: SlotView in hud.slots:
		if sv.card != null and sv.card.id == card_id:
			return sv
	return null


func _name_glance(slot: int, card_id: StringName) -> void:
	if hud == null or _hud_layer == null or slot < 0 or slot >= hud.slots.size():
		return
	var sv: SlotView = hud.slots[slot]
	var l: Label = Label.new()
	l.name = "NameGlance"
	l.text = sv.card.display_name if sv.card != null and sv.card.id == card_id else String(card_id).capitalize()
	l.add_theme_color_override(&"font_color", FightPalette.BONE)
	l.add_theme_font_size_override(&"font_size", 20)
	l.size = Vector2(240, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_layer.add_child(l)
	var r: Rect2 = sv.get_global_rect()
	l.global_position = Vector2(r.get_center().x - 120, r.position.y - 32)
	var tw: Tween = l.create_tween()
	tw.tween_interval(tuning.name_glance_ms / 1000.0 - 0.15)
	tw.tween_property(l, "modulate:a", 0.0, 0.15)
	tw.tween_callback(l.queue_free)


func _settle(c: Control) -> void:
	if reduced_motion or not is_instance_valid(c) or not c.is_inside_tree():
		return
	c.pivot_offset = c.size / 2.0
	var half: float = tuning.face_settle_ms / 2000.0
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * tuning.face_settle_peak, half)
	tw.tween_property(c, "scale", Vector2.ONE, half)


func _dip(c: Control) -> void:
	if reduced_motion or not is_instance_valid(c) or not c.is_inside_tree():
		return
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "position:y", c.position.y + tuning.dice_frame_dip_px, 0.05)
	tw.tween_property(c, "position:y", c.position.y, 0.08)


## Room clear step 1: the last kill at slow speed while the camera eases in.
## Step 2 rings the city's Bell chord. The fight has ended, so this may take longer.
func _room_clear() -> void:
	var steps: PackedFloat32Array = tuning.room_clear_steps_s
	var slow: float = tuning.boss_slowmo_s if _boss_died else steps[1]
	if board != null and not reduced_motion:
		for v: Node in board.get_node("Units").get_children():
			if not is_instance_valid(v):
				continue
			var uv: UnitView = v as UnitView
			if uv != null and is_instance_valid(uv.sprite):
				uv.sprite.speed_scale = tuning.room_clear_slowmo
		var cam: Camera2D = board.camera
		if is_instance_valid(cam) and cam.is_inside_tree():
			var tw: Tween = cam.create_tween()
			tw.tween_property(cam, "zoom", cam.zoom * tuning.room_clear_zoom, slow).set_ease(Tween.EASE_OUT)
		get_tree().create_timer(slow).timeout.connect(_end_slowmo)
	if is_inside_tree():
		get_tree().create_timer(steps[1]).timeout.connect(func() -> void: play_sound("feel/room_clear_chord"))


func _end_slowmo() -> void:
	if board == null:
		return
	for v: Node in board.get_node("Units").get_children():
		if not is_instance_valid(v):
			continue
		var uv: UnitView = v as UnitView
		if uv != null and is_instance_valid(uv.sprite):
			uv.sprite.speed_scale = 1.0


# --- Frame ------------------------------------------------------------------------

func _process(_delta: float) -> void:
	_numbers = _drop_stale(_numbers, "label")
	_pops = _drop_stale(_pops, "node")
	var now: int = now_ms()
	for id: int in _frozen_until.keys():
		if _frozen_until[id] <= now:
			_frozen_until.erase(id)
			_freeze_view(id, false)
	if board != null and is_instance_valid(board.camera):
		# Punch multiplies the player's zoom and then puts it back, so a
		# wheel zoom during the punch is not thrown away.
		var user: Vector2 = board.user_zoom
		if user.x <= 0.0:
			user = board.camera.zoom
		board.camera.offset = shake_offset()
		if now < _punch_end:
			_base_zoom = user
			_zoom_known = true
			board.camera.zoom = user * tuning.punch_zoom
		elif _zoom_known and board.camera.zoom.is_equal_approx(_base_zoom * tuning.punch_zoom):
			board.camera.zoom = user
			_base_zoom = user
		else:
			_base_zoom = user
			_zoom_known = true
		_fade_over_telegraphs()
	for l: int in 5:
		if now >= _duck_until[l]:
			_duck_db[l] = 0.0
		for p: AudioStreamPlayer in _live_voices(l):
			if p.playing:
				p.volume_db = float(p.get_meta(&"base_db", 0.0)) - _duck_db[l]


## Effects that pass over a live telegraph hex draw at over_telegraph_opacity.
func _fade_over_telegraphs() -> void:
	var hexes: Dictionary[Vector2i, bool] = _telegraph_hexes()
	for layer: Node in [board.get_node_or_null("Fx"), _world_layer]:
		if layer == null:
			continue
		for c: Node in layer.get_children():
			if not is_instance_valid(c):
				continue
			var ci: CanvasItem = c as CanvasItem
			if ci == null:
				continue
			var p: Vector2 = (c as Node2D).position if c is Node2D else (c as Control).position + (c as Control).size / 2.0
			ci.self_modulate.a = tuning.over_telegraph_opacity if hexes.has(HexCoord.from_pixel(p).to_vector()) else 1.0


## Full-screen flashes stay under flashes_per_second_below per second, and
## none play with flash reduction on. Returns whether one may play now.
func allow_flash() -> bool:
	if flash_reduction:
		return false
	var now: int = now_ms()
	_flashes = _flashes.filter(func(t: int) -> bool: return now - t < 1000)
	if _flashes.size() >= tuning.flashes_per_second_below - 1:
		return false
	_flashes.append(now)
	return true


# --- Helpers ----------------------------------------------------------------------

func _pos(id: int) -> Vector2:
	return board.unit_position(id) if board != null else Vector2.ZERO


func _dir(from_id: int, to_id: int) -> Vector2:
	if board == null or from_id < 0 or to_id < 0:
		return Vector2.ZERO
	return (_pos(to_id) - _pos(from_id)).normalized()


func _pop(kind: StringName, text: String, unit_id: int, mine: bool, colour: Color = FightPalette.BRASS) -> void:
	var info: Dictionary = push_pop(kind, text, _pos(unit_id), mine, colour)
	pitch_next("feel/" + String(kind), info["semitones"])


func _play_own(file: String, mine: bool) -> void:
	play_sound(file, mine)


func _vfx(file: String, at: Vector2) -> void:
	if board != null:
		board.vfx(file, at)


# --- Combat juice (art guide section 43) ---------------------------------------

## Extra hit-stop, knock, burst and readable pops for a DAMAGE event.
func _hit_juice(e: BattleEvent, target: Unit, source: Unit) -> void:
	var friendly: bool = source != null and target != null and source != target and source.team == target.team and target.team == Unit.Team.HEROES
	var collision: bool = e.key == &"bump" or e.key == &"skid" or (source != null and target != null and source != target and source.team == target.team and target.team == Unit.Team.MONSTERS)
	var boosted: bool = not e.dealt_bonus.is_empty()
	var weight: StringName = CombatJuice.hit_weight(e.amount, friendly, collision, boosted)
	request_hitstop(e.target, CombatJuice.hitstop_ms_for_weight(weight))
	if e.actor >= 0 and e.actor != e.target:
		request_hitstop(e.actor, CombatJuice.hitstop_ms_for_weight(weight))
	var dir: Vector2 = _dir(e.actor, e.target)
	if board != null:
		var view: UnitView = board.view_of(e.target)
		if view != null:
			view.knock_bump(dir, weight, reduced_motion)
		var colour: Color = FightPalette.HOSTILE if friendly else (FightPalette.LAMP if collision else FightPalette.BONE)
		board.impact_burst(_pos(e.target), colour, weight, reduced_motion)
	var absorbed: int = e.detail.trim_prefix("absorbed=").to_int() if e.detail.begins_with("absorbed=") else 0
	if absorbed > 0:
		_pop(&"guard", CombatJuice.pop_label(&"guard", absorbed), e.target, e.target == hero_id, FightPalette.WARD)
	if friendly:
		_pop(&"misfire", CombatJuice.pop_label(&"misfire"), e.target, true, FightPalette.HOSTILE)
	elif collision:
		_pop(&"collision", CombatJuice.pop_label(&"collision"), e.target, false, FightPalette.LAMP)
	if boosted:
		_pop(&"dice", CombatJuice.pop_label(&"dice"), e.target, e.source_hero == hero_id or e.actor == hero_id, FightPalette.LAMP)
	if source != null and source.is_hero() and e.amount > 0 and not friendly:
		var now: int = now_ms()
		_combo_count = CombatJuice.next_combo(_combo_count, now - _combo_last)
		_combo_last = now
		if CombatJuice.combo_ready(_combo_count):
			_pop(&"combo", CombatJuice.pop_label(&"combo", _combo_count), source.id, source.id == hero_id, FightPalette.BRASS)


## Status application pop and a short burst in the family colour.
func _status_juice(e: BattleEvent) -> void:
	var sd: StatusData = battle.rules.status(e.key) if battle != null else null
	var el: StringName = sd.element if sd != null else &""
	var cue: Dictionary = CombatJuice.status_cue(e.key, el)
	var label: String = CombatJuice.pop_label(&"status", 0, str(cue.get("label", "")))
	var col: Color = cue.get("colour", FightPalette.LAMP) as Color
	_pop(&"status", label, e.target, e.actor == hero_id or e.target == hero_id, col)
	if board != null:
		board.impact_burst(_pos(e.target), col, &"standard", reduced_motion)


## Knock and burst when a bump or skid connects. The COLLISION pop rides the DAMAGE.
func _collision_juice(e: BattleEvent) -> void:
	if board == null:
		return
	var dir: Vector2 = _dir(e.actor, e.target) if e.target >= 0 else Vector2.ZERO
	var view: UnitView = board.view_of(e.actor)
	if view != null:
		view.knock_bump(dir, &"collision", reduced_motion)
	board.impact_burst(_pos(e.actor), FightPalette.LAMP, &"collision", reduced_motion)


## Banner, vignette pulse and frame-swap pop for a boss phase shift.
func _boss_phase_flair(boss_id: int, phase_id: StringName, phase_index: int) -> Dictionary:
	var u: Unit = battle.unit(boss_id) if battle != null else null
	var enemy_id: StringName = u.enemy.id if u != null and u.enemy != null else &""
	var boss_name: String = u.enemy.display_name if u != null and u.enemy != null else ""
	var phase_name: String = ""
	if u != null and u.enemy != null and phase_index >= 0 and phase_index < u.enemy.phases.size():
		phase_name = u.enemy.phases[phase_index].display_name
	var banner: Dictionary = CombatJuice.boss_phase_banner(enemy_id, phase_id, phase_name, boss_name)
	last_phase_banner = banner
	if board != null:
		var view: UnitView = board.view_of(boss_id)
		if view != null:
			view.phase_pop(reduced_motion)
		board.impact_burst(_pos(boss_id), FightPalette.LAMP, &"boss_phase", reduced_motion)
	_show_phase_banner(banner)
	return banner


## Painted phase callout on the HUD layer. Headless runs with no HUD skip the nodes.
func _show_phase_banner(banner: Dictionary) -> void:
	if _hud_layer == null:
		return
	if is_instance_valid(_phase_banner):
		_phase_banner.queue_free()
	var plate: PanelContainer = PanelContainer.new()
	plate.name = "PhaseBanner"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plate.offset_left = -280.0
	plate.offset_right = 280.0
	plate.offset_top = 72.0
	plate.offset_bottom = 168.0
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(box)
	var title: Label = Label.new()
	title.text = str(banner.get("title", "PHASE"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_ls: LabelSettings = LabelSettings.new()
	title_ls.font = load(CINZEL) as Font
	title_ls.font_size = 36
	title_ls.font_color = FightPalette.LAMP
	title_ls.outline_size = 8
	title_ls.outline_color = FightPalette.INK
	title.label_settings = title_ls
	box.add_child(title)
	var sub: Label = Label.new()
	sub.text = str(banner.get("subtitle", ""))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub_ls: LabelSettings = LabelSettings.new()
	sub_ls.font = load(ATKINSON) as Font
	sub_ls.font_size = 22
	sub_ls.font_color = FightPalette.BONE
	sub_ls.outline_size = 6
	sub_ls.outline_color = FightPalette.INK
	sub.label_settings = sub_ls
	box.add_child(sub)
	_hud_layer.add_child(plate)
	_phase_banner = plate
	if not flash_reduction and not reduced_motion:
		var veil: ColorRect = ColorRect.new()
		veil.name = "PhaseVignette"
		veil.color = Color(FightPalette.LAMP, 0.18)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_hud_layer.add_child(veil)
		var tw: Tween = veil.create_tween()
		tw.tween_property(veil, "modulate:a", 0.0, 0.45)
		tw.tween_callback(veil.queue_free)
	var life: Tween = plate.create_tween()
	life.tween_interval(1.4)
	life.tween_property(plate, "modulate:a", 0.0, 0.25)
	life.tween_callback(plate.queue_free)
