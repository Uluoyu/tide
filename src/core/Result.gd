## Result：显式的成功 / 失败返回值（总纲 §34 core）。
## 对后端工程师而言等价于 Rust 的 Result / Go 的 (value, err)：
## 逻辑层不用 push_error + 返回 null 的方式静默失败，而是把错误交给调用方决定。
##
## 用法：
##   var r := SaveStore.read(path)
##   if not r.ok: push_error(r.error); return
##   var data: Dictionary = r.value
class_name Result
extends RefCounted

var ok: bool = false
var value: Variant = null
var error: String = ""
## 机器可读的错误码（如 "not_found" / "parse_error"），便于测试断言与分支处理。
var code: String = ""


static func success(p_value: Variant = null) -> Result:
	var r := Result.new()
	r.ok = true
	r.value = p_value
	return r


static func failure(p_error: String, p_code: String = "error") -> Result:
	var r := Result.new()
	r.ok = false
	r.error = p_error
	r.code = p_code
	return r


func is_ok() -> bool:
	return ok


func is_err() -> bool:
	return not ok


## 失败时返回默认值，成功时返回 value。
func value_or(fallback: Variant) -> Variant:
	return value if ok else fallback


func _to_string() -> String:
	if ok:
		return "Result.ok(%s)" % [value]
	return "Result.err[%s](%s)" % [code, error]
