## Clock：游戏内时刻的表示与格式化（总纲 §6.1 / §34 core）。
## 一天从 06:00 开始：minutes_from_day_start = 0 表示 06:00，1080 表示 24:00，1200 表示 02:00。
## 只做纯换算，不持有状态；时间推进见 src/time/TimeSystem.gd。
class_name Clock
extends RefCounted

const DAY_START_HOUR: int = 6
const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
## 02:00 = 20 小时 × 60
const DAY_LENGTH_MINUTES: int = 1200
## 24:00（午夜）对应的分钟数
const MIDNIGHT_MINUTES: int = (HOURS_PER_DAY - DAY_START_HOUR) * MINUTES_PER_HOUR


## 把“从 06:00 起的分钟数”换算为 24 小时制小时（0~23）。
static func hour_of(minutes_from_day_start: int) -> int:
	return (DAY_START_HOUR + int(minutes_from_day_start / float(MINUTES_PER_HOUR))) % HOURS_PER_DAY


static func minute_of(minutes_from_day_start: int) -> int:
	return posmod(minutes_from_day_start, MINUTES_PER_HOUR)


## "HH:MM"。超过 24:00 的部分按次日显示（1080 → "00:00"，1200 → "02:00"）。
static func to_clock_string(minutes_from_day_start: int) -> String:
	var m: int = maxi(minutes_from_day_start, 0)
	return "%02d:%02d" % [hour_of(m), minute_of(m)]


## 由 24 小时制 HH:MM 换算为“从 06:00 起的分钟数”。
## 06:00 → 0；23:30 → 1050；01:00 → 1140（视为次日凌晨）。
static func from_hhmm(hour: int, minute: int = 0) -> int:
	var h: int = posmod(hour - DAY_START_HOUR, HOURS_PER_DAY)
	return h * MINUTES_PER_HOUR + minute


## 是否已过午夜（24:00 及以后，用于夜色与“该回家了”提示）。
static func is_after_midnight(minutes_from_day_start: int) -> bool:
	return minutes_from_day_start >= MIDNIGHT_MINUTES


## 倒计时 "MM:SS" 风格（潮汐窗口剩余等），单位为游戏分钟时显示为 "H:MM" 更直观。
static func format_remaining_minutes(minutes: int) -> String:
	var m: int = maxi(minutes, 0)
	return "%d:%02d" % [int(m / float(MINUTES_PER_HOUR)), m % MINUTES_PER_HOUR]
