class_name ErrorWatch
extends Logger
## Counts engine and script errors while it is registered (--autoplay exits
## non-zero when any happened).

var errors: int = 0
var first: String = ""


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	errors += 1
	if first.is_empty():
		first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _log_message(_message: String, _error: bool) -> void:
	pass
