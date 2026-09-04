## SaveStore：存档文件 IO（总纲 §36.1）。纯逻辑，无节点依赖，目录可注入以便测试。
## 写入：临时文件 → 解析校验 → 旧档轮转到 backup/（保留最近 N 份） → 原子替换。
## 读取：主档损坏时依次尝试备份。返回 Result，不 push_error，由调用方（SaveManager）决定提示。
## 回收自旧原型 SaveSystem.gd（git 5bee196）。
class_name SaveStore
extends RefCounted

const DEFAULT_ROOT: String = "user://saves"
const BACKUP_KEEP: int = 3

var root_dir: String = DEFAULT_ROOT
var backup_keep: int = BACKUP_KEEP


func _init(p_root_dir: String = DEFAULT_ROOT, p_backup_keep: int = BACKUP_KEEP) -> void:
	root_dir = p_root_dir.rstrip("/")
	backup_keep = maxi(p_backup_keep, 0)


func backup_dir() -> String:
	return root_dir + "/backup"


func slot_path(slot: int) -> String:
	return "%s/slot_%02d.json" % [root_dir, slot]


## 备份文件名：slot_01.1.json（最新）… slot_01.3.json（最旧）。
func backup_path(slot: int, index: int) -> String:
	return "%s/slot_%02d.%d.json" % [backup_dir(), slot, index]


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func ensure_dirs() -> Result:
	var err: Error = DirAccess.make_dir_recursive_absolute(root_dir)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return Result.failure("无法创建存档目录 %s (err=%d)" % [root_dir, err], "io_error")
	err = DirAccess.make_dir_recursive_absolute(backup_dir())
	if err != OK and err != ERR_ALREADY_EXISTS:
		return Result.failure("无法创建备份目录 %s (err=%d)" % [backup_dir(), err], "io_error")
	return Result.success()


## 原子写入。payload 应已包含 save_version 等字段（由 SaveSchema 保证）。
func write(slot: int, payload: Dictionary) -> Result:
	var dirs: Result = ensure_dirs()
	if dirs.is_err():
		return dirs
	var data: Dictionary = payload.duplicate(true)
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)

	var final_path: String = slot_path(slot)
	var tmp_path: String = final_path + ".tmp"

	var written: Result = JsonLoader.save_dict(tmp_path, data)
	if written.is_err():
		return written

	# 校验临时文件可被正确解析，防止半写入。
	var verify: Result = JsonLoader.load_dict(tmp_path)
	if verify.is_err():
		DirAccess.remove_absolute(tmp_path)
		return Result.failure("临时存档校验失败，放弃替换: %s" % verify.error, "verify_failed")

	if FileAccess.file_exists(final_path):
		_rotate_backups(slot)
		var copy_err: Error = DirAccess.copy_absolute(final_path, backup_path(slot, 1))
		if copy_err != OK:
			return Result.failure("备份旧存档失败 (err=%d)" % copy_err, "io_error")

	var rename_err: Error = DirAccess.rename_absolute(tmp_path, final_path)
	if rename_err != OK:
		return Result.failure("替换存档失败 (err=%d)" % rename_err, "io_error")
	return Result.success(final_path)


## 读取存档；主档损坏时依次尝试备份。返回 {"data": Dictionary, "recovered_from": String}。
func read(slot: int) -> Result:
	var primary: Result = JsonLoader.load_dict(slot_path(slot))
	if primary.is_ok():
		return Result.success({"data": primary.value, "recovered_from": ""})
	if primary.code == "not_found":
		return Result.failure("存档位 %d 不存在" % slot, "not_found")
	for i: int in range(1, backup_keep + 1):
		var backup: Result = JsonLoader.load_dict(backup_path(slot, i))
		if backup.is_ok():
			return Result.success({"data": backup.value, "recovered_from": backup_path(slot, i)})
	return Result.failure("存档位 %d 主档与备份均损坏: %s" % [slot, primary.error], "corrupted")


func delete(slot: int) -> Result:
	var path: String = slot_path(slot)
	if FileAccess.file_exists(path):
		var err: Error = DirAccess.remove_absolute(path)
		if err != OK:
			return Result.failure("删除存档失败 (err=%d)" % err, "io_error")
	for i: int in range(1, backup_keep + 1):
		var bp: String = backup_path(slot, i)
		if FileAccess.file_exists(bp):
			DirAccess.remove_absolute(bp)
	return Result.success()


## 列出已有存档位的摘要（标题界面用）：{slot, saved_at, game_version, day, player_name}。
func list_slots(max_slots: int = 3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: int in range(1, max_slots + 1):
		var r: Result = JsonLoader.load_dict(slot_path(slot))
		if r.is_err():
			continue
		var d: Dictionary = r.value
		var world: Dictionary = d.get("world", {})
		var player: Dictionary = d.get("player", {})
		out.append({
			"slot": slot,
			"saved_at": String(d.get("saved_at", "")),
			"game_version": String(d.get("game_version", "")),
			"day": int(world.get("day", 1)),
			"player_name": String(player.get("name", "")),
		})
	return out


## 备份轮转：.3 删除，.2 → .3，.1 → .2。
func _rotate_backups(slot: int) -> void:
	if backup_keep <= 0:
		return
	var oldest: String = backup_path(slot, backup_keep)
	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)
	for i: int in range(backup_keep - 1, 0, -1):
		var src: String = backup_path(slot, i)
		if FileAccess.file_exists(src):
			DirAccess.rename_absolute(src, backup_path(slot, i + 1))
