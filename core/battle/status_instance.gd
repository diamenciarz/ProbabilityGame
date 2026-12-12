class_name StatusInstance
extends RefCounted
## A status on one unit.

var data: StatusData
var stacks: int = 1
## Bells left; 0 = no timer.
var bells_left: int = 0
## Increases with every application, to find the most recent status.
var order: int = 0
## Unit that applied it, for damage credit.
var source_id: int = -1
