## 四季系统 (§9 / §70)
## 由全局天数推导当前季节 (每季28天), 在跨季时通过 EventBus 广播。
## Autoload 名称: SeasonSystem
extends Node

var current_season: int = GameEnums.Season.SPRING


func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)


func _on_day_started(day: int, _season: int, _year: int) -> void:
	var new_season := season_for_day(day)
	if new_season != current_season:
		current_season = new_season
		EventBus.season_changed.emit(current_season)


## 由全局天数(从1开始)计算季节索引。
static func season_for_day(day: int) -> int:
	var index_in_year := (day - 1) % GameEnums.DAYS_PER_YEAR
	return int(index_in_year / GameEnums.DAYS_PER_SEASON)


## 季节内的天 (1 ~ 28)。
static func day_in_season(day: int) -> int:
	return ((day - 1) % GameEnums.DAYS_PER_SEASON) + 1


func get_current_season() -> int:
	return current_season


func get_season_id() -> String:
	return GameEnums.SEASON_IDS[current_season]


func get_season_name() -> String:
	return GameEnums.SEASON_NAMES[current_season]


## 供未来作物/鱼类系统使用 (数据驱动, §75)。
func is_valid_for_season(seasons: Array) -> bool:
	return seasons.is_empty() or seasons.has(get_season_id())


func sync_from_day(day: int) -> void:
	current_season = season_for_day(day)
