## Migrations：存档版本迁移链 v1 → v2 → …（总纲 §36.1）。纯逻辑。
## 每个版本一个 static 函数 `_migrate_vN_to_vN1(data) -> Dictionary`，在 STEPS 中登记。
## 迁移在内存中进行，原字典不被修改（duplicate(true)）。
class_name Migrations
extends RefCounted


## 把任意旧版本存档迁移到 SaveSchema.CURRENT_VERSION。
static func migrate(data: Dictionary) -> Result:
	var current: Dictionary = data.duplicate(true)
	var version: int = int(current.get("save_version", 0))
	if version < 1:
		return Result.failure("无法识别的存档版本 %d" % version, "bad_version")
	if version > SaveSchema.CURRENT_VERSION:
		return Result.failure("存档版本 %d 高于当前支持的 %d" % [version, SaveSchema.CURRENT_VERSION], "newer_version")
	while version < SaveSchema.CURRENT_VERSION:
		var step: Callable = _step_for(version)
		if not step.is_valid():
			return Result.failure("缺少 v%d → v%d 的迁移函数" % [version, version + 1], "missing_migration")
		current = step.call(current)
		version += 1
		current["save_version"] = version
	current["game_version"] = SaveSchema.GAME_VERSION
	return Result.success(current)


## 返回 vN → vN+1 的迁移函数；不存在时返回无效 Callable。
static func _step_for(from_version: int) -> Callable:
	match from_version:
		# 示例：版本 2 引入时在此登记
		# 1:
		# 	return Callable(Migrations, "_migrate_v1_to_v2")
		_:
			return Callable()


# --- 迁移函数模板 ---
# static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
# 	# 例：新增字段并给默认值；重命名字段；修正数值范围
# 	if not data["creatures"].has("box_pages"):
# 		data["creatures"]["box_pages"] = 1
# 	return data
