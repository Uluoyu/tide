## 时间系统 (§8 / §67)
## 负责游戏内时间推进: 06:00 ~ 24:00, 现实1秒 = 游戏1分钟。
## 只负责时间, 不负责潮汐/存档/NPC。通过 EventBus 广播。
## Autoload 名称: TimeSystem
extends Node

var year: int = 1
var day: int = 1                                  # 全局天数 (跨季递增, 从1开始)
var minute_of_day: int = GameEnums.DAY_START_MINUTE
var running: bool = false

var _accumulator: float = 0.0
var _last_emitted_hour: int = -1


func _ready() -> void:
	# 由 GameManager 显式开始, 默认暂停以便读档/初始化。
	set_process(true)


func _process(delta: float) -> void:
	if not running:
		return
	_accumulator += delta * GameEnums.MINUTES_PER_REAL_SECOND
	if _accumulator < 1.0:
		return
	var elapsed := int(_accumulator)
	_accumulator -= float(elapsed)
	for _i in range(elapsed):
		_advance_one_minute()


func _advance_one_minute() -> void:
	if minute_of_day >= GameEnums.DAY_END_MINUTE:
		# 到达 24:00, 停时并请求结算 (由 GameManager 处理强制睡觉)。
		minute_of_day = GameEnums.DAY_END_MINUTE
		running = false
		EventBus.request_sleep.emit()
		return
	minute_of_day += 1
	EventBus.minute_passed.emit(minute_of_day)
	var hour := int(minute_of_day / 60.0)
	if hour != _last_emitted_hour:
		_last_emitted_hour = hour
		EventBus.hour_passed.emit(hour)


func start() -> void:
	running = true


func pause() -> void:
	running = false


## 进入新的一天: 重置到 06:00, 天数与年份递增。
func advance_to_next_day() -> void:
	day += 1
	if day > GameEnums.DAYS_PER_YEAR:
		day = 1
		year += 1
	minute_of_day = GameEnums.DAY_START_MINUTE
	_accumulator = 0.0
	_last_emitted_hour = -1


func get_clock_string() -> String:
	return GameEnums.format_clock(minute_of_day)


## 当前是否处于夜晚 (§用于氛围, 22:00 之后)。
func is_night() -> bool:
	return minute_of_day >= 1320


func get_save_state() -> Dictionary:
	return {"year": year, "day": day, "minute_of_day": minute_of_day}


func load_save_state(data: Dictionary) -> void:
	year = int(data.get("year", 1))
	day = int(data.get("day", 1))
	minute_of_day = int(data.get("minute_of_day", GameEnums.DAY_START_MINUTE))
	_accumulator = 0.0
	_last_emitted_hour = -1
