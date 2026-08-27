## 潮汐系统 (§18 §19 §20 §69 §123)
## 负责: 每日潮汐表 / 双退潮窗口 / 状态机 / 涨潮倒计时 / 大潮等级。
## 低耦合: 只发布潮汐事件, 不知道 NPC / 海床地图 / 玩家是谁。
## Autoload 名称: TideSystem
extends Node

# 过渡缓冲(游戏分钟): 低潮前为退潮(EBBING), 低潮后为涨潮中(FLOODING)。
const EBB_BUFFER: int = 40
const FLOOD_BUFFER: int = 40

var current_state: int = GameEnums.Tide.HIGH_TIDE
var today_windows: Array[Dictionary] = []
var tide_level: int = GameEnums.TideLevel.NORMAL

var _active_window_index: int = -1


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)
	EventBus.minute_passed.connect(_on_minute_passed)


func _on_day_started(day: int, _season: int, _year: int) -> void:
	generate_schedule(day)
	_recompute_state(GameEnums.DAY_START_MINUTE)


func _on_minute_passed(minute: int) -> void:
	_recompute_state(minute)
	if current_state == GameEnums.Tide.LOW_TIDE:
		EventBus.tide_ending.emit(get_remaining_minutes())


## 依据全局天数与月相生成当天两次退潮窗口 (§18)。
func generate_schedule(day: int) -> void:
	tide_level = _level_for_moon(CalendarSystem.moon_for_day(day))
	# 每日确定性抖动, 让潮汐表有变化但可复现。
	var jitter := (day * 37) % 41 - 20   # -20 ~ +20 分钟
	var extend := 0
	if tide_level != GameEnums.TideLevel.NORMAL:
		extend = 30   # 大潮: 退得更远、露出更久 (§17)
	today_windows.clear()
	today_windows.append(_make_window(560 + jitter, 660 + jitter + extend))    # 上午 ~09:20-11:00
	today_windows.append(_make_window(1000 + jitter, 1100 + jitter + extend))  # 下午 ~16:40-18:20
	_active_window_index = -1


func _make_window(low_start: int, low_end: int) -> Dictionary:
	return {
		"low_start": low_start,
		"low_end": low_end,
		"ebb_start": low_start - EBB_BUFFER,
		"flood_end": low_end + FLOOD_BUFFER,
		"level": tide_level,
	}


func _level_for_moon(moon: int) -> int:
	if moon == GameEnums.Moon.FULL_MOON:
		return GameEnums.TideLevel.FULL_MOON_SPRING_TIDE
	if moon == GameEnums.Moon.NEW_MOON:
		return GameEnums.TideLevel.SPRING_TIDE
	return GameEnums.TideLevel.NORMAL


func _recompute_state(minute: int) -> void:
	var new_state := GameEnums.Tide.HIGH_TIDE
	var win_index := -1
	for i in today_windows.size():
		var w: Dictionary = today_windows[i]
		if minute >= w.low_start and minute <= w.low_end:
			new_state = GameEnums.Tide.LOW_TIDE
			win_index = i
			break
		elif minute >= w.ebb_start and minute < w.low_start:
			new_state = GameEnums.Tide.EBBING
			win_index = i
			break
		elif minute > w.low_end and minute <= w.flood_end:
			new_state = GameEnums.Tide.FLOODING
			win_index = i
			break
	if new_state == current_state:
		return
	var prev := current_state
	current_state = new_state
	_active_window_index = win_index
	EventBus.tide_state_changed.emit(new_state, prev)
	if new_state == GameEnums.Tide.EBBING:
		EventBus.tide_window_started.emit(get_current_window())
	elif new_state == GameEnums.Tide.HIGH_TIDE:
		EventBus.tide_returned.emit()


func get_current_state() -> int:
	return current_state


func get_current_window() -> Dictionary:
	if _active_window_index >= 0 and _active_window_index < today_windows.size():
		return today_windows[_active_window_index]
	return {}


func get_today_schedule() -> Array[Dictionary]:
	return today_windows


func is_low_tide() -> bool:
	return current_state == GameEnums.Tide.LOW_TIDE


## 海床可进入: 退潮或低潮 (§22 §23)。
func is_seabed_accessible() -> bool:
	return current_state == GameEnums.Tide.EBBING or current_state == GameEnums.Tide.LOW_TIDE


func is_spring_tide() -> bool:
	return tide_level != GameEnums.TideLevel.NORMAL


## 距当前低潮窗口结束的剩余游戏分钟 (用作倒计时)。
func get_remaining_minutes() -> int:
	var w := get_current_window()
	if w.is_empty():
		return 0
	return maxi(int(w.low_end) - TimeSystem.minute_of_day, 0)


func get_state_name() -> String:
	return GameEnums.TIDE_NAMES[current_state]


func get_save_state() -> Dictionary:
	return {"level": tide_level}


func refresh_for_current_day() -> void:
	generate_schedule(TimeSystem.day)
	_recompute_state(TimeSystem.minute_of_day)
