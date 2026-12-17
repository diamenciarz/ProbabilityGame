extends GutTest
## Menu and combat music (MusicController), the recorded Bell and dice
## variants (SfxVariants), and audio teardown when a fight ends (art guide
## section 37).

const Fixture: GDScript = preload("res://tests/helpers/menu_fixture.gd")

var app: MenuApp


func before_each() -> void:
	AssetLookup.enabled = true
	app = Fixture.make_app()
	add_child_autofree(app)


func after_all() -> void:
	Fixture.clean()


func _quick_fight(autoplay: bool = false) -> FightScreen:
	app.session.quick_fight = true
	var stoker: ClassData = load(FightRunner.CLASS_DIR.path_join("stoker.tres")) as ClassData
	return app.push(&"fight", {"class_data": stoker, "seed": 7, "autoplay": autoplay}) as FightScreen


func _settle() -> void:
	app.music.advance(MusicController.FADE_S + 0.1)


# --- Assets ----------------------------------------------------------------------

func test_variant_and_music_files_resolve() -> void:
	for i: int in range(1, AssetLookup.BELL_TOLL_VARIANTS + 1):
		assert_not_null(AssetLookup.bell_toll_variant(i), "bell_toll_%02d" % i)
	for i: int in range(1, AssetLookup.DICE_ROLL_VARIANTS + 1):
		assert_not_null(AssetLookup.dice_roll_variant(i), "dice_roll_%02d" % i)
	assert_null(AssetLookup.bell_toll_variant(0))
	assert_null(AssetLookup.dice_roll_variant(AssetLookup.DICE_ROLL_VARIANTS + 1))
	var menu: AudioStreamOggVorbis = AssetLookup.menu_music() as AudioStreamOggVorbis
	assert_not_null(menu, "menu.ogg")
	assert_true(menu.loop, "menu.ogg imports looped")
	for i: int in range(1, AssetLookup.COMBAT_MUSIC_TRACKS + 1):
		var t: AudioStreamOggVorbis = AssetLookup.combat_music(i) as AudioStreamOggVorbis
		assert_not_null(t, "combat_%02d.ogg" % i)
		assert_true(t.loop, "combat_%02d.ogg imports looped" % i)
	assert_null(AssetLookup.combat_music(0))


func test_missing_files_give_null() -> void:
	AssetLookup.enabled = false
	assert_null(AssetLookup.bell_toll_variant(1))
	assert_null(AssetLookup.dice_roll_variant(1))
	assert_null(AssetLookup.menu_music())
	assert_null(AssetLookup.combat_music(1))
	assert_null(SfxVariants.new(1).stream("bell_toll"), "no variant and no fallback")
	AssetLookup.enabled = true


# --- Bell and dice variants ---------------------------------------------------------

func test_variants_cover_the_set_and_never_repeat_back_to_back() -> void:
	var v: SfxVariants = SfxVariants.new(3)
	for file: String in ["bell_toll", "dice_tumble"]:
		var count: int = SfxVariants.SETS[file]
		var seen: Dictionary[int, bool] = {}
		var prev: int = 0
		for i: int in 200:
			var n: int = v.pick(file)
			assert_between(n, 1, count)
			if n == prev:
				assert_ne(n, prev, "%s repeated variant %d" % [file, n])
				break
			prev = n
			seen[n] = true
		assert_eq(seen.size(), count, "%s uses every variant" % file)
	assert_eq(v.pick("card_play"), 0, "no variants for other sounds")


func test_variant_streams_and_buses() -> void:
	var v: SfxVariants = SfxVariants.new(5)
	var bell: AudioStream = v.stream("bell_toll")
	assert_eq(bell, AssetLookup.bell_toll_variant(v.last["bell_toll"]), "a recorded bell")
	var dice: AudioStream = v.stream("dice_tumble")
	assert_eq(dice, AssetLookup.dice_roll_variant(v.last["dice_tumble"]), "a recorded roll")
	assert_eq(SfxVariants.bus_for("bell_toll"), &"Bell")
	assert_eq(SfxVariants.bus_for("dice_tumble"), &"Master")
	# The single files stay as fallbacks.
	assert_not_null(AssetLookup.sfx("bell_toll"), "bell_toll.wav")
	assert_not_null(AssetLookup.sfx("dice_roll"), "dice_roll.wav")


