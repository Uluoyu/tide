## TideSystem：每日潮汐表 / 双退潮窗口 / 状态机 / 倒计时（总纲 §10）。纯逻辑，无节点依赖。
## 状态机：HIGH_TIDE → EBBING → LOW_TIDE → FLOODING → HIGH_TIDE，每天两个窗口。
## 表现层通过 on_day_started(day) 与 on_minute(minute) 驱动，消费返回的事件列表转发到 EventBus。
## 回收自旧原型 TideSystem.gd（git 5bee196）：去掉 autoload 依赖，窗口参数改为可配置。
class_name TideSystem
extends RefCounted

enum EventKind { STATE_CHANGED, WINDOW_STARTED, WINDOW_ENDING, WINDOW_CLOSED }

## 默认配置，可被 data/config/tide.json 覆盖。分钟均为“从 06:00 起”的游戏分钟。
const DEFAULT_CONFIG: Dictionary = {
	"windows": [
		{"low_start": 200, "low_end": 300},   # 09:20 ~ 11:00
		{"low_start": 640, "low_end": 740},   # 16:40 ~ 18:20
	],
	"ebb_buffer_minutes": 40,        # 低潮前退潮过渡
	"flood_buffer_minutes": 40,      # 低潮后涨潮过渡
	"daily_jitter_minutes": 20,      # 每日确定性抖动 ±20
	"spring_tide_extend_minutes": 30,  # 大潮：窗口延长
	"ending_warning_minutes": 15,    # 低潮结束前 N 分钟发 WINDOW_ENDING
}

var current_state: Enums.Tide = Enums.Tide.HIGH_TIDE
var tide_level: Enums.TideLevel = Enums.TideLevel.NORMAL
var today_windows: Array[Dictionary] = []

var _config: Dictionary = {}
var _active_window_index: int = -1
var _current_minute: int = 0
var _ending_warned: bool = false


func _init(config: Dictionary = {}) -> void:
	configure(config)


func configure(config: Dictionary) -> void:
	_config = DEFAULT_CONFIG.duplicate(true)
	_config.merge(config, true)


## 新一天：生成当天潮汐表并重置状态到 06:00。返回事件（通常为空，除非 06:00 已处于窗口内）。
func on_day_started(day: int) -> Array[Dictionary]:
	generate_schedule(day)
	current_state = Enums.Tide.HIGH_TIDE
	_active_window_index = -1
	_ending_warned = false
	return on_minute(0)


## 每游戏分钟调用；返回本分钟触发的事件 {"kind": EventKind, ...}。
func on_minute(minute: int) -> Array[Dictionary]:
	_current_minute = minute
	var events: Array[Dictionary] = []
	var new_state: Enums.Tide = Enums.Tide.HIGH_TIDE
	var win_index: int = -1
	for i: int in range(today_windows.size()):
		var w: Dictionary = today_windows[i]
		var low_start: int = int(w["low_start"])
		var low_end: int = int(w["low_end"])
		if minute >= low_start and minute <= low_end:
			new_state = Enums.Tide.LOW_TIDE
			win_index = i
			break
		if minute >= int(w["ebb_start"]) and minute < low_start:
			new_state = Enums.Tide.EBBING
			win_index = i
			break
		if minute > low_end and minute <= int(w["flood_end"]):
			new_state = Enums.Tide.FLOODING
			win_index = i
			break

	if new_state != current_state:
		var prev: Enums.Tide = current_state
		current_state = new_state
		_active_window_index = win_index
		events.append({"kind": EventKind.STATE_CHANGED, "state": new_state, "previous": prev})
		if new_state == Enums.Tide.EBBING:
			_ending_warned = false
			events.append({"kind": EventKind.WINDOW_STARTED, "window": get_current_window()})
		elif new_state == Enums.Tide.HIGH_TIDE:
			events.append({"kind": EventKind.WINDOW_CLOSED})

	if current_state == Enums.Tide.LOW_TIDE and not _ending_warned:
		var remaining: int = get_remaining_minutes()
		if remaining <= int(_config["ending_warning_minutes"]):
			_ending_warned = true
			events.append({"kind": EventKind.WINDOW_ENDING, "remaining": remaining})
	return events


## 依据全局天数与月相生成当天窗口。确定性：同一天必得同一张表。
func generate_schedule(day: int) -> void:
	tide_level = CalendarSystem.tide_level_of(day)
	var jitter_range: int = int(_config["daily_jitter_minutes"])
	var jitter: int = 0
	if jitter_range > 0:
		jitter = posmod(day * 37, jitter_range * 2 + 1) - jitter_range
	var extend: int = 0
	if tide_level != Enums.TideLevel.NORMAL:
		extend = int(_config["spring_tide_extend_minutes"])
	today_windows.clear()
	var base_windows: Array = _config["windows"]
	for raw: Variant in base_windows:
		var bw: Dictionary = raw
		today_windows.append(_make_window(int(bw["low_start"]) + jitter, int(bw["low_end"]) + jitter + extend))
	_active_window_index = -1


func _make_window(low_start: int, low_end: int) -> Dictionary:
	return {
		"low_start": low_start,
		"low_end": low_end,
		"ebb_start": low_start - int(_config["ebb_buffer_minutes"]),
		"flood_end": low_end + int(_config["flood_buffer_minutes"]),
		"level": tide_level,
	}


func get_current_window() -> Dictionary:
	if _active_window_index >= 0 and _active_window_index < today_windows.size():
		return today_windows[_active_window_index]
	return {}


func get_today_schedule() -> Array[Dictionary]:
	return today_windows


## 下一个尚未开始的窗口（HUD “下次退潮 HH:MM”），没有则返回空字典。minute < 0 表示当前分钟。
func get_next_window(minute: int = -1) -> Dictionary:
	var m: int = _current_minute if minute < 0 else minute
	for w: Dictionary in today_windows:
		if m < int(w["ebb_start"]):
			return w
	return {}


func is_low_tide() -> bool:
	return current_state == Enums.Tide.LOW_TIDE


## 海床可进入：退潮中或低潮（§10）。
func is_seabed_accessible() -> bool:
	return current_state == Enums.Tide.EBBING or current_state == Enums.Tide.LOW_TIDE


func is_spring_tide() -> bool:
	return tide_level != Enums.TideLevel.NORMAL


## 距当前低潮窗口结束的剩余游戏分钟（倒计时）。不在窗口内返回 0。
func get_remaining_minutes() -> int:
	var w: Dictionary = get_current_window()
	if w.is_empty():
		return 0
	return maxi(int(w["low_end"]) - _current_minute, 0)


func state_name() -> String:
	return Enums.tide_name(current_state)


func get_save_state() -> Dictionary:
	return {"level": Enums.tide_level_id(tide_level)}


## 读档后恢复：按天重建表并快进到当前分钟（不产生事件）。
func restore(day: int, minute: int) -> void:
	generate_schedule(day)
	current_state = Enums.Tide.HIGH_TIDE
	_active_window_index = -1
	_ending_warned = false
	on_minute(minute)
