extends RefCounted

static var _rules: Dictionary = {}

static func day_rules() -> Dictionary:
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/day.json"))
		_freeze(_rules)
	return _rules

static func time_config() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/time.json"))
	_freeze(data.windows)
	data.rules = day_rules()
	data.make_read_only()
	return data

static func _freeze(value: Variant) -> void:
	if value is Dictionary or value is Array:
		for entry: Variant in value:
			_freeze(value[entry] if value is Dictionary else entry)
		value.make_read_only()
