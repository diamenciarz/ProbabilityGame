class_name GameFeelTuning
extends Resource
## Every game-feel number from docs/campaign/first-night.md section 1, in one
## resource (res://data/feel/game_feel.tres). GameFeel reads only this, so
## tuning is a data change. Times are milliseconds unless the name says _s.
## Nothing here touches the simulation: feel is drawn on each screen only.

@export_group("Hit-stop (1.2)")
## Freeze length per event kind: hit_light, hit_medium, hit_heavy, combo,
## volley_late, kill_standard, kill_elite, jackpot, dread_hit, boss_phase.
@export var hitstop_ms: Dictionary[StringName, int] = {}
## What freezes per event kind: 0 nothing, 1 the target, 2 target and hitter, 3 the Tray.
@export var hitstop_freezes: Dictionary[StringName, int] = {}
@export var hitstop_cap_ms: int = 0
@export var hitstop_window_ms: int = 0
@export var hitstop_window_max_ms: int = 0

@export_group("Screen shake (1.3)")
## Index = tier 0 to 3.
@export var shake_amplitude_px: PackedFloat32Array = PackedFloat32Array()
@export var shake_duration_ms: PackedInt32Array = PackedInt32Array()
@export var shake_max_px: float = 0.0
@export var shake_max_ms: int = 0
## At most one tier 2+ shake starts per window; later ones drop to tier 1.
@export var shake_heavy_window_ms: int = 0
@export var punch_zoom: float = 1.0
@export var punch_ms: int = 0

@export_group("Damage numbers (1.4)")
## Styles: plain, element, boosted, heal, absorbed, reflected, hurt_self, hurt_ally.
@export var number_colours: Dictionary[StringName, Color] = {}
@export var number_sizes: Dictionary[StringName, int] = {}
## Merge keeps the strongest style; a higher rank wins.
@export var number_rank: Dictionary[StringName, int] = {}
@export var number_pop_from: float = 0.0
@export var number_pop_peak: float = 0.0
@export var number_pop_ms: int = 0
@export var number_rise_px: float = 0.0
@export var number_rise_ms: int = 0
@export var number_fade_ms: int = 0
@export var number_drift_px: float = 0.0
@export var number_merge_ms: int = 0
@export var heal_rise_factor: float = 1.0

@export_group("Pops (1.5)")
## Pops: answer, duet, volley_x2, volley_x3, combo, turnabout, doubles, jackpot, overheat, tide_turned.
@export var pop_sizes: Dictionary[StringName, int] = {}
## 0 = lasts while its window lasts (Volley plates).
@export var pop_life_ms: Dictionary[StringName, int] = {}
@export var pop_hitstop_ms: Dictionary[StringName, int] = {}
@export var pop_peak_scale: float = 1.0
@export var chain_window_ms: int = 0
@export var chain_step: float = 0.0
@export var chain_max: float = 0.0
@export var chain_semitone_step: int = 0
@export var chain_max_semitones: int = 0
@export var pops_own_max: int = 0
@export var pops_others_max: int = 0

@export_group("Card play and auto-draw (1.6)")
@export var card_commit_ms: int = 0
@export var card_land_ms: int = 0
@export var card_lift_px: float = 0.0
@export var card_tilt_deg: float = 0.0
@export var face_fly_ms: int = 0
@export var face_gap_ms: int = 0
@export var name_glance_ms: int = 0
## Ready click pitch step per slot position (a whole tone).
@export var ready_click_semitones_per_slot: int = 0
@export var answer_glint_pulses: int = 0

@export_group("Dice (1.7)")
@export var dice_stagger_ms: int = 0
@export var dice_tumble_ms: int = 0
@export var dice_frame_dip_px: float = 0.0
@export var face_settle_peak: float = 1.0
@export var face_settle_ms: int = 0

@export_group("Kills and room clear (1.9)")
@export var fodder_sink_ms: int = 0
@export var elite_stagger_ms: int = 0
## Start of steps 1 to 4 and the end of step 4, in seconds.
@export var room_clear_steps_s: PackedFloat32Array = PackedFloat32Array()
@export var room_clear_slowmo: float = 1.0
@export var room_clear_zoom: float = 1.0
@export var boss_slowmo_s: float = 0.0
@export var continue_from_s: float = 0.0

@export_group("Sound layers (1.10)")
## Index = layer - 1 (1 Warning, 2 You, 3 Threats, 4 Party, 5 Bed). 0 = never cut.
@export var voice_limits: PackedInt32Array = PackedInt32Array()
@export var duck_db: PackedFloat32Array = PackedFloat32Array()
@export var duck_ms: PackedInt32Array = PackedInt32Array()
## The highest-numbered layer each layer ducks starts here (0 = ducks nothing).
@export var duck_from_layer: PackedInt32Array = PackedInt32Array()
@export var party_db: float = 0.0
@export var transient_only_after: int = 0
@export var transient_window_ms: int = 0
@export var repeat_block_ms: int = 0
@export var repeat_window_ms: int = 0
@export var repeat_step_db: float = 0.0
@export var repeat_pitch_cents: float = 0.0
@export var dread_music_duck_db: float = 0.0
@export var dread_music_duck_ms: int = 0
## Sound file (as AssetLookup.sfx takes it) to layer 1 to 5. Unlisted files are layer 2.
@export var sound_layers: Dictionary[String, int] = {}

@export_group("Readability caps (1.11)")
@export var max_numbers: int = 0
@export var max_particles: int = 0
@export var others_particle_floor: float = 0.0
@export var others_scale: float = 1.0
@export var others_opacity: float = 1.0
@export var over_telegraph_opacity: float = 1.0
## Full-screen flashes stay under this many per second.
@export var flashes_per_second_below: int = 0


static func load_default() -> GameFeelTuning:
	return load("res://data/feel/game_feel.tres") as GameFeelTuning
