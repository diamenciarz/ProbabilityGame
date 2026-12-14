extends GutTest
## Night 1 audio (art guide section 36): every Night 1 intent has its 2.5 s
## wind-up sound (a body that loops every beat, a louder final 0.75 s, under
## the music), every class has a hit-confirm under 0.3 s, the accessors give
## null for missing ids or files, and the fight screen plays both.

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")
const NIGHT1_ENEMIES: Array[StringName] = [&"spawnling", &"drowned_citizen", &"brinebloat", &"lamprey", &"choir_singer", &"toll_taker", &"old_gloam"]
const SR: int = 44100
const BEAT: int = 27562
const BODY_END: int = 77175

var app: MenuApp


func after_each() -> void:
	AssetLookup.enabled = true


func after_all() -> void:
	Fixture.clean()


## monster id -> its intent ids, from the enemy data.
func _night1_intents() -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	for id: StringName in NIGHT1_ENEMIES:
		var e: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
		var ids: Array[StringName] = []
		for x: IntentData in e.listed_intents():
			if not ids.has(x.id):
				ids.append(x.id)
		out[id] = ids
	return out


func _class_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for f: String in DirAccess.get_files_at("res://data/classes"):
		if f.ends_with(".tres"):
			out.append((load("res://data/classes/" + f) as ClassData).id)
	return out


## The source WAV's samples (16-bit mono, as the generator writes them), -1..1.
func _samples(path: String) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() <= 44:
		return out
	var n: int = (bytes.size() - 44) / 2
	out.resize(n)
	for i: int in n:
		out[i] = bytes.decode_s16(44 + i * 2) / 32768.0
	return out


func _rms(x: PackedFloat32Array, from: int, to: int) -> float:
	var acc: float = 0.0
	for i: int in range(from, to):
		acc += x[i] * x[i]
	return sqrt(acc / maxf(1.0, to - from))


func test_every_night1_intent_has_a_wind_up_sound() -> void:
	var intents: Dictionary[StringName, Array] = _night1_intents()
	var count: int = 0
	for monster: StringName in intents:
		for intent: StringName in intents[monster]:
			var s: AudioStream = AssetLookup.monster_windup_sound(monster, intent)
			assert_not_null(s, "wind-up for %s/%s" % [monster, intent])
			if s != null:
				assert_almost_eq(s.get_length(), 2.5, 0.01, "%s lasts the 2.5 s warning" % intent)
			count += 1
	assert_eq(count, 36, "36 Night 1 intents")


func test_wind_ups_loop_escalate_and_stay_under_the_music() -> void:
	var intents: Dictionary[StringName, Array] = _night1_intents()
	for monster: StringName in intents:
		for intent: StringName in intents[monster]:
			var x: PackedFloat32Array = _samples(AssetLookup.MONSTER_WINDUP_SFX % [monster, intent])
			assert_eq(x.size(), int(2.5 * SR), "%s length in samples" % intent)
			if x.size() < int(2.5 * SR):
				continue
			var peak: float = 0.0
			var loop_err: float = 0.0
			for i: int in x.size():
				peak = maxf(peak, absf(x[i]))
			for i: int in range(0, BODY_END - BEAT, 7):
				loop_err = maxf(loop_err, absf(x[i] - x[i + BEAT]))
			assert_lt(peak, pow(10.0, -11.5 / 20.0), "%s peaks at -12 dBFS" % intent)
			assert_lt(loop_err, 0.002, "%s body repeats every beat" % intent)
			assert_gt(_rms(x, BODY_END, x.size() - 700), _rms(x, 0, BODY_END) * 1.3, "%s escalates in the last 0.75 s" % intent)


func test_wind_ups_differ_per_intent() -> void:
	var intents: Dictionary[StringName, Array] = _night1_intents()
	var seen: Dictionary[int, String] = {}
	for monster: StringName in intents:
		for intent: StringName in intents[monster]:
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(AssetLookup.MONSTER_WINDUP_SFX % [monster, intent])
			var h: int = hash(bytes)
			assert_false(seen.has(h), "%s differs from %s" % [intent, seen.get(h, "")])
			seen[h] = intent


func test_every_class_has_a_short_hit_confirm() -> void:
	var ids: Array[StringName] = _class_ids()
	assert_eq(ids.size(), 10, "10 classes")
	var seen: Dictionary[int, StringName] = {}
	for id: StringName in ids:
		var s: AudioStream = AssetLookup.class_hit_confirm(id)
		assert_not_null(s, "hit-confirm for %s" % id)
		if s != null:
			assert_lt(s.get_length(), 0.3, "%s hit-confirm under 0.3 s" % id)
		var h: int = hash(FileAccess.get_file_as_bytes(AssetLookup.CLASS_HIT_CONFIRM_SFX % id))
		assert_false(seen.has(h), "%s hit-confirm is its own" % id)
		seen[h] = id