func test_game_feel_plays_bell_variants_on_the_bell_bus() -> void:
	var feel: GameFeel = GameFeel.new()
	add_child_autofree(feel)
	feel.attach(null, null, null, -1, app.settings)
	feel.variants = SfxVariants.new(11)
	var streams: Array[AudioStream] = []
	for i: int in 4:
		feel.clock_ms = 10000 * (i + 1)
		assert_true(feel.play_sound("bell_toll"))
		var player: AudioStreamPlayer = _playing_with(feel, feel.variants.last["bell_toll"])
		assert_not_null(player, "a voice plays the picked bell")
		if player != null:
			assert_eq(String(player.bus), "Bell")
			streams.append(player.stream)
			player.stop()
	for i: int in range(1, streams.size()):
		assert_ne(streams[i], streams[i - 1], "no back-to-back repeat")
	assert_eq(feel.sounds[-1]["file"], "bell_toll", "the sound keeps its name")
	feel.clock_ms = 100000
	feel.play_sound("card_play")
	var card: AudioStreamPlayer = null
	for p: Node in feel.find_children("*", "AudioStreamPlayer", true, false):
		if (p as AudioStreamPlayer).playing:
			card = p as AudioStreamPlayer
	if card != null:
		assert_eq(String(card.bus), "Master", "a reused voice goes back to Master")


func _playing_with(feel: GameFeel, variant: int) -> AudioStreamPlayer:
	var want: AudioStream = AssetLookup.bell_toll_variant(variant)
	for p: Node in feel.find_children("*", "AudioStreamPlayer", true, false):
		var player: AudioStreamPlayer = p as AudioStreamPlayer
		if player.playing and player.stream == want:
			return player
	return null


# --- Music --------------------------------------------------------------------------

func test_menu_music_loops_on_the_music_bus() -> void:
	app.push(&"title")
	assert_eq(app.music.mode, MusicController.MENU)
	assert_eq(app.music.track, AssetLookup.MENU_MUSIC)
	var p: AudioStreamPlayer = app.music.active_player()
	assert_true(p.playing, "menu music plays")
	assert_eq(String(p.bus), "Music")
	_settle()
	assert_almost_eq(p.volume_db, 0.0, 0.01, "faded in")
	app.push(&"settings")
	app.pop()
	assert_eq(app.music.history.size(), 1, "menus keep the same track without restarting it")


func test_combat_music_crossfades_from_the_menu_and_back() -> void:
	app.push(&"title")
	_settle()
	var menu_player: AudioStreamPlayer = app.music.active_player()
	var screen: FightScreen = _quick_fight()
	assert_eq(screen.music_mode(), MusicController.COMBAT, "a quick fight has no night stems")
	assert_eq(app.music.mode, MusicController.COMBAT)
	assert_true(app.music.track.begins_with("res://assets/music/combat_0"), app.music.track)
	var combat_player: AudioStreamPlayer = app.music.active_player()
	assert_ne(combat_player, menu_player, "a second player takes the combat track")
	assert_eq(String(combat_player.bus), "Music")
	app.music.advance(MusicController.FADE_S * 0.5)
	assert_true(menu_player.playing and combat_player.playing, "halfway through the crossfade")
	_settle()
	assert_false(menu_player.playing, "the menu track stops once faded out")
	assert_true(combat_player.playing)
	# The pause menu is an overlay: the fight's track keeps going.
	var track: String = app.music.track
	screen.open_pause()
	assert_eq(app.music.track, track)
	app.pop()
	assert_eq(app.music.track, track)
	assert_eq(app.music.history.size(), 2, "pausing does not restart the track")
	app.pop()
	assert_eq(app.music.mode, MusicController.MENU, "back to the menu track")
	assert_eq(app.music.track, AssetLookup.MENU_MUSIC)
	_settle()
	assert_false(combat_player.playing and combat_player.stream != AssetLookup.menu_music(), "combat track faded out")


