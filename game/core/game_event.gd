class_name GameEvent
extends RefCounted
## Something that happened, in order. `data` holds what the view needs to show it.

var type: StringName
var data: Dictionary


func _init(event_type: StringName, event_data: Dictionary = {}) -> void:
	type = event_type
	data = event_data


func _to_string() -> String:
	return "%s%s" % [type, data]
