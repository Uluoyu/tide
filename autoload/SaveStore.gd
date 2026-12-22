extends RefCounted

const State = preload("res://src/simulation/GameState.gd")
const KEEP: int = 3
var path: String
var recovered: bool = false
var future: bool = false

func _init(directory: String = "user://saves") -> void:
	path = directory.path_join("slot_01.json")

func _read_file(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var document: JSON = JSON.new()
	if document.parse(FileAccess.get_file_as_string(source)) != OK:
		return {}
	var parsed: Variant = document.data
	if parsed is Dictionary and typeof(parsed.get("save_version")) in [TYPE_FLOAT, TYPE_INT]:
		if parsed.save_version > State.VERSION:
			future = true
			return {}
	return State.decode(parsed)

func read() -> Dictionary:
	recovered = false
	future = false
	var data: Dictionary = _read_file(path)
	for i: int in range(1, KEEP + 1):
		if not data.is_empty() or future:
			break
		data = _read_file(path + ".bak%d" % i)
		recovered = not data.is_empty()
	return data

func _backup() -> Error:
	if not FileAccess.file_exists(path):
		return OK
	var current: Dictionary = _read_file(path)
	if future:
		return ERR_UNAVAILABLE
	if current.is_empty():
		return DirAccess.copy_absolute(path, path + ".broken.%d" % Time.get_unix_time_from_system())
	for i: int in range(KEEP, 0, -1):
		var from: String = path if i == 1 else path + ".bak%d" % (i - 1)
		if FileAccess.file_exists(from):
			var err: Error = DirAccess.copy_absolute(from, path + ".bak%d" % i)
			if err != OK:
				return err
	return OK

func write(state: Dictionary) -> Error:
	if State.decode(state).is_empty():
		return ERR_INVALID_DATA
	var err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err != OK:
		return err
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(state, "", true, true))
	file.close()
	if _read_file(temp) != state:
		return ERR_FILE_CORRUPT
	err = _backup()
	if err != OK:
		return err
	return DirAccess.rename_absolute(temp, path)
