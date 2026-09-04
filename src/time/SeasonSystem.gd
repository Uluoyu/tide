## SeasonSystem：跟踪季节切换并给出“是否换季”判断（总纲 §6.2）。纯逻辑。
## 换算本身在 CalendarSystem（static）；本类只保存“上一次已知季节”以便在新一天开始时检测变化。
class_name SeasonSystem
extends RefCounted

var current_season: Enums.Season = Enums.Season.SPRING


func _init(day: int = 1) -> void:
	sync_from_day(day)


func sync_from_day(day: int) -> void:
	current_season = CalendarSystem.season_of(day)


## 新一天开始时调用；若季节变化返回 true，并更新 current_season。
func on_day_started(day: int) -> bool:
	var new_season: Enums.Season = CalendarSystem.season_of(day)
	if new_season == current_season:
		return false
	current_season = new_season
	return true


func season_id() -> String:
	return Enums.season_id(current_season)


func season_name() -> String:
	return Enums.season_name(current_season)


## 数据驱动过滤：seasons 为 JSON 中的 ["spring", ...]；空数组表示全年可用。
func is_valid_for_season(seasons: Array) -> bool:
	return seasons.is_empty() or seasons.has(season_id())
