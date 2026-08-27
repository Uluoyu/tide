## 全局枚举与常量。
## 通过 class_name 暴露，供各系统在解析期引用，避免自动加载(autoload)之间的解析依赖。
## 参见设计文档 §8 时间系统 / §9 四季 / §16 月相 / §19 潮汐状态。
class_name GameEnums
extends RefCounted

# --- 时间 (§8) ---
const DAY_START_MINUTE: int = 360      # 06:00
const DAY_END_MINUTE: int = 1440       # 24:00
const MINUTES_PER_REAL_SECOND: float = 1.0  # 现实1秒 = 游戏1分钟 (§8.2)

# --- 四季 (§9) ---
const DAYS_PER_SEASON: int = 28
const SEASONS_PER_YEAR: int = 4
const DAYS_PER_YEAR: int = DAYS_PER_SEASON * SEASONS_PER_YEAR  # 112

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

const SEASON_IDS: Array[String] = ["spring", "summer", "autumn", "winter"]
const SEASON_NAMES: Array[String] = ["春", "夏", "秋", "冬"]

# --- 月相 (§16) ---
enum Moon {
	NEW_MOON,
	WAXING_CRESCENT,
	FIRST_QUARTER,
	WAXING_GIBBOUS,
	FULL_MOON,
	WANING_GIBBOUS,
	LAST_QUARTER,
	WANING_CRESCENT,
}

const MOON_IDS: Array[String] = [
	"new_moon", "waxing_crescent", "first_quarter", "waxing_gibbous",
	"full_moon", "waning_gibbous", "last_quarter", "waning_crescent",
]
const MOON_NAMES: Array[String] = [
	"新月", "娥眉月", "上弦月", "盈凸月",
	"满月", "亏凸月", "下弦月", "残月",
]

# --- 潮汐状态 (§19) ---
enum Tide { HIGH_TIDE, EBBING, LOW_TIDE, FLOODING }

const TIDE_NAMES: Array[String] = ["涨潮", "退潮", "低潮", "涨潮中"]

# 潮汐开放等级 (§23)
enum TideLevel { NORMAL, SPRING_TIDE, FULL_MOON_SPRING_TIDE }


static func format_clock(minutes_from_day_start: int) -> String:
	var total := clampi(minutes_from_day_start, 0, DAY_END_MINUTE)
	var h := int(total / 60.0)
	var m := total % 60
	return "%02d:%02d" % [h, m]


static func format_countdown(seconds: int) -> String:
	var s := maxi(seconds, 0)
	return "%02d:%02d" % [int(s / 60.0), s % 60]
