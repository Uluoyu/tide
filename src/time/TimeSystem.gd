## TimeSystem：一天内的时间推进（总纲 §6.1 §7.2）。纯逻辑，无节点依赖。
## 06:00 = 0 分钟；24:00 = 1080；02:00 = 1200（到达即 day_end）。
## 表现层（GameManager）每帧调用 tick(delta) 并消费返回的事件列表，再转发到 EventBus。
## 回收自旧原型 TimeSystem.gd（git 5bee196），改为事件列表返回而不是直接 emit。
class_name TimeSystem
extends RefCounted

## 事件类型（返回给调用方，由 autoload 转成 EventBus 信号）。
enum EventKind { MINUTE, HOUR, DAY_ENDING, DAY_END }

## 默认配置，可被 data/config/time.json 覆盖。
const DEFAULT_CONFIG: Dictionary = {
	"day_start_minutes": 0,        # 06:00
	"day_end_minutes": 1200,       # 02:00
	"minutes_per_real_second": 1.0,
	"warning_minutes_before_end": 120,  # 00:00 起提示“该回家了”
}

var day: int = 1
var minutes: int = 0
var running: bool = false

var day_start_minutes: int = 0
var day_end_minutes: int = 1200
var minutes_per_real_second: float = 1.0
var warning_minutes_before_end: int = 120

var _accumulator: float = 0.0
var _last_hour: int = -1
var _warning_sent: bool = false


func _init(config: Dictionary = {}) -> void:
	configure(config)
	reset_to_day_start()


func configure(config: Dictionary) -> void:
	var merged: Dictionary = DEFAULT_CONFIG.duplicate()
	merged.merge(config, true)
	day_start_minutes = int(merged["day_start_minutes"])
	day_end_minutes = int(merged["day_end_minutes"])
	minutes_per_real_second = float(merged["minutes_per_real_second"])
	warning_minutes_before_end = int(merged["warning_minutes_before_end"])


func start() -> void:
	running = true


func pause() -> void:
	running = false


func is_running() -> bool:
	return running


## 推进现实秒数，返回本次产生的事件数组，每项 {"kind": EventKind, "value": int}。
func tick(delta_seconds: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not running:
		return events
	_accumulator += delta_seconds * minutes_per_real_second
	if _accumulator < 1.0:
		return events
	var elapsed: int = int(_accumulator)
	_accumulator -= float(elapsed)
	for _i: int in range(elapsed):
		_advance_one_minute(events)
		if not running:
			break
	return events


## 直接推进 N 分钟（睡觉过场、测试、调试）。
func advance_minutes(count: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i: int in range(maxi(count, 0)):
		_advance_one_minute(events)
		if minutes >= day_end_minutes:
			break
	return events


## 进入新的一天：天数 +1，回到 06:00，停表（由调用方决定何时 start）。
func begin_next_day() -> void:
	day += 1
	reset_to_day_start()


func reset_to_day_start() -> void:
	minutes = day_start_minutes
	_accumulator = 0.0
	_last_hour = Clock.hour_of(minutes)
	_warning_sent = false
	running = false


func is_day_over() -> bool:
	return minutes >= day_end_minutes


func remaining_minutes() -> int:
	return maxi(day_end_minutes - minutes, 0)


func clock_string() -> String:
	return Clock.to_clock_string(minutes)


## 夜晚（20:00 之后）——用于氛围、灯光，不影响规则。
func is_night() -> bool:
	return minutes >= Clock.from_hhmm(20)


func get_save_state() -> Dictionary:
	return {"day": day, "minutes": minutes}


func load_save_state(data: Dictionary) -> void:
	day = maxi(int(data.get("day", 1)), 1)
	minutes = clampi(int(data.get("minutes", day_start_minutes)), day_start_minutes, day_end_minutes)
	_accumulator = 0.0
	_last_hour = Clock.hour_of(minutes)
	_warning_sent = minutes >= day_end_minutes - warning_minutes_before_end
	running = false


func _advance_one_minute(events: Array[Dictionary]) -> void:
	if minutes >= day_end_minutes:
		return
	minutes += 1
	events.append({"kind": EventKind.MINUTE, "value": minutes})
	var hour: int = Clock.hour_of(minutes)
	if hour != _last_hour:
		_last_hour = hour
		events.append({"kind": EventKind.HOUR, "value": hour})
	if not _warning_sent and minutes >= day_end_minutes - warning_minutes_before_end:
		_warning_sent = true
		events.append({"kind": EventKind.DAY_ENDING, "value": remaining_minutes()})
	if minutes >= day_end_minutes:
		running = false
		events.append({"kind": EventKind.DAY_END, "value": day})
