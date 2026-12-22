extends RefCounted

static func time_config() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/config/time.json"))
	data.make_read_only()
	return data
