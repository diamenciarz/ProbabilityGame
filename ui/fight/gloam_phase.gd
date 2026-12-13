class_name GloamPhase
extends RefCounted
## One moment of an optional Gloam timer. `phase` is 0 at a ring (a rim)
## and 1 at the next ring. `swing_index` counts swings from 0.

var phase: float = 0.0
var swing_index: int = 0
var period_ticks: int = 0
## Set when this value came from clapper data. Otherwise the UI config is used.
var rim_speed_ratio: float = 0.75
var has_ratio: bool = false
