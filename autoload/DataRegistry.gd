extends RefCounted

static func time_config() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/time.json"))
	data.rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/day.json"))
	_freeze(data)
	return data

static func _freeze(value: Variant) -> void:
	if value is Dictionary or value is Array:
		for entry: Variant in value:
			_freeze(value[entry] if value is Dictionary else entry)
		value.make_read_only()
