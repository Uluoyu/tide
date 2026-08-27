## 存档系统 (§43 §77 §84 §126)
## 纯 IO 层: 原子写入 + 校验 + 备份, JSON 存于 user://saves/。
## 存档内容由 GameManager 汇总, 本系统不直接依赖各游戏系统 (低耦合)。
## Autoload 名称: SaveSystem
extends Node

const SAVE_DIR := "user://saves"
const BACKUP_DIR := "user://saves/backup"
const SAVE_VERSION := 1
const GAME_VERSION := "0.1.0"


func _ready() -> void:
	_ensure_dirs()


func _ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(BACKUP_DIR)


func _slot_path(slot: int) -> String:
	return "%s/slot_%02d.json" % [SAVE_DIR, slot]


func _backup_path(slot: int) -> String:
	return "%s/slot_%02d.json" % [BACKUP_DIR, slot]


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(_slot_path(slot))


## 原子写入: 先写临时文件 -> 校验可解析 -> 备份旧档 -> 替换 (§84)。
func write_slot(slot: int, payload: Dictionary) -> bool:
	_ensure_dirs()
	var data := payload.duplicate(true)
	data["save_version"] = SAVE_VERSION
	data["game_version"] = GAME_VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()

	var final_path := _slot_path(slot)
	var tmp_path := final_path + ".tmp"

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: 无法写入临时文件 %s" % tmp_path)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

	# 校验临时文件可被正确解析。
	var verify := FileAccess.get_file_as_string(tmp_path)
	if typeof(JSON.parse_string(verify)) != TYPE_DICTIONARY:
		push_error("SaveSystem: 临时存档校验失败, 放弃替换")
		DirAccess.remove_absolute(tmp_path)
		return false

	# 备份既有存档, 避免断电损坏 (§84)。
	if FileAccess.file_exists(final_path):
		DirAccess.copy_absolute(final_path, _backup_path(slot))

	var err := DirAccess.rename_absolute(tmp_path, final_path)
	if err != OK:
		push_error("SaveSystem: 替换存档失败 err=%d" % err)
		return false

	EventBus.game_saved.emit(slot)
	return true


## 读取存档; 主档损坏时尝试备份 (§96 损坏恢复)。
func read_slot(slot: int) -> Dictionary:
	var data := _read_json(_slot_path(slot))
	if data.is_empty():
		data = _read_json(_backup_path(slot))
		if not data.is_empty():
			push_warning("SaveSystem: 主存档损坏, 已从备份恢复 slot %d" % slot)
	if not data.is_empty():
		EventBus.game_loaded.emit(slot)
	return data


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
