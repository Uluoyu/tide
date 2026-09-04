## DataRegistry：启动时加载 data/ 下全部 JSON 到只读字典，按 id 索引（总纲 §35）。
## Phase 0 只加载 config/ 与 creatures/types.json；后续 Phase 在 COLLECTIONS 中登记新目录即可。
## 缺失引用直接报错而不是静默跳过（§35）。schema 校验由 tools/validate_data.py 负责。
extends Node

## 集合名 → 目录（目录下每个 *.json 一条记录，以文件内 "id" 为键）。
const COLLECTIONS: Dictionary = {
	"species": "res://data/creatures/species",
	"moves": "res://data/creatures/moves",
	"encounters": "res://data/creatures/encounters",
	"ores": "res://data/mine/ores",
	"items": "res://data/items",
	"crops": "res://data/crops",
}

## 单文件配置：名称 → 路径（整份文件即一条记录）。
const SINGLE_FILES: Dictionary = {
	"time": "res://data/config/time.json",
	"tide": "res://data/config/tide.json",
	"passout": "res://data/config/passout.json",
	"types": "res://data/creatures/types.json",
}

var _collections: Dictionary = {}   # name -> {id -> Dictionary}
var _configs: Dictionary = {}       # name -> Dictionary
var _loaded: bool = false
var _errors: Array[String] = []


func _ready() -> void:
	load_all()


## 加载全部数据；重复调用会重新加载（编辑器热重载用）。返回是否无错误。
func load_all() -> bool:
	_collections.clear()
	_configs.clear()
	_errors.clear()
	for name: String in SINGLE_FILES:
		var path: String = SINGLE_FILES[name]
		if not FileAccess.file_exists(path):
			continue  # 尚未到达对应 Phase 的数据文件允许缺失
		var r: Result = JsonLoader.load_dict(path)
		if r.is_err():
			_errors.append(r.error)
			continue
		_configs[name] = r.value
	for name: String in COLLECTIONS:
		_collections[name] = _load_collection(COLLECTIONS[name])
	_loaded = true
	for e: String in _errors:
		push_error("DataRegistry: " + e)
	return _errors.is_empty()


func is_loaded() -> bool:
	return _loaded


func errors() -> Array[String]:
	return _errors.duplicate()


## 单文件配置；不存在时返回空字典（调用方用默认值）。
func config(name: String) -> Dictionary:
	return _configs.get(name, {})


## 按 id 取记录；缺失即报错并返回空字典（§35：缺失引用不允许静默）。
func get_record(collection: String, id: String) -> Dictionary:
	var col: Dictionary = _collections.get(collection, {})
	if not col.has(id):
		push_error("DataRegistry: 集合 %s 中不存在 id=%s" % [collection, id])
		return {}
	return col[id]


func has_record(collection: String, id: String) -> bool:
	var col: Dictionary = _collections.get(collection, {})
	return col.has(id)


func all_records(collection: String) -> Dictionary:
	return _collections.get(collection, {})


func ids(collection: String) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _collections.get(collection, {}).keys():
		out.append(String(k))
	out.sort()
	return out


func _load_collection(dir_path: String) -> Dictionary:
	var records: Dictionary = {}
	if not DirAccess.dir_exists_absolute(dir_path):
		return records
	var files: PackedStringArray = _list_json_files(dir_path)
	for path: String in files:
		var r: Result = JsonLoader.load_dict(path)
		if r.is_err():
			_errors.append(r.error)
			continue
		var rec: Dictionary = r.value
		var id: String = String(rec.get("id", ""))
		if id.is_empty():
			_errors.append("%s 缺少 id 字段" % path)
			continue
		if records.has(id):
			_errors.append("重复 id=%s：%s" % [id, path])
			continue
		records[id] = rec
	return records


## 递归列出目录下所有 .json（导出后 .json 仍以原始文件形式存在于 PCK 中）。
func _list_json_files(dir_path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		var full: String = dir_path.path_join(entry)
		if dir.current_is_dir():
			if not entry.begins_with("."):
				out.append_array(_list_json_files(full))
		elif entry.get_extension() == "json" and not entry.ends_with(".schema.json"):
			out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out
