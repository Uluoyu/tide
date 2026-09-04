## JsonLoader：读取 / 写入 JSON 文件的薄封装（总纲 §35 数据驱动）。
## 只做 IO 与解析，不做 schema 校验（校验由 tools/validate_data.py 在提交前与 CI 中完成）。
## 位于 src/ 的原因：不依赖场景树，可在无头测试中直接使用。
class_name JsonLoader
extends RefCounted


## 读取并解析 JSON 文件为 Dictionary。文件不存在 / 解析失败 / 顶层不是对象时返回失败。
static func load_dict(path: String) -> Result:
	if not FileAccess.file_exists(path):
		return Result.failure("文件不存在: %s" % path, "not_found")
	var text: String = FileAccess.get_file_as_string(path)
	var open_err: Error = FileAccess.get_open_error()
	if open_err != OK:
		return Result.failure("无法读取 %s (err=%d)" % [path, open_err], "io_error")
	return parse_dict(text, path)


## 解析 JSON 文本为 Dictionary。
static func parse_dict(text: String, source: String = "<text>") -> Result:
	var json := JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		return Result.failure(
			"JSON 解析失败 %s:%d %s" % [source, json.get_error_line(), json.get_error_message()],
			"parse_error"
		)
	if typeof(json.data) != TYPE_DICTIONARY:
		return Result.failure("JSON 顶层必须是对象: %s" % source, "not_object")
	return Result.success(json.data as Dictionary)


## 把 Dictionary 序列化后写入文件（非原子；原子写入见 src/save/SaveStore.gd）。
static func save_dict(path: String, data: Dictionary, indent: String = "\t") -> Result:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return Result.failure("无法写入 %s (err=%d)" % [path, FileAccess.get_open_error()], "io_error")
	f.store_string(JSON.stringify(data, indent))
	f.close()
	return Result.success(path)
