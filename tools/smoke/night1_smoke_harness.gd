class_name Night1SmokeHarness
extends Node
## Headless Night smoke run (docs/architecture.md, Night smoke). Drives the real
## menus from the title screen through class select, the bag pool, the intro,
## the district map, every tide, the boss approach and the boss, the outro and
## the night summary, with the batch bot playing each fight. `night` picks
## the Night: 1 (the Tallow Reach, Old Gloam) by default, or a later one, which
## starts from a campaign save with every earlier Night cleared. It
## reports instead of asserting, so one run can list every problem:
##
## - errors: engine and script errors (push_error, SCRIPT ERROR) seen while it ran;
## - softlocks: no fight progress for `SOFTLOCK_SECONDS` of game time, a fight
##   that never ends, or a screen with no enabled way forward;
## - cards: per card of the class, whether it was drawn, playable, played and
##   did anything (dead cards are judged over several runs by the caller);
## - unlocks: which classes the Codex has locked before and after the Night;
## - the night summary: whether it was reached and its citizens line;
## - the retry path: which Easings the retry screen offered, and the
##   modifiers and speed each later fight was built with.
##
## Settings, unlocks and the campaign slot it uses are its own files; the
## player's slot 1 file is moved aside while a run needs slot 1 and put back.

const SETTINGS_PATH: String = "user://smoke_settings.cfg"
const UNLOCKS_PATH: String = "user://smoke_unlocks.tres"
const SLOT: int = 0
const BACKUP_SUFFIX: String = ".smoke_backup"
const CLASS_IDS: Array[StringName] = [
	&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper",
	&"notary_of_the_deep", &"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter",
]
## Game seconds with no fight progress that count as a soft-lock.
const SOFTLOCK_SECONDS: float = 30.0
## Game seconds after which a fight that has not ended is abandoned.
const FIGHT_CAP_SECONDS: float = 900.0
## Ticks per step of the fight loop.
const CHUNK: int = 15
## Retries (each restarts the Night from its first fight) before the harness
## gives the Night up.
const MAX_RETRIES: int = 2
const MAX_SCREENS: int = 120

## Events that mean a fight moved on (anything that changes who is winning).
const PROGRESS_EVENTS: Array[BattleEvent.Type] = [
	BattleEvent.Type.DAMAGE, BattleEvent.Type.HEAL, BattleEvent.Type.UNIT_DIED,
	BattleEvent.Type.SURFACED, BattleEvent.Type.WAVE_ADVANCED, BattleEvent.Type.PHASE_CHANGED,
	BattleEvent.Type.SUMMONED, BattleEvent.Type.BUILDING_DAMAGED, BattleEvent.Type.DOWNED,
	BattleEvent.Type.REVIVED, BattleEvent.Type.BATTLE_ENDED,
]
## Events that show a card play did something.
const EFFECT_EVENTS: Array[BattleEvent.Type] = [
	BattleEvent.Type.DAMAGE, BattleEvent.Type.HEAL, BattleEvent.Type.WARD_GAINED,
	BattleEvent.Type.RIND_GAINED, BattleEvent.Type.STATUS_APPLIED, BattleEvent.Type.PUSHED,
	BattleEvent.Type.MOVED, BattleEvent.Type.BUMPED, BattleEvent.Type.DROWNED,
	BattleEvent.Type.SUMMONED, BattleEvent.Type.TERRAIN_SET, BattleEvent.Type.BUTTER_LAID,
	BattleEvent.Type.FUSE_LIT, BattleEvent.Type.RITE_STARTED, BattleEvent.Type.GAUGE_CHANGED,
	BattleEvent.Type.FACE_ADDED, BattleEvent.Type.FACE_CHANGED, BattleEvent.Type.TELEGRAPH_DELAYED,
	BattleEvent.Type.TELEGRAPH_ROTATED, BattleEvent.Type.TELEGRAPH_CANCELLED, BattleEvent.Type.SWAPPED,
	BattleEvent.Type.COIN_TOSSED, BattleEvent.Type.BELL_MOVED, BattleEvent.Type.COOLDOWN_REFUND,
	BattleEvent.Type.ENRAGED, BattleEvent.Type.GLIDED, BattleEvent.Type.VENT, BattleEvent.Type.BURST,
	BattleEvent.Type.SHELL_BROKEN, BattleEvent.Type.UNIT_DIED,
]

