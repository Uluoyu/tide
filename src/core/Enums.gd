## 全局枚举与常量（总纲 §6 / §7 / §10 / §18 / §34 core）。
## 纯数据类：不依赖节点，供 src/、autoload/、scenes/ 在解析期引用。
## 枚举值同时提供字符串 id（写入 JSON / 存档）与中文名（UI 显示）。
class_name Enums
extends RefCounted

# --- 四季（§6.2）---
enum Season { SPRING, SUMMER, AUTUMN, WINTER }

const SEASON_IDS: Array[String] = ["spring", "summer", "autumn", "winter"]
const SEASON_NAMES: Array[String] = ["春", "夏", "秋", "冬"]

# --- 月相（§6.4）---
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

# --- 天气（§6.3，Phase 4 实现，枚举先登记）---
enum Weather { SUNNY, CLOUDY, RAIN, HEAVY_RAIN, FOG, STORM }

const WEATHER_IDS: Array[String] = ["sunny", "cloudy", "rain", "heavy_rain", "fog", "storm"]
const WEATHER_NAMES: Array[String] = ["晴", "多云", "雨", "大雨", "雾", "暴风"]

# --- 潮汐状态机（§10）---
enum Tide { HIGH_TIDE, EBBING, LOW_TIDE, FLOODING }

const TIDE_IDS: Array[String] = ["high_tide", "ebbing", "low_tide", "flooding"]
const TIDE_NAMES: Array[String] = ["涨潮", "退潮", "低潮", "涨潮中"]

# 海床开放等级（§10）：普通潮 / 普通大潮（新月） / 满月大潮
enum TideLevel { NORMAL, SPRING_TIDE, FULL_MOON_SPRING_TIDE }

const TIDE_LEVEL_IDS: Array[String] = ["normal", "spring_tide", "full_moon_spring_tide"]
const TIDE_LEVEL_NAMES: Array[String] = ["普通潮", "大潮", "满月大潮"]

# --- 昏倒原因（§7.2）---
enum PassOutReason { PARTY_WIPED, LATE_NIGHT, EXHAUSTED }

const PASS_OUT_IDS: Array[String] = ["party_wiped", "late_night", "exhausted"]

# --- 潮灵属性（§18）---
enum CreatureType { TIDE, FIRE, KELP, ROCK, VOLT, GALE, RELIC, LUMEN }

const CREATURE_TYPE_IDS: Array[String] = ["tide", "fire", "kelp", "rock", "volt", "gale", "relic", "lumen"]
const CREATURE_TYPE_NAMES: Array[String] = ["潮", "火", "藻", "岩", "电", "风", "灵", "光"]

# --- 游戏流程状态（GameManager）---
enum GameState { BOOT, TITLE, PLAYING, PAUSED, BATTLE, CUTSCENE }


## 由 id 字符串反查枚举下标；找不到返回 -1，调用方自行决定是否报错。
static func index_of(ids: Array[String], id: String) -> int:
	return ids.find(id)


static func season_id(season: Season) -> String:
	return SEASON_IDS[season]


static func season_name(season: Season) -> String:
	return SEASON_NAMES[season]


static func moon_id(moon: Moon) -> String:
	return MOON_IDS[moon]


static func moon_name(moon: Moon) -> String:
	return MOON_NAMES[moon]


static func tide_id(tide: Tide) -> String:
	return TIDE_IDS[tide]


static func tide_name(tide: Tide) -> String:
	return TIDE_NAMES[tide]


static func tide_level_id(level: TideLevel) -> String:
	return TIDE_LEVEL_IDS[level]


static func creature_type_id(t: CreatureType) -> String:
	return CREATURE_TYPE_IDS[t]
