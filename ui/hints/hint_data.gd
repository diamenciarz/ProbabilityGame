class_name HintData
extends Resource
## One edge hint (first-night.md 2.3): when it may show, what it says, what it
## points at and when it retires for good. One resource per row in
## data/hints/. HintDirector reads these; adding a hint that uses the known
## triggers, conditions, pointers and retire rules needs no code.
##
## Triggers: intent_declared, intent_landed (a telegraph resolved and hit your
## hero), aiming (the aim preview changed), status_stacks (a monster's
## `status_id` reaches `status_stacks`), move_ready (your Move is ready, checked
## when it becomes ready and on every Bell and half-Bell), parried (your hit was
## parried), shell_reflect (a Barnacle shell hurt you), face_expired (one of your
## Tray faces faded), recoil_hurt (a Recoil cost you HP), heavy_declared (a Slow
## telegraph was declared).
##
## Conditions (all must hold): covers_you, first_of_fight, took_damage,
## hand_locked_at_declare, would_answer, beside_status (a hero stands next to
## the monster), move_ready_no_answer, monster_in_intent, ally_outlined,
## self_outlined, enemy_lane (`enemy_id`), gauge_at_most (`condition_amount`),
## ready_socket_card, no_ward.
##
## Points at: intent_badge, bell_dial, aim_half_mark, hand, unit, move_button,
## turnabout_arrow, ally, hero, lane_hex, gauge, order_badge, guard_icon,
## shell_number, faded_face, hp.
##
## Retire: none, escaped_intent, with_hint (`retire_with` retired), answers,
## bells_ready (a card ready on `retire_count` Bells in a row), burst_hits (a
## `status_id` burst hit 2+ monsters), moves_out (Moves that leave a
## telegraph), turnabout, clean_aims (aims with an ally outlined that end
## without hitting one), safe_self_aims (aims that would hurt you, cancelled or
## made free), skid (a skid collision, or a skid that re-aims a line onto a
## monster), card_hits (`retire_card` hit `retire_hits` monsters in one play),
## heavy_soaked (half a heavy attack's damage or less).

@export var id: StringName = &""
## The `lessons_done` id: in New only, a hint whose lesson is done never
## shows, and retiring the hint marks the lesson done. Empty for reactive hints.
@export var lesson: StringName = &""
## The tide the lesson belongs to (first-night.md 2.2). The hint can show in
## this tide and any later tide of the Night; empty for reactive hints.
@export var from_tide: StringName = &""
## Reactive hints show in any fight of any night (not only Night 1 lessons).
@export var reactive: bool = false
## At most 8 words.
@export var text: String = ""
## Codex entry that F1 / Select opens from the hint.
@export var codex_key: String = ""
@export var trigger: StringName = &""
@export var conditions: Array[StringName] = []
@export var condition_amount: int = 0
## status_stacks / burst_hits: the status, and stacks it must reach.
@export var status_id: StringName = &""
@export var status_stacks: int = 0
@export var points_at: StringName = &""
@export var retire: StringName = &"none"
@export var retire_count: int = 1
@export var retire_with: StringName = &""
@export var retire_card: StringName = &""
@export var retire_hits: int = 2
## Times it may show per profile (per fight when Hints is All).
@export var max_shows: int = 1
## Class lesson: only that class's player sees it. Empty for everyone.
@export var class_id: StringName = &""
## enemy_lane: the monster that must cross one hex to reach the hero.
@export var enemy_id: StringName = &""
## move_ready: only this class Move.
@export var move_id: StringName = &""
## Party lessons need 2+ heroes; solo lessons need exactly 1.
@export var party_only: bool = false
@export var solo_only: bool = false
## While the lesson is open, this card's hand slot pulses when the gauge is at
## least `pulse_gauge_min` and `pulse_adjacent` monsters stand next to the hero.
@export var pulse_card: StringName = &""
@export var pulse_gauge_min: int = 0
@export var pulse_adjacent: int = 0


func word_count() -> int:
	return text.split(" ", false).size()