var watch: ErrorWatch
var app: MenuApp
var _report: Dictionary = {}
var _cursor: int = 0
var _current_card: StringName = &""
var _current_tick: int = -1
## "hero id:group" -> card that loaded that group's next roll (LOAD_DIE has
## no event of its own; it shows on the next roll).
var _loaded_by: Dictionary = {}
## Cards with a Hasten effect, by id.
var _hastes: Dictionary = {}
## A class added to the starter list for one run (see run_night).
var _forced: StringName = &""
## Play every Night with Skip lessons (the profile counts as having cleared
## Night 1, and the lobby's Skip lessons is switched on): standard tide mixes.
var skip_lessons: bool = false
## The Night played. Above 1, the campaign slot starts with Nights 1 to
## night - 1 cleared, so night select opens on this Night.
var night: int = 1


func _ready() -> void:
	watch = ErrorWatch.new()
	OS.add_logger(watch)


func _exit_tree() -> void:
	if watch != null:
		OS.remove_logger(watch)


## One solo Night (`night`) for `class_id`. With `lose_first`, the first fight is
## lost on purpose, retried once, and the Night carried on (the retry path).
## On that retry the harness switches on every Easing the retry screen offers.
## With `give_up_first`, the first fight is lost and the Night abandoned (the
## loss path: the summary must unlock nothing).
func run_night(class_id: StringName, seed: int, lose_first: bool = false, give_up_first: bool = false) -> Dictionary:
	_report = {
		"class": String(class_id), "seed": seed, "result": "", "fights_won": 0, "fights_lost": 0,
		"retries": 0, "errors": 0, "first_error": "", "softlocks": [], "screens": [],
		"cards": {}, "locked_before": [], "locked_after": [], "unlocked_by_run": [],
		"summary_won": null, "seconds": 0.0, "citizens_shown": "", "easings_offered": [],
		"fight_modifiers": [],
	}
	var errors_before: int = watch.errors
	var first_before: String = watch.first
	var start_ms: int = Time.get_ticks_msec()
	_begin_files()
	_open_app()
	if skip_lessons:
		app.unlocks.mark_cleared(1)
	_clear_earlier_nights()
	_report["locked_before"] = _locked_classes()
	_report["class_forced_open"] = open_for_run(class_id)
	# Play Night starts the CampaignRun, which draws Night 5's Weight signs
	# from the session RNG. Pin both before that press so the smoke seed
	# replays the same Night.
	app.session.fight_seed = seed
	app.session.rng = SimRng.new(seed)
	if _press("PlayButton") and _press("Campaign") and _press("Slot1") and _press("PlayNight"):
		if _expect("lobby"):
			app.session.fight_seed = seed
			app.session.rng = SimRng.new(seed)
			var toggle: CheckButton = app.top().get(&"ready_toggle") as CheckButton
			if toggle != null:
				toggle.button_pressed = true
			var skip: CheckButton = app.top().get(&"skip_toggle") as CheckButton
			if skip_lessons and skip != null and skip.visible and not skip.disabled:
				skip.button_pressed = true
			_report["skip_lessons"] = app.session.campaign != null and app.session.campaign.skip_lessons
			if _press("Start") and _press(String(class_id)) and _press("Confirm"):
				# Lobby Start replaces the seed with the campaign save's. The
				# smoke seed is the one the caller asked for.
				app.session.fight_seed = seed
				_drive(lose_first, give_up_first)
	close_forced()
	_report["locked_after"] = _locked_classes()
	var gained: Array = []
	for k: String in _report["locked_before"]:
		if not (_report["locked_after"] as Array).has(k):
			gained.append(k)
	_report["unlocked_by_run"] = gained
	_close_app()
	_end_files()
	_report["errors"] = watch.errors - errors_before
	if int(_report["errors"]) > 0 and watch.first != first_before:
		_report["first_error"] = watch.first
	elif int(_report["errors"]) > 0:
		_report["first_error"] = "(same first error as an earlier run) " + watch.first
	_report["seconds"] = float(Time.get_ticks_msec() - start_ms) / 1000.0
	if String(_report["result"]).is_empty():
		_report["result"] = "stuck"
	return _report


# --- Screens ------------------------------------------------------------------