func test_combat_tracks_vary_and_bosses_get_the_intense_one() -> void:
	var m: MusicController = app.music
	m.rng.seed = 2
	var prev: int = m.pick_combat(false)
	for i: int in 20:
		var n: int = m.pick_combat(false)
		assert_ne(n, prev, "no back-to-back repeat")
		assert_ne(n, AssetLookup.COMBAT_MUSIC_INTENSE, "ordinary fights use combat_01 or combat_02")
		prev = n
	assert_eq(m.pick_combat(true), AssetLookup.COMBAT_MUSIC_INTENSE, "boss or last tide")
	assert_ne(m.pick_combat(false), AssetLookup.COMBAT_MUSIC_INTENSE)


func test_boss_fight_picks_the_intense_track() -> void:
	app.push(&"title")
	var screen: FightScreen = _quick_fight()
	var boss: Unit = null
	for u: Unit in screen.session.battle.units:
		if u.enemy != null:
			boss = u
			break
	assert_not_null(boss, "the quick fight has a monster")
	var was: bool = boss.enemy.boss
	var data: EnemyData = boss.enemy.duplicate() as EnemyData
	data.boss = true
	boss.enemy = data
	assert_true(screen.intense_fight())
	assert_eq(screen.music_mode(), MusicController.COMBAT_INTENSE)
	assert_false(was, "the Dredger is not a boss")


func test_music_yields_to_a_screen_with_its_own_music() -> void:
	app.push(&"title")
	_settle()
	var story: MenuScreen = (load(MenuApp.SCREENS[&"story_intro"]) as GDScript).new() as MenuScreen
	autofree(story)
	var seq: StorySequenceData = StorySequenceData.new()
	seq.id = &"night1_intro"
	story.set(&"_sequence", seq)
	assert_eq(story.music_mode(), MusicController.OWN, "the intro has its own cue")
	app.music.follow(story)
	assert_eq(app.music.mode, MusicController.OWN)
	assert_eq(app.music.track, "")
	app.music.advance(MusicController.YIELD_S + 0.05)
	assert_false(app.music.is_playing(), "faded out under the story cue")
	seq.id = &"night1_outro"
	assert_eq(story.music_mode(), MusicController.MENU, "a sequence without a cue keeps the menu track")
	app.music.follow(app.top())
	assert_eq(app.music.mode, MusicController.MENU, "menu music comes back")
	assert_true(app.music.is_playing())


func test_night_stems_silence_the_controller() -> void:
	app.push(&"title")
	var screen: FightScreen = _quick_fight()
	var stems: NightArt = NightArt.for_night(1)
	assert_not_null(stems, "Night 1 art table")
	screen.art.table = stems
	assert_eq(screen.music_mode(), MusicController.OWN, "NightMusic owns a Night 1 fight")
	app.music.follow(screen)
	app.music.advance(MusicController.YIELD_S + 0.05)
	assert_false(app.music.is_playing(), "no combat track over the night stems")


func test_fight_exit_stops_its_sounds() -> void:
	app.push(&"title")
	var screen: FightScreen = _quick_fight()
	screen.feel.muted = false
	screen.feel.clock_ms = 5000
	screen.play_sfx("bell_toll")
	screen.feel.clock_ms = 9000
	screen.play_sfx("dice_tumble")
	assert_true(screen.sounds_played.has("bell_toll"))
	assert_true(screen.sounds_played.has("dice_tumble"))
	var players: Array[AudioStreamPlayer] = []
	for p: Node in screen.find_children("*", "AudioStreamPlayer", true, false):
		players.append(p as AudioStreamPlayer)
	var any_playing: bool = players.any(func(p: AudioStreamPlayer) -> bool: return p.playing)
	assert_true(any_playing, "the toll and the roll play")
	app.pop()
	for p: AudioStreamPlayer in players:
		assert_false(p.playing, "%s stopped on fight exit" % p.name)