func test_missing_ids_and_files_give_null() -> void:
	assert_null(AssetLookup.monster_windup_sound(&"spawnling", &"no_such_intent"))
	assert_null(AssetLookup.monster_windup_sound(&"no_such_monster", &"spawnling_bite"))
	assert_null(AssetLookup.monster_windup_sound(&"", &"spawnling_bite"))
	assert_null(AssetLookup.monster_windup_sound(&"spawnling", &""))
	assert_null(AssetLookup.class_hit_confirm(&"no_such_class"))
	assert_null(AssetLookup.class_hit_confirm(&""))
	AssetLookup.enabled = false
	assert_null(AssetLookup.monster_windup_sound(&"spawnling", &"spawnling_bite"))
	assert_null(AssetLookup.class_hit_confirm(&"stoker"))


func test_play_position_tracks_the_time_left() -> void:
	assert_almost_eq(WindupSounds.target_position(2.5), 0.0, 0.001, "frame 1 starts the file")
	assert_almost_eq(WindupSounds.target_position(0.75), 1.75, 0.001, "escalation with the overlay")
	assert_almost_eq(WindupSounds.target_position(0.0), 2.5, 0.001, "ends on the hit")
	var long: float = WindupSounds.target_position(4.0)
	assert_true(long >= 0.0 and long < WindupSounds.LOOP, "a longer warning loops the body")
	assert_almost_eq(fposmod(long - (2.5 - 4.0), WindupSounds.LOOP), 0.0, 0.001, "in phase with the hit")


func test_fight_screen_plays_wind_ups_and_hit_confirms() -> void:
	app = Fixture.make_app()
	add_child_autofree(app)
	app.push(&"title")
	app.session.quick_fight = true
	var cls: ClassData = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	var screen: FightScreen = app.push(&"fight", {"class_data": cls, "seed": 7, "autoplay": true}) as FightScreen
	var guard: int = 0
	while not screen.session.battle.ended and guard < 100:
		screen.run_ticks(300)
		guard += 1
	assert_false(screen.windups.started.is_empty(), "wind-ups started (sound or not)")
	for key: String in screen.windups.started:
		var parts: PackedStringArray = key.split("/")
		if not NIGHT1_ENEMIES.has(StringName(parts[0])):
			continue  # monsters past Night 1 have no wind-up sound yet: silent, no error
		assert_not_null(AssetLookup.monster_windup_sound(StringName(parts[0]), StringName(parts[1])), "file for %s" % key)
	assert_true(screen.sounds_played.has("hit_confirm/stoker"), "Stoker hit-confirm on card hits")


## Cosine similarity of magnitude spectra (100 Hz to 4 kHz, 20 Hz steps) over
## the first 0.3 s, at a quarter of the sample rate.
func _spectrum(path: String) -> PackedFloat32Array:
	var x: PackedFloat32Array = _samples(path)
	var n: int = mini(x.size(), 13230) / 4
	var d: PackedFloat32Array = PackedFloat32Array()
	d.resize(n)
	for i: int in n:
		d[i] = (x[4 * i] + x[4 * i + 1] + x[4 * i + 2] + x[4 * i + 3]) * 0.25
	var out: PackedFloat32Array = PackedFloat32Array()
	var f: float = 100.0
	while f < 4000.0:
		var w: float = TAU * f / 11025.0
		var re: float = 0.0
		var im: float = 0.0
		for i: int in n:
			re += d[i] * cos(w * i)
			im -= d[i] * sin(w * i)
		out.append(sqrt(re * re + im * im))
		f += 20.0
	return out


func _cosine(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var ab: float = 0.0
	var aa: float = 0.0
	var bb: float = 0.0
	for i: int in a.size():
		ab += a[i] * b[i]
		aa += a[i] * a[i]
		bb += b[i] * b[i]
	return ab / sqrt(maxf(aa * bb, 1e-12))


func test_hit_confirm_and_wind_up_stay_clear_of_the_layered_notes() -> void:
	var pairs: Array[Array] = [
		["res://assets/sfx/hit_confirm/bellringer.wav", "res://assets/sfx/layered/layer_status_note_3.wav"],
		["res://assets/sfx/windups/spawnling/spawnling_bite.wav", "res://assets/sfx/layered/layer_status_note_1.wav"],
	]
	for pair: Array in pairs:
		var sim: float = _cosine(_spectrum(pair[0]), _spectrum(pair[1]))
		assert_lt(sim, 0.8, "%s vs %s: %.2f" % [pair[0].get_file(), pair[1].get_file(), sim])