func _drive(lose_first: bool, give_up_first: bool) -> void:
	var lost_on_purpose: bool = false
	var steps: int = 0
	while steps < MAX_SCREENS:
		steps += 1
		var screen: String = String(app.top().name)
		(_report["screens"] as Array).append(screen)
		match screen:
			"bag_pool":
				if not _press("Done"):
					return
			"story_intro":
				if not _press("Skip"):
					return
			"tallow_map":
				if not _press("Begin"):
					return
			"deck_view":
				if not _press("StartFight"):
					return
			"fight":
				var purpose: bool = (lose_first or give_up_first) and not lost_on_purpose
				var outcome: String = _play_fight(purpose)
				if purpose:
					lost_on_purpose = true
				if outcome == "abandoned":
					_report["result"] = "softlock"
					return
				if not _expect("fight_result"):
					return
				if outcome == "win":
					_report["fights_won"] = int(_report["fights_won"]) + 1
					if not _press("Continue"):
						return
				else:
					_report["fights_lost"] = int(_report["fights_lost"]) + 1
					# Retry restarts the whole Night, so the cap counts every retry.
					var give_up: bool = (give_up_first and purpose) or int(_report["retries"]) >= MAX_RETRIES
					if give_up:
						if not _press("Continue"):
							return
					else:
						_report["retries"] = int(_report["retries"]) + 1
						if lose_first and purpose:
							_switch_on_easings()
						if not _press("Retry"):
							return
			"night_summary":
				_report["summary_won"] = bool(app.top().args.get("won", false))
				_report["fights_won"] = app.session.fights_won
				var home: Label = app.top().find_child("CitizensHome", true, false) as Label
				_report["citizens_shown"] = home.text if home != null else ""
				_report["result"] = "cleared" if bool(_report["summary_won"]) else "lost"
				if not _press("Continue"):
					return
				_expect("lobby")
				return
			_:
				_softlock("screen %s has no way forward the harness knows" % screen)
				return
	_softlock("more than %d screens without reaching the night summary" % MAX_SCREENS)


func _press(node_name: String) -> bool:
	var top: MenuScreen = app.top()
	var screen: String = String(top.name) if top != null else "(none)"
	var b: BaseButton = top.find_child(node_name, true, false) as BaseButton if top != null else null
	if b == null:
		_softlock("no way forward: %s has no %s button" % [screen, node_name])
		return false
	if b.disabled:
		_softlock("no way forward: %s button on %s is disabled" % [node_name, screen])
		return false
	b.pressed.emit()
	return true


func _expect(screen: String) -> bool:
	var top: MenuScreen = app.top()
	var now: String = String(top.name) if top != null else "(none)"
	if now != screen:
		_softlock("expected the %s screen, got %s" % [screen, now])
		return false
	return true


func _softlock(what: String) -> void:
	(_report["softlocks"] as Array).append(what)
	if String(_report["result"]).is_empty():
		_report["result"] = "softlock"


## Every Easing toggle on the retry screen, switched on.
func _switch_on_easings() -> void:
	var offered: Array = _report["easings_offered"]
	for n: Node in app.top().find_children("Easing_*", "CheckButton", true, false):
		var cb: CheckButton = n as CheckButton
		offered.append(String(cb.name).trim_prefix("Easing_"))
		if not cb.disabled:
			cb.button_pressed = true


# --- Fights -------------------------------------------------------------------

func _play_fight(lose_on_purpose: bool) -> String:
	var fight: FightScreen = app.top() as FightScreen
	var b: Battle = fight.session.battle
	if not lose_on_purpose:
		fight.autoplay = FightAutoplay.new(fight, BotPolicy.new(b.rules, "batch"))
	_cursor = 0
	_current_card = &""
	_current_tick = -1
	_loaded_by.clear()
	_note_deck(b)
	var mods: Array = []
	for m: ModifierData in b.setup.modifiers:
		mods.append(String(m.id))
	(_report["fight_modifiers"] as Array).append({"encounter": String(b.setup.encounter.id), "modifiers": mods, "speed_percent": b.modifier_speed_percent, "friendly_percent": b.friendly_percent, "no_harmful_ally_status": b.no_harmful_ally_status})
	var rate: int = b.rules.tick_rate
	var quiet: int = 0
	var flagged: bool = false
	var name: String = String(b.setup.encounter.id)
	while not b.ended:
		if lose_on_purpose:
			for u: Unit in b.heroes():
				if u.active():
					b._deal_damage(u, u, u.hp + 999, -1, false, &"smoke_loss")
		fight.run_ticks(CHUNK)
		_sample_cards(b)
		if _scan_events(b):
			quiet = 0
		else:
			quiet += CHUNK
		if quiet >= int(SOFTLOCK_SECONDS * rate) and not flagged:
			flagged = true
			(_report["softlocks"] as Array).append("%s: no fight progress for %d s from %.0f s (tick %d); %s" % [name, int(SOFTLOCK_SECONDS), float(b.tick - quiet) / rate, b.tick - quiet, _state(b)])
		if b.tick >= int(FIGHT_CAP_SECONDS * rate):
			(_report["softlocks"] as Array).append("%s: fight not over after %d s; abandoned" % [name, int(FIGHT_CAP_SECONDS)])
			return "abandoned"
	var outcome: String = b.outcome
	fight.finish()
	return outcome


