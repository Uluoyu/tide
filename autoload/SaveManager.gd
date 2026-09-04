## SaveManager：存档流程编排（总纲 §36）。
## 负责：收集 GameManager 的存档态 → SaveSchema 校验 → SaveStore 原子写入；读档 → Migrations → 校验 → 交回。
## 本身不持有游戏状态，不知道各系统细节（低耦合），只发 save_* / load_* 信号。
extends Node

const MAX_SLOTS: int = 3

var _store: SaveStore = SaveStore.new()
var current_slot: int = 1


## 写入当前存档位。payload 由 GameManager.build_save_data() 提供。
func save_game(payload: Dictionary, slot: int = current_slot) -> bool:
	EventBus.save_started.emit()
	var data: Dictionary = payload.duplicate(true)
	data["save_version"] = SaveSchema.CURRENT_VERSION
	data["game_version"] = SaveSchema.GAME_VERSION
	var valid: Result = SaveSchema.validate(data)
	if valid.is_err():
		push_error("SaveManager: 存档结构无效，拒绝写入: %s" % valid.error)
		EventBus.save_finished.emit(false)
		return false
	var written: Result = _store.write(slot, data)
	if written.is_err():
		push_error("SaveManager: %s" % written.error)
		EventBus.save_finished.emit(false)
		return false
	current_slot = slot
	EventBus.save_finished.emit(true)
	return true


## 读取并迁移存档；失败返回空字典。
func load_game(slot: int = current_slot) -> Dictionary:
	var read: Result = _store.read(slot)
	if read.is_err():
		push_error("SaveManager: %s" % read.error)
		return {}
	var payload: Dictionary = read.value
	var recovered_from: String = String(payload["recovered_from"])
	if not recovered_from.is_empty():
		push_warning("SaveManager: 主存档损坏，已从备份恢复: %s" % recovered_from)
	var migrated: Result = Migrations.migrate(payload["data"])
	if migrated.is_err():
		push_error("SaveManager: 迁移失败: %s" % migrated.error)
		return {}
	var valid: Result = SaveSchema.validate(migrated.value)
	if valid.is_err():
		push_error("SaveManager: 迁移后校验失败: %s" % valid.error)
		return {}
	current_slot = slot
	EventBus.load_finished.emit()
	return migrated.value


func has_save(slot: int) -> bool:
	return _store.has_slot(slot)


func delete_save(slot: int) -> bool:
	var r: Result = _store.delete(slot)
	if r.is_err():
		push_error("SaveManager: %s" % r.error)
	return r.is_ok()


func list_saves() -> Array[Dictionary]:
	return _store.list_slots(MAX_SLOTS)


## 测试 / 调试用：替换底层存储目录。
func use_store(store: SaveStore) -> void:
	_store = store