## Every card the hero could draw this fight counts as part of its deck.
func _note_deck(b: Battle) -> void:
	for u: Unit in b.heroes():
		var hand: CardHand = u.hero.hand
		for list: Array[CardData] in [hand.slots, hand.pile, hand.discard, hand.keepsake_of]:
			for c: CardData in list:
				if c != null:
					_card(c.id)


func _card(id: StringName) -> Dictionary:
	var cards: Dictionary = _report["cards"]
	if not cards.has(String(id)):
		cards[String(id)] = {"drawn": false, "playable": false, "played": 0, "effect": false}
	return cards[String(id)]


func _sample_cards(b: Battle) -> void:
	for u: Unit in b.heroes():
		var hand: CardHand = u.hero.hand
		for i: int in hand.slots.size():
			var c: CardData = hand.slots[i]
			if c == null:
				continue
			var row: Dictionary = _card(c.id)
			row["drawn"] = true
			if not bool(row["playable"]) and hand.clocks[i].is_ready() and b.can_play(u, c):
				row["playable"] = true


## Reads new battle events. True when one of them is fight progress.
func _scan_events(b: Battle) -> bool:
	var moved: bool = false
	while _cursor < b.events.size():
		var e: BattleEvent = b.events[_cursor]
		_cursor += 1
		if PROGRESS_EVENTS.has(e.type) and not (e.type == BattleEvent.Type.DAMAGE and e.amount <= 0):
			moved = true
		if e.tick != _current_tick:
			_current_card = &""
			_current_tick = e.tick
		if e.type == BattleEvent.Type.CARD_PLAYED:
			var row: Dictionary = _card(e.key)
			row["played"] = int(row["played"]) + 1
			row["drawn"] = true
			row["playable"] = true
			_current_card = e.key
			var played: CardData = _card_data(b, e.actor, e.key)
			if played != null:
				for fx: EffectData in played.effects:
					if fx.kind == EffectData.Kind.HASTEN:
						_hastes[e.key] = true
					if fx.kind == EffectData.Kind.LOAD_DIE:
						_loaded_by["%d:%s" % [e.target if e.target >= 0 else e.actor, fx.group]] = e.key
			continue
		if e.type == BattleEvent.Type.COOLDOWN_READY and _current_card != &"" and _hastes.has(_current_card):
			# A card that cuts a cooldown to zero (Hasten) shows only this.
			_card(_current_card)["effect"] = true
			continue
		if e.type == BattleEvent.Type.DICE_ROLLED:
			var k: String = "%d:%s" % [e.actor, e.key]
			if _loaded_by.has(k):
				_card(_loaded_by[k])["effect"] = true
				_loaded_by.erase(k)
			# A roll a card forced (Riddle the Grate's REROLL_BLANKS) is its effect.
			if e.source_card != &"" and (_report["cards"] as Dictionary).has(String(e.source_card)):
				_card(e.source_card)["effect"] = true
			_current_card = &""
			continue
		if e.type == BattleEvent.Type.CLASS_MOVE:
			_current_card = &""
			continue
		# Collateral's hold is a FACE_SPENT. The Bell that returns the face is
		# a later FACE_ADDED carrying the same source card.
		if e.type == BattleEvent.Type.FACE_SPENT and e.source_card != &"" and (_report["cards"] as Dictionary).has(String(e.source_card)):
			_card(e.source_card)["effect"] = true
			continue
		if not EFFECT_EVENTS.has(e.type):
			continue
		if e.type == BattleEvent.Type.DAMAGE and (e.amount <= 0 or e.target == e.actor):
			continue
		if _current_card != &"":
			_card(_current_card)["effect"] = true
		if e.source_card != &"" and (_report["cards"] as Dictionary).has(String(e.source_card)):
			_card(e.source_card)["effect"] = true
	return moved


func _card_data(b: Battle, hero_id: int, id: StringName) -> CardData:
	for u: Unit in b.heroes():
		if u.id != hero_id:
			continue
		var hand: CardHand = u.hero.hand
		for list: Array[CardData] in [hand.slots, hand.pile, hand.discard, hand.keepsake_of]:
			for c: CardData in list:
				if c != null and c.id == id:
					return c
	return null


## One line on who is left and where, for a soft-lock report.
func _state(b: Battle) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for u: Unit in b.heroes():
		parts.append("hero %s %d HP at %s" % [u.hero.class_data.id, u.hp, u.hex])
	for u: Unit in b.monsters():
		var id: String = String(u.enemy.id) if u.enemy != null else "?"
		parts.append("%s %d HP at %s%s" % [id, u.hp, u.hex, " (canal)" if b.board.cell(u.hex) == Board.Cell.CANAL else ""])
	parts.append("%d waiting to surface" % b.pending_spawns().size())
	return ", ".join(parts)


# --- App and files --------------------------------------------------------------

func _open_app() -> void:
	app = MenuApp.new()
	app.settings_path = SETTINGS_PATH
	app.unlocks_path = UNLOCKS_PATH
	app.campaign_slots_root = ""
	app.auto_start = false
	app.size = Vector2(1920, 1080)
	add_child(app)
	# Nights are what this harness checks; tools/road_smoke.gd walks the roads.
	RoadBook.load_default().mark_all_walked(app.unlocks)
	app.push(&"title")


## Opens `class_id` for this run only when class select would not let a
## player pick it (CodexIndex.class_open), by adding it to the starter list
## class_open reads. True when it had to. close_forced() takes it back out
## before the unlocks after the Night are read (and _close_app does if the run
## stops early), so a real player still sees the class locked.
func open_for_run(class_id: StringName) -> bool:
	if app.codex.class_open(class_id):
		return false
	app.codex.starters.starter_classes.append(class_id)
	_forced = class_id
	return true


func close_forced() -> void:
	if _forced != &"" and app != null:
		app.codex.starters.starter_classes.erase(_forced)
	_forced = &""


func _close_app() -> void:
	close_forced()
	if app != null:
		app.free()
		app = null


## A later Night: the campaign slot has every earlier Night cleared (and the
## profile has too), so night select opens on `night` and the classes those
## Nights unlock are open.
func _clear_earlier_nights() -> void:
	if night <= 1:
		return
	var save: CampaignSave = CampaignSave.load_or_new(CampaignSave.slot_path(SLOT))
	for n: int in range(1, night):
		save.record_clear(n)
		app.unlocks.mark_cleared(n)
	save.save_to(CampaignSave.slot_path(SLOT))
	# The Codex reads the session's save; Slot 1 loads this same file again.
	app.session.save = save
	app.refresh_codex_campaigns()


## Classes class select will not let a player pick (CodexIndex.class_open).
func _locked_classes() -> Array:
	var out: Array = []
	for id: StringName in CLASS_IDS:
		if not app.codex.class_open(id):
			out.append(String(id))
	return out


func _begin_files() -> void:
	var slot: String = CampaignSave.slot_path(SLOT)
	if FileAccess.file_exists(slot) and not FileAccess.file_exists(slot + BACKUP_SUFFIX):
		DirAccess.rename_absolute(slot, slot + BACKUP_SUFFIX)
	_remove(slot)
	_remove(SETTINGS_PATH)
	_remove(UNLOCKS_PATH)


func _end_files() -> void:
	var slot: String = CampaignSave.slot_path(SLOT)
	_remove(slot)
	_remove(SETTINGS_PATH)
	_remove(UNLOCKS_PATH)
	if FileAccess.file_exists(slot + BACKUP_SUFFIX):
		DirAccess.rename_absolute(slot + BACKUP_SUFFIX, slot)


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
